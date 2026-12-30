import AcquitteCore
import AcquitteDesign
import SwiftUI

/// « Corriger » : la quittance déjà remise ne change pas, une nouvelle l'annule et la remplace.
struct CorrectionView: View {
    @Bindable var model: CorrectionViewModel

    @FocusState private var focus: Field?
    @State private var isReading = false

    private struct Field: Hashable {
        let day: Int
        let source: PaymentSource
    }

    var body: some View {
        NavigationStack {
            Form {
                ForEach($model.input.days) { $day in
                    Section { payment($day) }
                }
                Section {
                    if let total = model.total { AmountRow(title: Text("Total reçu"), amount: total, isTotal: true) }
                } footer: {
                    if let problem = model.problem { FormProblem(problem.text) } else {
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            if let advance = model.advance { FormFooter(Text("Les \(advance) en trop restent affichés en avance.")) }
                            FormFooter(explanation)
                        }
                    }
                }
                if model.canChooseBasis { basis }
                if case .success(let draft) = model.draft {
                    DocumentPreviewSection(pdf: draft.pdf, content: draft.content) { isReading = true }
                }
            }
            .acquitteForm()
            .listSectionSpacing(Spacing.m)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Corriger")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    ScreenTitle(title: String(localized: "Corriger"), subtitle: "\(model.original.shortName) \(model.original.number)")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("OK") { focus = nil }
                }
            }
            .sheetCancellation(hasChanges: model.hasChanges)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if focus == nil { ActionBar { createButton } }
            }
            .navigationDestination(isPresented: $isReading) {
                if case .success(let draft) = model.draft {
                    DocumentReader(pdf: draft.pdf)
                        .background(Color.paper)
                        .navigationTitle(draft.content.title)
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
        }
        .onChange(of: focus) { _, new in
            if new == nil { model.formatAmounts() }
        }
        .saveFailureAlert(isPresented: $model.saveFailed)
    }

    @ViewBuilder private func payment(_ day: Binding<CorrectionInput.Day>) -> some View {
        DateRow(
            title: "Reçu le",
            date: Binding { day.wrappedValue.receivedOn } set: { if let date = $0 { day.wrappedValue.receivedOn = date } },
            suggestion: model.today, latest: model.today
        )
        FormRow(Text("Du locataire"), isField: true) {
            AmountField(title: "Du locataire", text: day.tenantText)
                .focused($focus, equals: Field(day: day.wrappedValue.id, source: .tenant))
        }
        FormRow(Text("De l’aide au logement"), isField: true) {
            AmountField(title: "De l’aide au logement", text: day.housingAidText)
                .focused($focus, equals: Field(day: day.wrappedValue.id, source: .housingAid))
        }
    }

    private var basis: some View {
        Section {
            PillChoice(selection: $model.basis, options: [.original, .current]) { basis in
                switch basis {
                case .original: Text("Du document")
                case .current: Text("D’aujourd’hui")
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        } header: {
            FormHeader(Text("Noms, adresses et loyer"))
        } footer: {
            FormFooter(Text("Vous les avez modifiés depuis ce document. Choisissez ceux de la correction."))
        }
    }

    private var explanation: Text {
        guard model.canCreate || model.hasChanges else { return Text("Modifiez ce qui est faux. Rien ne change sur le document déjà remis.") }
        return model.original.kind == .rentReceipt
            ? Text("La quittance déjà remise ne change pas. Le nouveau document, \(model.newNumber), l’annule et la remplace.")
            : Text("Le reçu déjà remis ne change pas. Le nouveau document, \(model.newNumber), l’annule et le remplace.")
    }

    private var createButton: some View {
        Button(action: model.create) {
            model.newKind == .partialPaymentReceipt ? Text("Créer le nouveau reçu partiel") : Text("Créer la nouvelle quittance")
        }
        .buttonStyle(FilledButtonStyle())
        .disabled(!model.canCreate)
    }
}

import AcquitteCore
import AcquitteDesign
import SwiftUI

/// « Loyer reçu » : la somme, la date, l'aperçu, puis envoyer ou imprimer.
struct IssueView: View {
    @Bindable var model: IssueViewModel

    @FocusState private var isEditingAmount: Bool
    @State private var isReading = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PillChoice(selection: $model.share, options: [.all, .part]) { share in
                        switch share {
                        case .all: model.hasPreviousPayments ? Text("Tout le reste") : Text("En entier")
                        case .part: Text("Une partie")
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
                amounts
                document
            }
            .acquitteForm()
            .listSectionSpacing(Spacing.m)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(model.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    ScreenTitle(title: model.title, subtitle: model.homeName)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("OK") { isEditingAmount = false }
                }
            }
            .sheetCancellation(hasChanges: model.hasChanges)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !isEditingAmount { DeliveryBar(document: model.outgoing, model: model.delivery) }
            }
            .navigationDestination(isPresented: $isReading) { reader }
        }
        .onChange(of: isEditingAmount) { _, isEditing in
            if !isEditing { model.formatAmount() }
        }
        .onChange(of: model.share, initial: true) { _, share in isEditingAmount = share == .part }
        .sheet(item: $model.consent) { ConsentView(model: $0) }
        .deliverySheets(model.delivery)
        .alert("Le document est parti, mais il n’est pas enregistré", isPresented: $model.saveFailed) {
            Button("Réessayer") { model.save() }
        } message: {
            Text("Vérifiez l’espace libre de votre iPhone, puis réessayez.")
        }
    }

    private var amounts: some View {
        Section {
            ForEach(Array(model.previousPayments.enumerated()), id: \.offset) { _, payment in
                amountRow(Text("Reçu le \(FrenchText.dayAndMonth(payment.receivedOn))"), payment.amount)
            }
            DateRow(
                title: "Reçu le",
                date: Binding { model.receivedOn } set: { if let day = $0 { model.receivedOn = day } },
                suggestion: model.today, latest: model.today
            )
            FormRow(Text("Versé par")) {
                Picker("Versé par", selection: $model.source) {
                    Text("Locataire").tag(PaymentSource.tenant)
                    Text("Aide au logement").tag(PaymentSource.housingAid)
                }
                .labelsHidden()
                .tint(.ink)
            }
            switch model.share {
            case .part:
                FormRow(Text("Somme reçue"), problem: model.problem == .unreadableAmount ? DraftProblem.unreadableAmount.text : nil, isField: true) {
                    AmountField(title: "Somme reçue", text: $model.amountText).focused($isEditingAmount)
                }
            case .all where model.hasPreviousPayments:
                amountRow(Text("Somme reçue"), model.remainingBefore)
            case .all where model.month.due.charges == 0:
                amountRow(Text("Loyer"), model.month.due.rent)
            case .all:
                let sum = "\(FrenchText.euros(model.month.due.rent)) + \(FrenchText.euros(model.month.due.charges))"
                FormRow(Text("Loyer et charges")) { Text(verbatim: sum).monospacedDigit() }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Loyer et charges")
                    .accessibilityValue(sum)
            }
            if let remaining = model.remaining {
                amountRow(Text("Reste dû"), remaining, isTotal: true)
            } else if let total = model.totalReceived {
                amountRow(Text("Total reçu"), total, isTotal: true)
            }
        } footer: {
            if let problem = model.problem, problem != .unreadableAmount {
                FormProblem(problem.text)
            } else {
                FormFooter(explanation)
            }
        }
    }

    private var explanation: Text {
        switch model.outcome {
        case .receipt: Text("Vous allez créer une quittance de loyer.")
        case .completingReceipt: Text("Total atteint : vous allez créer une quittance de loyer.")
        case .receiptWithAdvance(let advance): Text("Vous allez créer une quittance de loyer. Les \(advance) en trop restent affichés en avance.")
        case .partial: Text("Vous allez créer un reçu de paiement partiel.")
        case nil: Text("Indiquez la somme reçue.")
        }
    }

    @ViewBuilder private var document: some View {
        if case .success(let draft) = model.draft {
            if !model.canEmail {
                Section {
                    ConsentNotice(tenants: model.tenants, action: model.askForConsent)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            DocumentPreviewSection(pdf: draft.pdf, content: draft.content) { isReading = true }
        }
    }

    @ViewBuilder private var reader: some View {
        if case .success(let draft) = model.draft {
            DocumentReader(pdf: draft.pdf)
                .ignoresSafeArea(edges: .horizontal)
                .background(Color.paper)
                .navigationTitle(draft.content.title)
                .navigationBarTitleDisplayMode(.inline)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    DeliveryBar(
                        note: model.consentDate.map { Text("\(model.tenants) : accord donné le \(FrenchText.date($0))") },
                        document: model.outgoing, model: model.delivery
                    )
                }
        }
    }

    private func amountRow(_ title: Text, _ amount: Decimal, isTotal: Bool = false) -> some View {
        AmountRow(title: title, amount: amount, isTotal: isTotal)
    }
}

import AcquitteCore
import AcquitteDesign
import SwiftUI

/// « Vous » : ce qui figure sur chaque document au nom du bailleur, et sa signature.
struct LandlordFormView: View {
    @Bindable var model: LandlordFormModel
    /// Enregistre, puis ferme si tout s'est bien passé.
    let onDone: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isSigning = false
    @FocusState private var focus: LandlordProblem?

    var body: some View {
        Form {
            Section {
                PillChoice(selection: $model.identity.kind, options: LandlordKind.allCases) { kind in
                    switch kind {
                    case .person: Text("Une personne")
                    case .sci: Text("Une SCI")
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            Section {
                field("Nom", text: $model.identity.name, prompt: model.identity.kind == .sci ? "Nom de la SCI" : "Prénom et nom", problem: .missingName)
                    .textContentType(model.identity.kind == .sci ? .organizationName : .name)
                    .textInputAutocapitalization(.words)
                field("Adresse", text: $model.identity.address.street, prompt: "Numéro et rue", problem: .missingStreet)
                    .textContentType(.streetAddressLine1)
                field("Ville", text: $model.identity.address.city, prompt: "Code postal et ville", problem: .missingCity)
            } header: {
                FormHeader(Text("Bailleur"))
            } footer: {
                FormFooter(Text("Ces informations figurent sur chaque quittance."))
            }
            signatureSection
        }
        .acquitteForm()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Vous")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Terminer", action: finish)
            }
        }
        .sheet(isPresented: $isSigning) {
            SignatureView { model.signature = $0 }
        }
        .saveFailureAlert(isPresented: $model.saveFailed)
    }

    private var signatureSection: some View {
        Section {
            if let data = model.signature, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(height: 110)
                    .padding(Spacing.m)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.sheet)
                    .accessibilityLabel("Signature enregistrée")
            } else {
                Button("Ajouter ma signature", systemImage: "signature") { isSigning = true }
                    .formAction(isProblem: isSignatureMissing)
            }
        } header: {
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                : AnyLayout(HStackLayout())
            layout {
                FormHeader(Text("Signature"))
                    .frame(maxWidth: .infinity, alignment: .leading)
                if model.signature != nil {
                    Button { isSigning = true } label: {
                        Text("Refaire")
                            .font(.body)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                            .contentShape(.rect)
                    }
                    .foregroundStyle(Color.ink)
                    .textCase(nil)
                    .accessibilityLabel("Refaire la signature")
                }
            }
        } footer: {
            if isSignatureMissing {
                FormProblem(Text("Signez une fois pour continuer : votre signature est posée sur chaque document."))
            } else {
                FormFooter(Text("Elle est posée sur chaque document."))
            }
        }
    }

    private var isSignatureMissing: Bool { model.problems.contains(.missingSignature) }

    private func field(_ title: LocalizedStringKey, text: Binding<String>, prompt: LocalizedStringKey, problem: LandlordProblem) -> some View {
        let problemText = problemText(problem)
        return FormRow(Text(title), problem: problemText, isField: true) {
            TextField(title, text: text, prompt: Text(prompt).foregroundStyle(Color.graphiteSoft))
                .focused($focus, equals: problem)
                .frame(minHeight: 44)
                .autocorrectionDisabled()
                .submitLabel(problem == .missingCity ? .done : .next)
                .onSubmit { focus = next(after: problem) }
                .accessibilityLabel(Text(title))
                .accessibilityHint(problemText ?? Text(verbatim: ""))
        }
    }

    private func next(after field: LandlordProblem) -> LandlordProblem? {
        switch field {
        case .missingName: .missingStreet
        case .missingStreet: .missingCity
        case .missingCity: nil
        }
    }

    private func problemText(_ problem: LandlordProblem) -> Text? {
        guard model.problems.contains(.identity(problem)) else { return nil }
        return switch problem {
        case .missingName: Text("Indiquez le nom du bailleur : il figure sur la quittance.")
        case .missingStreet: Text("Indiquez votre adresse : elle est obligatoire sur la quittance.")
        case .missingCity: Text("Indiquez le code postal et la ville.")
        }
    }

    private func finish() {
        focus = nil
        onDone()
        if case .identity(let problem) = model.problems.first { focus = problem }
    }
}

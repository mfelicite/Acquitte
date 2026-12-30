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
                LandlordKindChoice(kind: $model.identity.kind)
            }
            Section {
                LandlordNameRow(identity: $model.identity, problem: problemText(.missingName))
                    .field(.missingName, $focus, next: .missingStreet)
                TextRow(title: "Adresse", text: $model.identity.address.street, prompt: Text("Numéro et rue"), problem: problemText(.missingStreet))
                    .textContentType(.streetAddressLine1)
                    .autocorrectionDisabled()
                    .field(.missingStreet, $focus, next: .missingCity)
                TextRow(title: "Ville", text: $model.identity.address.city, prompt: Text("Code postal et ville"), problem: problemText(.missingCity))
                    .autocorrectionDisabled()
                    .focused($focus, equals: .missingCity)
                    .submitLabel(.done)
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
                Button("Terminer", action: finish).barGlass(isFilled: true)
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
                    .formAction()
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
            FormFooter(model.signature == nil
                ? Text("Elle vous sera demandée avant votre premier document.")
                : Text("Elle est posée sur chaque document."))
        }
    }

    private func problemText(_ problem: LandlordProblem) -> Text? {
        guard model.problems.contains(problem) else { return nil }
        return switch problem {
        case .missingName: Text("Indiquez le nom du bailleur : il figure sur la quittance.")
        case .missingStreet: Text("Indiquez votre adresse : elle est obligatoire sur la quittance.")
        case .missingCity: Text("Indiquez le code postal et la ville.")
        }
    }

    private func finish() {
        focus = nil
        onDone()
        if let problem = model.problems.first { focus = problem }
    }
}

private extension View {
    func field(_ field: LandlordProblem, _ focus: FocusState<LandlordProblem?>.Binding, next: LandlordProblem) -> some View {
        focused(focus, equals: field).submitLabel(.next).onSubmit { focus.wrappedValue = next }
    }
}

/// Une personne ou une SCI.
struct LandlordKindChoice: View {
    @Binding var kind: LandlordKind

    var body: some View {
        PillChoice(selection: $kind, options: LandlordKind.allCases) { kind in
            switch kind {
            case .person: Text("Une personne")
            case .sci: Text("Une SCI")
            }
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
    }
}

/// Le nom du bailleur.
struct LandlordNameRow: View {
    @Binding var identity: LandlordIdentity
    var problem: Text?

    var body: some View {
        let isSCI = identity.kind == .sci
        TextRow(title: "Nom", text: $identity.name, prompt: isSCI ? Text("Nom de la SCI") : Text("Prénom et nom"), problem: problem)
            .textContentType(isSCI ? .organizationName : .name)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
    }
}

import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Pourquoi l'e-mail attend, et comment le débloquer.
struct ConsentNotice: View {
    let tenants: String
    let action: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
            Image(systemName: "exclamationmark.circle").foregroundStyle(Color.attention).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("L’envoi par e-mail attend l’accord \(FrenchText.of(tenants))").font(.headline)
                Text("Indiquez la date de cet accord pour envoyer les documents par e-mail. Vous pouvez déjà les imprimer.")
                    .font(.subheadline)
                Button(action: action) {
                    Text("Indiquer la date").font(.headline).frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.ink)
            }
        }
        .foregroundStyle(Color.graphite)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.m)
        .padding(.top, Spacing.m)
        .padding(.bottom, Spacing.xxs)
        .background(Color.attentionWash, in: .rect(cornerRadius: Radius.field))
    }
}

struct ConsentView: View {
    @Bindable var model: ConsentModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isEditingEmail: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DateRow(
                        title: "Date de l’accord",
                        date: Binding { model.input.date } set: { if let day = $0 { model.input.date = day } },
                        suggestion: model.today, latest: model.today
                    )
                    FormRow(Text("E-mail"), problem: model.isEmailInvalid ? Text("Indiquez l’adresse e-mail complète du locataire.") : nil, isField: true) {
                        TextField("E-mail", text: $model.input.email, prompt: Text(verbatim: "nom@exemple.fr").foregroundStyle(Color.graphiteSoft))
                            .focused($isEditingEmail)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .frame(minHeight: 44)
                            .accessibilityLabel("E-mail")
                    }
                } header: {
                    Group {
                        if model.isPlural {
                            Text("Indiquez le jour où \(model.tenants) ont accepté de recevoir leurs quittances par e-mail.")
                        } else {
                            Text("Indiquez le jour où \(model.tenants) a accepté de recevoir ses quittances par e-mail.")
                        }
                    }
                    .font(.body)
                    .foregroundStyle(Color.graphite)
                    .textCase(nil)
                    .padding(.bottom, Spacing.xs)
                }
            }
            .acquitteForm()
            .navigationTitle("Accord du locataire")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() }.barGlass() }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ActionBar {
                    Button("Enregistrer l’accord") {
                        if model.save() { dismiss() } else { isEditingEmail = true }
                    }
                    .buttonStyle(FilledButtonStyle())
                }
            }
        }
        .presentationDetents([.medium, .large])
        .saveFailureAlert(isPresented: $model.saveFailed)
    }
}

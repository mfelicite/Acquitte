import AcquitteDesign
import SwiftUI

struct SettingsView: View {
    @Bindable var model: SettingsViewModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    row(
                        title: model.landlordName.map { Text(verbatim: $0) } ?? Text("Ajouter vos coordonnées"),
                        detail: Text("Nom, adresse et signature"),
                        action: model.editLandlord
                    )
                } footer: {
                    if model.homes.isEmpty { legalNote }
                }
                if !model.homes.isEmpty {
                    Section {
                        ForEach(model.homes) { home in
                            row(title: Text(verbatim: home.name), detail: Text(verbatim: home.tenants)) { model.editHome(home.id) }
                        }
                    } header: {
                        FormHeader(Text("Logements"))
                    } footer: {
                        legalNote
                    }
                }
            }
            .acquitteForm()
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
        .sheet(item: $model.homeForm) { HomeFormView(model: $0) }
        .sheet(item: $model.landlordForm) { form in
            NavigationStack {
                LandlordFormView(model: form) {
                    if form.save() { model.landlordForm = nil }
                }
                .sheetCancellation(hasChanges: form.hasChanges)
            }
        }
    }

    private var legalNote: some View {
        FormFooter(Text("Textes vérifiés en décembre 2026. Acquitte ne remplace pas un conseil juridique."))
    }

    private func row(title: Text, detail: Text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Spacing.s) {
                VStack(alignment: .leading, spacing: 2) {
                    title.foregroundStyle(Color.graphite)
                    detail.font(.footnote).foregroundStyle(Color.graphiteSoft)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.graphiteSoft)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.card)
    }
}

import AcquitteDesign
import SwiftUI

struct SettingsView: View {
    @Bindable var model: SettingsViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    row(
                        title: model.landlordName.map { Text(verbatim: $0) } ?? Text("Ajouter vos coordonnées"),
                        detail: Text("Nom, adresse et signature"),
                        action: model.editLandlord
                    )
                }
                if !model.homes.isEmpty {
                    Section {
                        ForEach(model.homes) { home in
                            row(title: Text(verbatim: home.name), detail: Text(verbatim: home.tenants)) { model.editHome(home.id) }
                        }
                    } header: {
                        FormHeader(Text("Logements"))
                    }
                }
                app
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
        .sheet(item: $model.offer) { OfferView(model: $0) }
        .sheet(item: $model.landlordForm) { form in
            NavigationStack {
                LandlordFormView(model: form) {
                    if form.save() { model.landlordForm = nil }
                }
                .sheetCancellation(hasChanges: form.hasChanges)
            }
        }
    }

    private var app: some View {
        Section {
            toggle(Text("Me rappeler le jour du loyer"), isOn: model.reminders.isOn, set: model.setReminders)
            if model.reminders.isBlocked {
                Button("Autoriser les notifications") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
                .formAction()
            }
            toggle(lockTitle, isOn: model.lock.isEnabled, problem: model.lock.problem?.text, set: model.lock.setEnabled)
                .disabled(model.lock.isAuthenticating)
            row(title: Text("Mon achat"), detail: purchase, action: model.openOffer)
        } header: {
            FormHeader(Text("App"))
        } footer: {
            VStack(alignment: .leading, spacing: Spacing.s) {
                if model.reminders.isBlocked {
                    FormProblem(Text("Les notifications d’Acquitte sont coupées dans les réglages de votre iPhone."))
                }
                legalNote
            }
        }
    }

    private func toggle(
        _ title: Text, isOn: Bool, problem: Text? = nil, set: @escaping (Bool) async -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Toggle(isOn: Binding { isOn } set: { value in Task { await set(value) } }) {
                title.foregroundStyle(Color.graphite)
            }
            .tint(.action)
            .frame(minHeight: 44)
            if let problem { FormProblem(problem).padding(.bottom, Spacing.xs) }
        }
        .listRowInsets(EdgeInsets(top: Spacing.xxs, leading: Spacing.m, bottom: Spacing.xxs, trailing: Spacing.m))
        .listRowBackground(problem == nil ? Color.card : Color.attentionWash)
    }

    private var lockTitle: Text {
        switch model.lock.method {
        case .faceID: Text("Verrouiller avec Face ID")
        case .touchID: Text("Verrouiller avec Touch ID")
        case .passcode: Text("Verrouiller avec le code")
        }
    }

    private var purchase: Text {
        switch model.plan {
        case .yearly: Text("Abonnement annuel")
        case .lifetime: Text("À vous pour toujours")
        case nil:
            switch model.freeDocumentsLeft {
            case 0: Text("Documents gratuits utilisés")
            case 1: Text("1 document gratuit")
            default: Text("\(model.freeDocumentsLeft) documents gratuits")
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

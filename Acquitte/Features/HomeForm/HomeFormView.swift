import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Le logement, son locataire, le loyer et le bail.
struct HomeFormView: View {
    @Bindable var model: HomeFormModel

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case label, street, city, tenant(HomeFormModel.Tenant.ID), email, rent, charges
    }

    var body: some View {
        NavigationStack(path: $model.path) {
            Form {
                homeSection
                tenantSection
                rentSection
                leaseSection
            }
            .acquitteForm()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Logement")
            .navigationBarTitleDisplayMode(.inline)
            .sheetCancellation(hasChanges: model.hasChanges)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(model.landlordForm == nil ? "Terminer" : "Continuer", action: proceed)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    // Le pavé numérique n'a pas de touche pour se fermer.
                    if focus == .rent || focus == .charges {
                        Spacer()
                        Button("OK") { focus = nil }
                    }
                }
            }
            .navigationDestination(for: HomeFormModel.Step.self) { _ in
                if let landlordForm = model.landlordForm {
                    LandlordFormView(model: landlordForm) {
                        if model.finish() { dismiss() }
                    }
                }
            }
        }
        .onChange(of: focus) { old, _ in
            if old == .rent || old == .charges { model.formatAmounts() }
        }
        .saveFailureAlert(isPresented: $model.saveFailed)
    }

    private var homeSection: some View {
        Section {
            field("Nom", text: $model.input.label, prompt: "Studio, maison…", focus: .label, problems: .missingLabel)
            field("Adresse", text: $model.input.address.street, prompt: "Numéro et rue", focus: .street, problems: .missingStreet)
                .textContentType(.streetAddressLine1)
            field("Ville", text: $model.input.address.city, prompt: "Code postal et ville", focus: .city, problems: .missingCity)
        } header: {
            FormHeader(Text("Logement"))
        }
    }

    private var tenantSection: some View {
        Section {
            ForEach($model.tenants) { $tenant in
                field(
                    "Nom", text: $tenant.name, prompt: "Prénom et nom", focus: .tenant(tenant.id),
                    problems: tenant.id == model.tenants.first?.id ? .missingTenant : nil
                )
                .textInputAutocapitalization(.words)
                .deleteDisabled(model.tenants.count == 1)
            }
            .onDelete { model.removeTenants(at: $0) }
            Button("Ajouter un locataire", systemImage: "plus") {
                focus = .tenant(model.addTenant())
            }
            .formAction()
            field("E-mail", text: $model.input.email, prompt: "Facultatif", focus: .email, problems: .invalidEmail, .consentWithoutEmail)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
            DateRow(title: "Accord pour l’e-mail", date: $model.input.emailConsentOn, suggestion: model.today, emptyText: "Aucun")
        } header: {
            FormHeader(Text("Locataire"))
        } footer: {
            FormFooter(Text("Sans cet accord, vous pourrez seulement imprimer ses quittances."))
        }
    }

    private var rentSection: some View {
        Section {
            amountField("Loyer hors charges", text: $model.input.rentText, focus: .rent, problem: .invalidRent)
            amountField("Charges", text: $model.input.chargesText, focus: .charges, problem: .invalidCharges)
            FormRow(Text("Type de charges")) {
                Picker("Type de charges", selection: $model.input.chargesKind) {
                    Text("Provision").tag(ChargesKind.provision)
                    Text("Forfait").tag(ChargesKind.flatRate)
                }
                .labelsHidden()
                .tint(.ink)
            }
            FormRow(Text("Jour de paiement")) {
                Picker("Jour de paiement", selection: $model.input.dueDay) {
                    ForEach(1...31, id: \.self) { day in
                        Text("Le \(FrenchText.dayNumber(day))").tag(day)
                    }
                }
                .labelsHidden()
                .tint(.ink)
            }
            if let total = model.monthlyTotal {
                FormRow(Text("Total par mois").bold()) {
                    Text(verbatim: total).bold().monospacedDigit()
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Total par mois")
                .accessibilityValue(total)
            }
        } header: {
            FormHeader(Text("Loyer"))
        }
    }

    private var leaseSection: some View {
        Section {
            DateRow(
                title: "Entrée",
                date: Binding { model.input.start } set: { if let day = $0 { model.input.start = day } },
                suggestion: model.input.start
            )
            DateRow(
                title: "Sortie", date: $model.input.end, suggestion: max(model.today, model.input.start),
                emptyText: "Aucune", problem: problemText(.endBeforeStart)
            )
        } header: {
            FormHeader(Text("Bail"))
        } footer: {
            FormFooter(Text("Le premier et le dernier mois sont calculés au nombre de jours."))
        }
    }

    // MARK: Lignes

    private func field(
        _ title: LocalizedStringKey, text: Binding<String>, prompt: LocalizedStringKey, focus field: Field, problems: HomeProblem?...
    ) -> some View {
        let problem = problems.compactMap(\.self).compactMap(problemText).first
        return FormRow(Text(title), problem: problem, isField: true) {
            TextField(title, text: text, prompt: Text(prompt).foregroundStyle(Color.graphiteSoft))
                .focused($focus, equals: field)
                .frame(minHeight: 44)
                .autocorrectionDisabled(field != .label)
                .submitLabel(.next)
                .onSubmit { focus = next(after: field) }
                .accessibilityLabel(Text(title))
                .accessibilityHint(problem ?? Text(verbatim: ""))
        }
    }

    private func amountField(_ title: LocalizedStringKey, text: Binding<String>, focus field: Field, problem: HomeProblem) -> some View {
        let problem = problemText(problem)
        return FormRow(Text(title), problem: problem, isField: true) {
            HStack(spacing: Spacing.xxs) {
                TextField(title, text: text, prompt: Text(verbatim: "0,00").foregroundStyle(Color.graphiteSoft))
                    .focused($focus, equals: field)
                    .keyboardType(.decimalPad)
                    .monospacedDigit()
                    .frame(minHeight: 44)
                    .accessibilityLabel(Text(title))
                    .accessibilityHint(problem ?? Text(verbatim: ""))
                Text(verbatim: "€").accessibilityHidden(true)
            }
        }
    }

    private func problemText(_ problem: HomeProblem) -> Text? {
        guard model.problems.contains(problem) else { return nil }
        return switch problem {
        case .missingLabel: Text("Donnez un nom à ce logement, pour le reconnaître.")
        case .missingStreet: Text("Indiquez l’adresse : elle figure sur la quittance.")
        case .missingCity: Text("Indiquez le code postal et la ville.")
        case .missingTenant: Text("Indiquez le nom du locataire.")
        case .invalidEmail: Text("Cette adresse e-mail est incomplète. Corrigez-la ou effacez-la.")
        case .consentWithoutEmail: Text("Indiquez l’adresse e-mail, ou retirez la date d’accord.")
        case .invalidRent: Text("Indiquez le loyer, par exemple 650,00.")
        case .invalidCharges: Text("Ce montant ne se lit pas. Écrivez par exemple 70,00.")
        case .endBeforeStart: Text("La sortie est avant l’entrée. Corrigez l’une des deux dates.")
        }
    }

    private func proceed() {
        focus = nil
        if model.proceed() {
            dismiss()
        } else if let problem = model.problems.first {
            focus = field(for: problem)
        }
    }

    /// La touche « Suivant » du clavier parcourt les champs dans l'ordre du formulaire.
    private func next(after field: Field) -> Field? {
        let order = [.label, .street, .city] + model.tenants.map { Field.tenant($0.id) } + [.email, .rent, .charges]
        guard let index = order.firstIndex(of: field), index + 1 < order.count else { return nil }
        return order[index + 1]
    }

    private func field(for problem: HomeProblem) -> Field? {
        switch problem {
        case .missingLabel: .label
        case .missingStreet: .street
        case .missingCity: .city
        case .missingTenant: model.tenants.first.map { .tenant($0.id) }
        case .invalidEmail, .consentWithoutEmail: .email
        case .invalidRent: .rent
        case .invalidCharges: .charges
        case .endBeforeStart: nil
        }
    }
}

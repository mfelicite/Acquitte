import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Le logement, son locataire, le loyer et le bail.
struct HomeFormView: View {
    @Bindable var model: HomeFormModel

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focus: HomeField?

    var body: some View {
        NavigationStack {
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
                    Button("Terminer", action: save).barGlass(isFilled: true)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    // Le pavé numérique n'a pas de touche pour se fermer.
                    if focus == .rent || focus == .charges {
                        Spacer()
                        Button("OK") { focus = nil }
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
            TenantRows(model: model, focus: $focus, problem: problemText(.missingTenant), next: .email)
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
            DueDayRow(day: $model.input.dueDay)
            if let total = model.input.monthlyTotal { AmountRow(title: Text("Total par mois"), amount: total, isTotal: true) }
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
        _ title: LocalizedStringKey, text: Binding<String>, prompt: LocalizedStringKey, focus field: HomeField, problems: HomeProblem...
    ) -> some View {
        TextRow(title: title, text: text, prompt: Text(prompt), problem: problems.compactMap(problemText).first)
            .autocorrectionDisabled(field != .label)
            .focused($focus, equals: field)
            .submitLabel(.next)
            .onSubmit { focus = next(after: field) }
    }

    private func amountField(_ title: LocalizedStringKey, text: Binding<String>, focus field: HomeField, problem: HomeProblem) -> some View {
        let problem = problemText(problem)
        return FormRow(Text(title), problem: problem, isField: true) {
            AmountField(title: title, text: text)
                .accessibilityHint(problem ?? Text(verbatim: ""))
        }
        .focused($focus, equals: field)
    }

    private func problemText(_ problem: HomeProblem) -> Text? {
        model.problems.contains(problem) ? problem.text : nil
    }

    private func save() {
        focus = nil
        if model.save() {
            dismiss()
        } else if let problem = model.problems.first {
            focus = field(for: problem)
        }
    }

    /// La touche « Suivant » du clavier parcourt les champs dans l'ordre du formulaire. Les locataires ont la leur.
    private func next(after field: HomeField) -> HomeField? {
        switch field {
        case .label: .street
        case .street: .city
        case .city: model.tenants.first.map { .tenant($0.id) }
        case .tenant: .email
        case .email: .rent
        case .rent: .charges
        case .charges: nil
        }
    }

    private func field(for problem: HomeProblem) -> HomeField? {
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

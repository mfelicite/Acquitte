import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Ajouter un logement en cinq questions. Ensuite, il se modifie d'un seul tenant, dans les réglages.
struct NewHomeView: View {
    @Bindable var model: NewHomeModel
    @Bindable private var form: HomeFormModel

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focus: HomeField?

    init(model: NewHomeModel) {
        self.model = model
        form = model.form
    }

    var body: some View {
        StepFlow(
            step: model.step.rawValue, count: NewHomeModel.Step.allCases.count,
            title: model.step == .check ? "Ajouter ce logement" : "Continuer",
            isReady: model.isReady, onNext: next
        ) {
            if model.step == .home, !model.isCorrecting {
                CancelButton(hasChanges: model.hasChanges)
            } else {
                BackButton(action: model.back)
            }
        } trailing: {
            // Le pavé numérique n'a pas de touche pour se fermer.
            if focus == .rent || focus == .charges {
                Button("OK") { focus = nil }.barGlass()
            }
        } content: { index in
            switch NewHomeModel.Step(rawValue: index) {
            case .home: home
            case .tenant: tenant
            case .rent: rent
            case .delivery: delivery
            case .check: check
            case nil: EmptyView()
            }
        }
        .interactiveDismissDisabled(model.hasChanges)
        .onChange(of: focus) { old, _ in
            if old == .rent || old == .charges { form.formatAmounts() }
        }
        .saveFailureAlert(isPresented: $form.saveFailed)
    }

    private func next() {
        focus = nil
        if model.step == .check {
            if model.add() { dismiss() }
        } else {
            model.next()
        }
    }

    // MARK: Les questions

    private var home: some View {
        StepForm(title: "Quel logement louez-vous ?", reason: "Donnez-lui un nom que vous reconnaîtrez.") {
            Section {
                TextRow(title: "Nom", text: $form.input.label, prompt: Text("Studio, maison…"))
                    .field(.label, $focus, next: .street)
                TextRow(title: "Adresse", text: $form.input.address.street, prompt: Text("Numéro et rue"))
                    .textContentType(.streetAddressLine1)
                    .autocorrectionDisabled()
                    .field(.street, $focus, next: .city)
                TextRow(title: "Ville", text: $form.input.address.city, prompt: Text("Code postal et ville"))
                    .autocorrectionDisabled()
                    .focused($focus, equals: .city)
                    .submitLabel(.next)
                    .onSubmit(model.next)
            }
        }
    }

    private var tenant: some View {
        StepForm(title: "Qui est le locataire ?", reason: "Son nom figurera sur chaque quittance.") {
            Section {
                TenantRows(model: form, focus: $focus, next: nil)
            }
            Section {
                DateRow(
                    title: "Entrée",
                    date: Binding { form.input.start } set: { if let day = $0 { form.input.start = day } },
                    suggestion: form.input.start
                )
            }
        }
    }

    private var rent: some View {
        StepForm(title: "Quel est le loyer ?", reason: "Les charges sont indiquées à part sur la quittance.") {
            Section {
                amount("Loyer hors charges", $form.input.rentText, .rent, .invalidRent)
                amount("Charges", $form.input.chargesText, .charges, .invalidCharges)
                if let total = form.input.monthlyTotal { AmountRow(title: Text("Total par mois"), amount: total, isTotal: true) }
            }
            Section {
                PillChoice(selection: $form.input.chargesKind, options: [.provision, .flatRate]) { kind in
                    switch kind {
                    case .provision: Text("Provision")
                    case .flatRate: Text("Forfait")
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } header: {
                FormHeader(Text("Type de charges"))
            }
            Section {
                DueDayRow(day: $form.input.dueDay)
            }
        }
    }

    private func amount(_ title: LocalizedStringKey, _ text: Binding<String>, _ field: HomeField, _ problem: HomeProblem) -> some View {
        // Pendant la saisie, un montant est souvent incomplet.
        let problem = focus == field ? nil : model.problem(problem)
        return FormRow(Text(title), problem: problem?.text, isField: true) {
            AmountField(title: title, text: text)
                .accessibilityHint(problem?.text ?? Text(verbatim: ""))
        }
        .focused($focus, equals: field)
    }

    private var delivery: some View {
        StepForm(title: "Comment remettre les quittances ?", reason: "Vous pourrez changer d’avis à tout moment.") {
            Section {
                PillChoice(selection: $model.delivery, options: [.email, .paper]) { delivery in
                    switch delivery {
                    case .email: Text("Par e-mail")
                    case .paper: Text("Imprimées")
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } footer: {
                if model.delivery == .paper {
                    FormFooter(Text("Vous imprimerez chaque quittance. Vous pourrez ajouter l’accord du locataire plus tard."))
                }
            }
            if model.delivery == .email {
                Section {
                    TextRow(
                        title: "E-mail", text: $form.input.email, prompt: Text(verbatim: "nom@exemple.fr"),
                        problem: focus == .email ? nil : model.problem(.invalidEmail)?.text
                    )
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focus, equals: .email)
                    .submitLabel(.done)
                    DateRow(title: "Accord donné le", date: $form.input.emailConsentOn, suggestion: form.today, emptyText: "Choisir", latest: form.today)
                } footer: {
                    FormFooter(Text("Indiquez le jour où votre locataire a accepté de recevoir ses quittances par e-mail."))
                }
            }
        }
    }

    private var check: some View {
        StepForm(title: "Tout est juste ?", reason: "Touchez une ligne pour la corriger.") {
            Section {
                ForEach(model.answers) { answer in
                    LinkRow(title: Text(verbatim: answer.title), detail: Text(verbatim: answer.detail)) { model.correct(answer.id) }
                }
            }
        }
    }
}

private extension View {
    func field(_ field: HomeField, _ focus: FocusState<HomeField?>.Binding, next: HomeField) -> some View {
        focused(focus, equals: field).submitLabel(.next).onSubmit { focus.wrappedValue = next }
    }
}

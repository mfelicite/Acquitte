import AcquitteCore
import AcquitteData
import Foundation
import Testing
@testable import Acquitte

@MainActor
@Suite("Logique des écrans")
struct ViewModelTests {
    private let store: RentalStore
    private let system = FakeSystem()
    private let today = CivilDate(year: 2027, month: 1, day: 5)!

    init() throws {
        store = try RentalStore(.memory)
    }

    private func saveLandlord() throws {
        let identity = LandlordIdentity(name: "Claire Vasseur", kind: .person, address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon"))
        try store.saveLandlord(identity, newSignature: Data([1]))
    }

    private func fill(_ form: HomeFormModel) {
        form.input.label = "Studio des Lilas"
        form.input.address = PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon")
        form.tenants[0].name = "Hugo Lemaire"
        form.input.rentText = "650"
        form.input.chargesText = "70"
    }

    private func thisMonth(_ now: @escaping () -> Date) -> ThisMonthViewModel {
        ThisMonthViewModel(store: store, entitlements: system.entitlements, services: system.services, now: now)
    }

    private func instant(_ day: CivilDate) -> Date {
        day.startDate(in: Calendar(identifier: .gregorian))!
    }

    // MARK: Logement

    @Test("Aucun reproche avant la première tentative, puis seulement ce qui reste à corriger")
    func problemsAppearOnFirstAttempt() throws {
        try saveLandlord()
        let form = HomeFormModel(store: store, today: today)
        #expect(form.problems.isEmpty)
        #expect(!form.hasChanges)
        #expect(!form.save())
        #expect(form.problems.first == .missingLabel)
        fill(form)
        #expect(form.problems.isEmpty)
        #expect(form.hasChanges)
        #expect(form.monthlyTotal == FrenchText.euros(720))
        #expect(form.save())
        #expect(store.homes.map(\.label) == ["Studio des Lilas"])
    }

    @Test("Création : on n'avance qu'avec des réponses, et rien n'est enregistré avant la fin")
    func newHome() throws {
        try saveLandlord()
        let model = NewHomeModel(store: store, today: today)
        #expect(!model.hasChanges)
        model.next()
        #expect(model.step == .home)
        #expect(!model.isReady)

        fill(model.form)
        model.next()
        model.next()
        #expect(model.step == .rent)
        model.form.input.rentText = "abc"
        #expect(!model.isReady)
        #expect(model.problem(.invalidRent) == .invalidRent)
        model.form.input.rentText = ""
        #expect(model.problem(.invalidRent) == nil)
        model.form.input.rentText = "650"
        model.next()
        #expect(model.form.input.rentText == "650,00")

        // Par e-mail, il faut l'adresse et l'accord.
        #expect(model.step == .delivery)
        #expect(!model.isReady)
        model.form.input.email = "hugo@example"
        model.form.input.emailConsentOn = today
        #expect(!model.isReady)
        #expect(model.problem(.invalidEmail) == .invalidEmail)
        model.form.input.email = "hugo@example.com"
        model.next()
        #expect(model.step == .check)
        #expect(model.answers.map(\.title) == ["Studio des Lilas", "Hugo Lemaire", "\(FrenchText.euros(720)) par mois", "Quittances par e-mail"])
        #expect(store.homes.isEmpty)
        #expect(model.add())
        #expect(store.homes.first?.lease.email == "hugo@example.com")
    }

    @Test("Création : une ligne ramène à sa question, puis on revient à la vérification")
    func correctAnAnswer() throws {
        let model = NewHomeModel(store: store, today: today)
        fill(model.form)
        model.form.input.email = "hugo@example.com"
        model.delivery = .paper
        for _ in 0..<4 { model.next() }
        #expect(model.step == .check)
        model.correct(.tenant)
        model.back()
        #expect(model.step == .check)
        model.correct(.tenant)
        model.form.tenants[0].name = ""
        model.next()
        #expect(model.step == .tenant)
        model.form.tenants[0].name = "Awa Diallo"
        model.next()
        #expect(model.step == .check)
        model.back()
        #expect(model.step == .delivery)
        model.next()
        // Imprimées : l'adresse saisie avant de changer d'avis n'est pas gardée.
        #expect(model.add())
        #expect(store.homes.first?.lease.tenantNames == ["Awa Diallo"])
        #expect(store.homes.first?.lease.email == nil)
    }

    // MARK: Première ouverture

    private func onboarding(in other: RentalStore? = nil, _ onFinished: @escaping () -> Void = {}) -> OnboardingModel {
        let model = OnboardingModel(store: other ?? store, today: today, onFinished: onFinished)
        model.next()
        model.next()
        model.identity.name = "Claire Vasseur"
        model.next()
        model.identity.address = PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon")
        model.next()
        return model
    }

    @Test("Première ouverture : une question à la fois, l'essai n'est pas obligatoire")
    func onboardingSteps() {
        let model = OnboardingModel(store: store, today: today) {}
        #expect(model.step == nil)
        model.next()
        #expect(model.step == .trial)
        #expect(model.example.status == .pending)
        model.tryReceiving()
        #expect(model.example.isPaid)
        model.next()
        #expect(model.step == .name)
        model.next()
        #expect(model.step == .name)
        model.identity.name = "Claire Vasseur"
        model.next()
        #expect(model.step == .address)
        #expect(!model.isReady)
        model.back()
        model.back()
        model.back()
        #expect(model.step == nil)
    }

    @Test("Première ouverture : le bailleur s'enregistre à la fin, avec ou sans signature")
    func onboardingSaves() throws {
        var isFinished = false
        let model = onboarding { isFinished = true }
        #expect(model.step == .signature)
        #expect(store.landlord == nil)
        model.finish(signature: nil)
        #expect(isFinished)
        #expect(store.landlord?.identity.name == "Claire Vasseur")
        #expect(store.landlord?.signature == nil)
        let other = try RentalStore(.memory)
        onboarding(in: other).finish(signature: Data([1]))
        #expect(other.landlord?.signature == Data([1]))
    }

    @Test("Second iPhone : le bailleur arrivé d'iCloud pendant l'accueil n'est pas remplacé, et l'app s'ouvre")
    func onboardingOnSecondPhone() throws {
        let store = store
        let app = AppModel(makeStore: { store })
        app.open()
        guard case .welcoming(let welcome) = app.state else { Issue.record("L'accueil doit s'afficher"); return }
        #expect(!welcome.isAlreadyKnown)
        let synced = LandlordIdentity(name: "SCI du Moulin", kind: .sci, address: PostalAddress(street: "1 rue Neuve", city: "69001 Lyon"))
        try store.saveLandlord(synced, newSignature: Data([9]))
        #expect(welcome.isAlreadyKnown)
        welcome.identity.name = "Claire Vasseur"
        welcome.finish(signature: nil)
        #expect(store.landlord?.identity == synced)
        #expect(store.landlord?.signature == Data([9]))
        guard case .ready(let main) = app.state else { Issue.record("L'app doit s'ouvrir"); return }
        // Le signal arrive aussi : l'app n'est pas reconstruite.
        welcome.skip()
        guard case .ready(let same) = app.state else { Issue.record("L'app doit rester ouverte"); return }
        #expect(same === main)
    }

    @Test("Une signature remise à plus tard est demandée avant le premier document, puis le loyer reprend")
    func postponedSignature() throws {
        onboarding().finish(signature: nil)
        let form = HomeFormModel(store: store, today: today)
        fill(form)
        #expect(form.save())
        let now = instant(today)
        let model = thisMonth { now }
        let id = try #require(store.homes.first?.id)

        model.receiveRent(id)
        #expect(model.isSigning)
        #expect(model.issue == nil)
        // Annuler ne mène nulle part.
        model.isSigning = false
        model.signatureClosed()
        #expect(model.issue == nil)

        model.receiveRent(id)
        try model.saveSignature(Data([1]))
        model.isSigning = false
        model.signatureClosed()
        #expect(model.issue != nil)
        #expect(store.landlord?.identity.name == "Claire Vasseur")
    }

    @Test("Ajouter puis retirer des locataires ; il reste toujours un champ")
    func tenants() throws {
        try saveLandlord()
        let form = HomeFormModel(store: store, today: today)
        fill(form)
        _ = form.addTenant()
        form.tenants[1].name = "Awa Diallo"
        #expect(form.input.tenantNames == ["Hugo Lemaire", "Awa Diallo"])
        form.removeTenants(at: [0])
        #expect(form.input.tenantNames == ["Awa Diallo"])
        form.removeTenants(at: [0])
        #expect(form.input.tenantNames == [""])
    }

    @Test("Les montants se mettent en forme ; un texte illisible reste tel quel")
    func amounts() {
        let form = HomeFormModel(store: store, today: today)
        form.input.rentText = "650"
        form.input.chargesText = "abc"
        form.formatAmounts()
        #expect(form.input.rentText == "650,00")
        #expect(form.input.chargesText == "abc")
        #expect(form.input.monthlyTotal == nil)
    }

    // MARK: Vous

    @Test("Vous : on repart de ce qui est enregistré, et un changement se voit")
    func landlordForm() throws {
        try saveLandlord()
        let form = LandlordFormModel(store: store)
        #expect(!form.hasChanges)
        form.identity.kind = .sci
        #expect(form.hasChanges)
        #expect(form.save())
        #expect(store.landlord?.identity.kind == .sci)
        #expect(store.landlord?.signature == Data([1]))
    }

    // MARK: Ce mois-ci et Réglages

    @Test("Une carte par logement ; le mois d'entrée est compté au nombre de jours")
    func cards() throws {
        try saveLandlord()
        let form = HomeFormModel(store: store, today: today)
        fill(form)
        form.input.start = CivilDate(year: 2027, month: 1, day: 17)!
        #expect(form.save())

        let january = instant(today)
        #expect(thisMonth { january }.cards.map(\.amount) == [FrenchText.shortEuros(Decimal(string: "348.39")!)])
        let december = instant(CivilDate(year: 2026, month: 12, day: 31)!)
        #expect(thisMonth { december }.cards.map(\.amount) == [nil])
    }

    @Test("Le mois change quand on revient dans l'app")
    func monthChange() {
        var now = instant(CivilDate(year: 2027, month: 1, day: 31)!)
        let model = thisMonth { now }
        #expect(model.title(locale: Locale(identifier: "fr_FR")) == "Janvier 2027")
        now = instant(CivilDate(year: 2027, month: 2, day: 1)!)
        model.refresh()
        #expect(model.title(locale: Locale(identifier: "fr_FR")) == "Février 2027")
    }

    @Test("Réglages ouvre le bon logement, et sa modification se voit aussitôt")
    func settings() throws {
        try saveLandlord()
        let form = HomeFormModel(store: store, today: today)
        fill(form)
        #expect(form.save())
        let settings = SettingsViewModel(
            store: store, reminders: system.reminders, lock: system.lock, entitlements: system.entitlements, today: today
        )
        #expect(settings.landlordName == "Claire Vasseur")
        settings.editHome(try #require(settings.homes.first).id)
        let edit = try #require(settings.homeForm)
        #expect(edit.input.rentText == "650,00")
        edit.input.label = "Studio"
        #expect(edit.save())
        #expect(settings.homes.map(\.name) == ["Studio"])
    }

    // MARK: Ouverture

    @Test("Si les données ne s'ouvrent pas, on peut réessayer")
    func openingFailure() throws {
        struct Locked: Error {}
        var isLocked = true
        let store = store
        let app = AppModel(lock: system.lock, entitlements: system.entitlements, reminders: system.reminders, makeStore: { if isLocked { throw Locked() } else { store } })
        app.open()
        guard case .failed = app.state else { Issue.record("L'échec doit se voir"); return }
        isLocked = false
        app.open()
        // Sans bailleur, l'app se présente d'abord.
        guard case .welcoming(let onboarding) = app.state else { Issue.record("La seconde tentative doit aboutir"); return }
        onboarding.finish(signature: nil)
        guard case .ready = app.state else { Issue.record("L'app doit s'ouvrir"); return }
    }

    // MARK: Verrouillage

    @Test("Le verrouillage s'allume avec Face ID, se ferme en quittant l'app, et ne se présente qu'une fois au retour")
    func lock() async {
        let lock = system.lock
        lock.lock()
        #expect(!lock.isLocked)
        system.authentication = .cancelled
        await lock.setEnabled(true)
        #expect(!lock.isEnabled)
        system.authentication = .success
        await lock.setEnabled(true)
        #expect(lock.isEnabled)
        #expect(!lock.isLocked)

        lock.lock()
        #expect(lock.isLocked)
        system.authentication = .cancelled
        let count = system.authenticationCount
        await lock.appear()
        await lock.appear()
        #expect(system.authenticationCount == count + 1)
        #expect(lock.isLocked)
        system.authentication = .failed
        await lock.unlock()
        #expect(lock.problem == .failed)
        system.authentication = .success
        await lock.unlock()
        #expect(!lock.isLocked)
        #expect(lock.problem == nil)
        #expect(system.lock.isLocked)
    }

    @Test("Éteindre le verrouillage demande Face ID ; sans code sur l'iPhone, l'app l'explique")
    func lockSettings() async {
        let lock = system.lock
        system.authentication = .unavailable
        await lock.setEnabled(true)
        #expect(lock.problem == .noPasscode)
        #expect(!lock.isEnabled)
        system.authentication = .success
        await lock.setEnabled(true)
        system.authentication = .failed
        await lock.setEnabled(false)
        #expect(lock.isEnabled)
    }
}

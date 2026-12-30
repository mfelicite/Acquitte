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
        #expect(!form.proceed())
        #expect(form.problems.first == .missingLabel)
        fill(form)
        #expect(form.problems.isEmpty)
        #expect(form.hasChanges)
        #expect(form.monthlyTotal == FrenchText.euros(720))
        #expect(form.proceed())
        #expect(store.homes.map(\.label) == ["Studio des Lilas"])
    }

    @Test("Première ouverture : rien n'est enregistré avant la fin, puis tout l'est")
    func firstLaunch() throws {
        let form = HomeFormModel(store: store, today: today)
        fill(form)
        #expect(!form.proceed())
        #expect(form.path == [.landlord])
        #expect(!form.finish())
        #expect(store.homes.isEmpty)
        #expect(store.landlord == nil)

        let landlord = try #require(form.landlordForm)
        landlord.identity = LandlordIdentity(name: "Claire Vasseur", kind: .person, address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon"))
        #expect(!form.finish())
        #expect(landlord.problems == [.missingSignature])
        landlord.signature = Data([1])
        #expect(form.finish())
        #expect(store.homes.count == 1)
        #expect(store.landlord?.signature == Data([1]))
        #expect(HomeFormModel(store: store, today: today).landlordForm == nil)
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
        #expect(form.monthlyTotal == nil)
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
        #expect(form.proceed())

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
        #expect(form.proceed())
        let settings = SettingsViewModel(
            store: store, reminders: system.reminders, lock: system.lock, entitlements: system.entitlements, today: today
        )
        #expect(settings.landlordName == "Claire Vasseur")
        settings.editHome(try #require(settings.homes.first).id)
        let edit = try #require(settings.homeForm)
        #expect(edit.input.rentText == "650,00")
        edit.input.label = "Studio"
        #expect(edit.proceed())
        #expect(settings.homes.map(\.name) == ["Studio"])
    }

    // MARK: Ouverture

    @Test("Si les données ne s'ouvrent pas, on peut réessayer")
    func openingFailure() throws {
        struct Locked: Error {}
        var isLocked = true
        let store = store
        let app = AppModel(lock: system.lock, entitlements: system.entitlements, reminders: system.reminders) { if isLocked { throw Locked() } else { store } }
        app.open()
        guard case .failed = app.state else { Issue.record("L'échec doit se voir"); return }
        isLocked = false
        app.open()
        guard case .ready = app.state else { Issue.record("La seconde tentative doit aboutir"); return }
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

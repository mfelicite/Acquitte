import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// La saisie d'un logement et de son bail : tout l'écran « Logement » des réglages, et les réponses de `NewHomeModel`.
@Observable
final class HomeFormModel: Identifiable {
    struct Tenant: Identifiable {
        let id = UUID()
        var name: String
    }

    var input: HomeInput
    var tenants: [Tenant] {
        didSet { input.tenantNames = tenants.map(\.name) }
    }
    var saveFailed = false
    private var hasTriedToSave = false

    let today: CivilDate

    @ObservationIgnored private let homeID: UUID?
    @ObservationIgnored private let initialInput: HomeInput
    @ObservationIgnored private let store: RentalStore

    init(store: RentalStore, home: Home? = nil, today: CivilDate) {
        self.store = store
        self.today = today
        homeID = home?.id
        let input = home.map(HomeInput.init(home:)) ?? HomeInput(today: today)
        self.input = input
        initialInput = input
        tenants = input.tenantNames.map(Tenant.init(name:))
    }

    var hasChanges: Bool { input != initialInput }

    /// Les problèmes à montrer : aucun avant la première tentative, puis ceux qui restent.
    var problems: [HomeProblem] { hasTriedToSave ? input.problems : [] }

    /// « 720,00 € », dès que le loyer se lit.
    var monthlyTotal: String? { input.monthlyTotal.map(FrenchText.euros) }

    func addTenant() -> Tenant.ID {
        let tenant = Tenant(name: "")
        tenants.append(tenant)
        return tenant.id
    }

    func removeTenants(at offsets: IndexSet) {
        tenants = tenants.indices.filter { !offsets.contains($0) }.map { tenants[$0] }
        if tenants.isEmpty { _ = addTenant() }
    }

    /// En quittant un champ, « 650 » devient « 650,00 ».
    func formatAmounts() {
        if let rent = Money.parse(input.rentText) { input.rentText = HomeInput.fieldText(rent) }
        if let charges = Money.parse(input.chargesText) { input.chargesText = HomeInput.fieldText(charges) }
    }

    /// `true` si tout est enregistré.
    func save() -> Bool {
        hasTriedToSave = true
        guard let lease = input.lease else { return false }
        do {
            try store.saveHome(id: homeID, label: input.label, address: input.address, lease: lease)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}

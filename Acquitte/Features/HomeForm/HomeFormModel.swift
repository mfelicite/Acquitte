import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de l'écran « Logement ». À la première ouverture, il est suivi de l'écran « Vous » :
/// les deux s'enregistrent ensemble, à la fin.
@Observable
final class HomeFormModel: Identifiable {
    struct Tenant: Identifiable {
        let id = UUID()
        var name: String
    }

    enum Step: Hashable { case landlord }

    var input: HomeInput
    var tenants: [Tenant] {
        didSet { input.tenantNames = tenants.map(\.name) }
    }
    var saveFailed = false
    /// `[.landlord]` quand « Vous » est ouvert.
    var path: [Step] = []
    private var hasTriedToSave = false

    /// L'écran « Vous », tant que le bailleur n'est pas enregistré.
    let landlordForm: LandlordFormModel?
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
        landlordForm = store.landlord == nil ? LandlordFormModel(store: store) : nil
    }

    var hasChanges: Bool { input != initialInput || landlordForm?.hasChanges == true }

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

    /// Passe à « Vous », ou enregistre si le bailleur est déjà connu. `true` si tout est enregistré.
    func proceed() -> Bool {
        hasTriedToSave = true
        guard input.problems.isEmpty else { return false }
        if landlordForm != nil {
            path = [.landlord]
            return false
        }
        return save()
    }

    /// La fin de la première ouverture : le bailleur, puis le logement.
    func finish() -> Bool {
        guard let landlordForm, landlordForm.save() else { return false }
        return save(failure: { landlordForm.saveFailed = true })
    }

    private func save(failure: (() -> Void)? = nil) -> Bool {
        guard let lease = input.lease else { return false }
        do {
            try store.saveHome(id: homeID, label: input.label, address: input.address, lease: lease)
            return true
        } catch {
            if let failure { failure() } else { saveFailed = true }
            return false
        }
    }
}

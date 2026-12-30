import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de l'écran « Réglages » : le bailleur et les logements, à modifier.
@Observable
final class SettingsViewModel: Identifiable {
    struct HomeRow: Identifiable {
        let id: UUID
        let name: String
        let tenants: String
    }

    var homeForm: HomeFormModel?
    var landlordForm: LandlordFormModel?

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let today: CivilDate

    init(store: RentalStore, today: CivilDate) {
        self.store = store
        self.today = today
    }

    /// `nil` tant que le bailleur n'est pas renseigné.
    var landlordName: String? { store.landlord?.identity.displayName }

    var homes: [HomeRow] {
        store.homes.map { HomeRow(id: $0.id, name: $0.label, tenants: FrenchText.list($0.lease.tenantNames)) }
    }

    func editLandlord() {
        landlordForm = LandlordFormModel(store: store)
    }

    func editHome(_ id: UUID) {
        guard let home = store.homes.first(where: { $0.id == id }) else { return }
        homeForm = HomeFormModel(store: store, home: home, today: today)
    }
}

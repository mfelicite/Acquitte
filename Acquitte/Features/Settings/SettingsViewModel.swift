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
    var offer: OfferViewModel?
    let reminders: Reminders
    let lock: AppLock

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let entitlements: Entitlements
    @ObservationIgnored private let today: CivilDate

    init(store: RentalStore, reminders: Reminders, lock: AppLock, entitlements: Entitlements, today: CivilDate) {
        self.store = store
        self.reminders = reminders
        self.lock = lock
        self.entitlements = entitlements
        self.today = today
    }

    /// `nil` tant que le bailleur n'est pas renseigné.
    var landlordName: String? { store.landlord?.identity.displayName }

    var homes: [HomeRow] {
        store.homes.map { HomeRow(id: $0.id, name: $0.label, tenants: FrenchText.list($0.lease.tenantNames)) }
    }

    var plan: Plan? { entitlements.plan }
    var freeDocumentsLeft: Int { entitlements.freeDocumentsLeft(store) ?? 0 }

    /// Une saisie ou un achat est en cours.
    var isBusy: Bool {
        homeForm?.hasChanges == true || landlordForm?.hasChanges == true || offer?.isWorking == true || lock.isAuthenticating
    }

    func setReminders(_ isOn: Bool) async {
        await reminders.setEnabled(isOn, store: store, today: today)
    }

    func openOffer() {
        offer = OfferViewModel(entitlements: entitlements, store: store) { [weak self] in self?.offer = nil }
    }

    func editLandlord() {
        landlordForm = LandlordFormModel(store: store)
    }

    func editHome(_ id: UUID) {
        guard let home = store.homes.first(where: { $0.id == id }) else { return }
        homeForm = HomeFormModel(store: store, home: home, today: today)
    }
}

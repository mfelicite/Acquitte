import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// Les deux onglets de l'app, et ce qui se partage entre eux.
@Observable
final class MainModel {
    enum Tab: Hashable {
        case thisMonth
        case history
    }

    var tab = Tab.thisMonth
    var settings: SettingsViewModel?
    let thisMonth: ThisMonthViewModel
    let history: HistoryViewModel

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let today: () -> CivilDate

    init(
        store: RentalStore, services: DeliveryServices = .system,
        calendar: Calendar = Calendar(identifier: .gregorian), now: @escaping () -> Date = { .now }
    ) {
        let today = { CivilDate(now(), calendar: calendar) }
        self.store = store
        self.today = today
        thisMonth = ThisMonthViewModel(store: store, services: services, calendar: calendar, now: now)
        history = HistoryViewModel(store: store, services: services, today: today)
    }

    /// Sans logement, il n'y a rien à parcourir : pas d'onglets.
    var showsDock: Bool { !store.homes.isEmpty }

    func openSettings() {
        settings = SettingsViewModel(store: store, today: today())
    }
}

import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de l'écran « Ce mois-ci ». La vue l'affiche et lui transmet les gestes, rien de plus.
@Observable
final class ThisMonthViewModel {
    /// Le loyer d'un logement pour le mois affiché.
    struct RentCard: Identifiable, Equatable {
        let id: UUID
        let name: String
        let tenants: String
        /// « 720 € ». `nil` si le bail ne couvre aucun jour du mois.
        let amount: String?
    }

    private(set) var period: Period
    var homeForm: HomeFormModel?
    var settings: SettingsViewModel?

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date

    init(
        store: RentalStore,
        calendar: Calendar = Calendar(identifier: .gregorian),
        now: @escaping () -> Date = { .now }
    ) {
        self.store = store
        self.calendar = calendar
        self.now = now
        period = CivilDate(now(), calendar: calendar).period
    }

    var cards: [RentCard] {
        store.homes.map { home in
            RentCard(
                id: home.id,
                name: home.label,
                tenants: FrenchText.list(home.lease.tenantNames),
                amount: RentCalculator.amountDue(for: period, terms: home.lease.terms).map { FrenchText.shortEuros($0.total) }
            )
        }
    }

    /// À l'ouverture et au retour dans l'app : le mois a pu changer entre-temps.
    func refresh() {
        period = today.period
    }

    func addHome() {
        homeForm = HomeFormModel(store: store, today: today)
    }

    func openSettings() {
        settings = SettingsViewModel(store: store, today: today)
    }

    private var today: CivilDate { CivilDate(now(), calendar: calendar) }

    /// « Janvier 2027 »
    func title(locale: Locale) -> String {
        guard let date = period.firstDay.startDate(in: calendar) else { return "" }
        var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        style = style.month(.wide).year()
        let text = date.formatted(style)
        return text.prefix(1).uppercased(with: locale) + text.dropFirst()
    }
}

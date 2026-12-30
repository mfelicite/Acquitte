import AcquitteCore
import Foundation
import Observation

/// L'état de l'écran « Ce mois-ci ». La vue l'affiche et lui transmet les gestes, rien de plus.
@Observable
final class ThisMonthViewModel {
    private(set) var period: Period

    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date

    init(calendar: Calendar = Calendar(identifier: .gregorian), now: @escaping () -> Date = { .now }) {
        self.calendar = calendar
        self.now = now
        period = CivilDate(now(), calendar: calendar).period
    }

    /// À l'ouverture et au retour dans l'app : le mois a pu changer entre-temps.
    func refresh() {
        period = CivilDate(now(), calendar: calendar).period
    }

    /// « Janvier 2027 »
    func title(locale: Locale) -> String {
        guard let date = period.firstDay.startDate(in: calendar) else { return "" }
        var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        style = style.month(.wide).year()
        let text = date.formatted(style)
        return text.prefix(1).uppercased(with: locale) + text.dropFirst()
    }
}

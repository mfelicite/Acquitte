import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de l'écran « Ce mois-ci ». La vue l'affiche et lui transmet les gestes, rien de plus.
@Observable
final class ThisMonthViewModel {
    /// Le loyer d'un logement pour le mois affiché.
    struct RentCard: Identifiable, Equatable {
        enum Status: Equatable {
            /// Le bail ne couvre aucun jour du mois.
            case nothingDue
            case pending
            case partial(remaining: String, received: String, fraction: Double)
            case paid(advance: String?, document: IssuedReceipt?)
        }

        let id: UUID
        let name: String
        let tenants: String
        /// « 720 € ». `nil` si rien n'est dû.
        let amount: String?
        let status: Status

        var isPaid: Bool { if case .paid = status { true } else { false } }
    }

    private(set) var period: Period
    var homeForm: HomeFormModel?
    var issue: IssueViewModel?
    var document: DocumentViewModel?

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let services: DeliveryServices
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date

    init(
        store: RentalStore,
        services: DeliveryServices = .system,
        calendar: Calendar = Calendar(identifier: .gregorian),
        now: @escaping () -> Date = { .now }
    ) {
        self.store = store
        self.services = services
        self.calendar = calendar
        self.now = now
        period = CivilDate(now(), calendar: calendar).period
    }

    var cards: [RentCard] {
        store.homes.map { home in
            let month = store.month(period, home: home)
            return RentCard(
                id: home.id,
                name: home.label,
                tenants: FrenchText.list(home.lease.tenantNames),
                amount: month.map { FrenchText.shortEuros($0.due.total) },
                status: status(of: month)
            )
        }
    }

    private func status(of month: RentMonth?) -> RentCard.Status {
        guard let month else { return .nothingDue }
        let settlement = month.settlement
        return switch settlement.status {
        case .pending: .pending
        case .partial: .partial(
            remaining: FrenchText.shortEuros(settlement.remaining), received: FrenchText.shortEuros(settlement.received),
            fraction: Double(Money.cents(settlement.received)) / Double(Money.cents(month.due.total))
        )
        case .paid: .paid(advance: settlement.advance > 0 ? FrenchText.shortEuros(settlement.advance) : nil, document: month.document)
        }
    }

    /// Combien de loyers sont reçus en entier, sur ceux qui sont dus.
    var progress: (paid: Int, due: Int) {
        let due = cards.filter { $0.status != .nothingDue }
        return (due.filter(\.isPaid).count, due.count)
    }

    /// À l'ouverture et au retour dans l'app : le mois a pu changer entre-temps.
    func refresh() {
        period = today.period
    }

    func addHome() {
        homeForm = HomeFormModel(store: store, today: today)
    }

    func receiveRent(_ homeID: UUID) {
        guard let home = store.home(homeID), let month = store.month(period, home: home) else { return }
        issue = IssueViewModel(store: store, home: home, month: month, today: today, services: services) { [weak self] in
            self?.issue = nil
        }
    }

    func open(_ receipt: IssuedReceipt) {
        document = DocumentViewModel(store: store, documentID: receipt.id, today: today, services: services)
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

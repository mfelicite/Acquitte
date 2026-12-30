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

    /// Le loyer d'un mois passé, encore dû en tout ou en partie.
    struct LateRent: Identifiable, Equatable {
        struct ID: Hashable {
            let homeID: UUID
            let period: Period
        }

        let id: ID
        let name: String
        /// Ce qui reste à recevoir : « 720 € ».
        let remaining: String
        let isPartial: Bool
    }

    private(set) var period: Period
    var newHome: NewHomeModel?
    /// La signature remise à plus tard est demandée avant le premier document.
    var isSigning = false
    var issue: IssueViewModel?
    var document: DocumentViewModel?
    var offer: OfferViewModel?

    /// Ce que la signature ou l'achat permettra de reprendre.
    @ObservationIgnored private var waiting: (() -> Void)?
    @ObservationIgnored private let entitlements: Entitlements
    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let services: DeliveryServices
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date

    init(
        store: RentalStore,
        entitlements: Entitlements,
        services: DeliveryServices = .system,
        calendar: Calendar = Calendar(identifier: .gregorian),
        now: @escaping () -> Date = { .now }
    ) {
        self.store = store
        self.entitlements = entitlements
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

    /// Les loyers des mois passés, le plus ancien d'abord.
    var lateRents: [LateRent] {
        store.homes.flatMap { home in
            home.lateRents(before: period) { store.month($0, home: home) }.map { rent in
                LateRent(
                    id: .init(homeID: home.id, period: rent.due.period),
                    name: home.label,
                    remaining: FrenchText.shortEuros(rent.settlement.remaining),
                    isPartial: rent.settlement.status == .partial
                )
            }
        }
        .sorted { $0.id.period < $1.id.period }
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
    var progress: RentRoundup { store.roundup(for: period) }

    /// À l'ouverture et au retour dans l'app : le mois a pu changer entre-temps.
    func refresh() {
        period = today.period
    }

    func addHome() {
        newHome = NewHomeModel(store: store, today: today)
    }

    /// Le loyer du mois affiché, ou celui d'un mois passé.
    func receiveRent(_ homeID: UUID, for latePeriod: Period? = nil, share: IssueViewModel.Share = .all) {
        guard let home = store.home(homeID), let month = store.month(latePeriod ?? period, home: home) else { return }
        guard hasSignature else {
            waiting = { [weak self] in self?.receiveRent(homeID, for: latePeriod, share: share) }
            isSigning = true
            return
        }
        guard entitlements.canIssue(store) else {
            waiting = { [weak self] in self?.receiveRent(homeID, for: latePeriod, share: share) }
            offer = OfferViewModel(entitlements: entitlements, store: store) { [weak self] in self?.offer = nil }
            return
        }
        issue = IssueViewModel(store: store, home: home, month: month, today: today, share: share, services: services) { [weak self] in
            self?.issue = nil
        }
    }

    /// L'écran d'achat s'est refermé : si l'achat est fait, on reprend où l'on en était.
    func offerClosed() {
        resume(if: entitlements.canIssue(store))
    }

    private var hasSignature: Bool { store.landlord?.signature != nil }

    func saveSignature(_ signature: Data) throws {
        guard let landlord = store.landlord else { return }
        try store.saveLandlord(landlord.identity, newSignature: signature)
    }

    /// La signature s'est refermée : si elle est faite, on reprend le loyer demandé.
    func signatureClosed() {
        resume(if: hasSignature)
    }

    private func resume(if isAllowed: Bool) {
        let action = waiting
        waiting = nil
        if isAllowed { action?() }
    }

    /// La réponse à un rappel. Un loyer déjà payé montre son document.
    func answer(_ answer: ReminderAnswer) {
        guard let home = store.home(answer.rent.homeID), let month = store.month(answer.rent.period, home: home) else { return }
        if !month.settlement.isFullyPaid {
            receiveRent(home.id, for: answer.rent.period, share: answer.choice == .part ? .part : .all)
        } else if let receipt = month.document {
            open(receipt)
        }
    }

    /// Une saisie, un envoi ou un achat est en cours.
    var isBusy: Bool { newHome?.hasChanges == true || isSigning || issue?.isBusy == true || document?.isBusy == true || offer?.isWorking == true }

    /// Referme ce qui est ouvert. `true` s'il y avait quelque chose.
    func closeSheets() -> Bool {
        let hadSheet = newHome != nil || isSigning || issue != nil || document != nil || offer != nil
        waiting = nil
        newHome = nil
        isSigning = false
        issue = nil
        document = nil
        offer = nil
        return hadSheet
    }

    func open(_ receipt: IssuedReceipt) {
        document = DocumentViewModel(store: store, documentID: receipt.id, today: today, services: services)
    }

    private var today: CivilDate { CivilDate(now(), calendar: calendar) }

    /// « Janvier 2027 » : le mois affiché, ou un autre.
    func title(of other: Period? = nil, locale: Locale) -> String {
        (other ?? period).title(locale: locale, calendar: calendar)
    }
}

extension Period {
    /// « Janvier 2027 »
    func title(locale: Locale, calendar: Calendar = Calendar(identifier: .gregorian)) -> String {
        guard let date = firstDay.startDate(in: calendar) else { return "" }
        var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        style = style.month(.wide).year()
        let text = date.formatted(style)
        return text.prefix(1).uppercased(with: locale) + text.dropFirst()
    }
}

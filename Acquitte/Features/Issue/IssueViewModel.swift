import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de « Loyer reçu » : ce que l'on vient de recevoir, et le document qui en résulte.
/// Rien n'est enregistré avant que le document soit parti.
@Observable
final class IssueViewModel: Identifiable {
    enum Share: Hashable {
        /// Tout, ou tout ce qui reste.
        case all
        case part
    }

    /// Ce que le document sera, une fois la somme saisie.
    enum Outcome: Equatable {
        case receipt
        /// Le total est atteint après plusieurs versements.
        case completingReceipt
        case receiptWithAdvance(String)
        case partial
    }

    var share = Share.all { didSet { rebuild() } }
    var receivedOn: CivilDate { didSet { rebuild() } }
    var source = PaymentSource.tenant { didSet { rebuild() } }
    var amountText = "" { didSet { rebuild() } }
    var consent: ConsentModel?
    var saveFailed = false

    private(set) var draft: Result<DocumentDraft, DraftProblem> = .failure(.missingAmount)
    @ObservationIgnored private(set) lazy var delivery = DeliveryModel(services: services) { [weak self] in self?.delivered($0) }

    let homeName: String
    let today: CivilDate
    let month: RentMonth

    @ObservationIgnored private let homeID: UUID
    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let services: DeliveryServices
    @ObservationIgnored private let onIssued: () -> Void
    /// La remise faite, tant que le document n'est pas enregistré.
    @ObservationIgnored private var pendingDelivery: DocumentDelivery?

    init(
        store: RentalStore, home: Home, month: RentMonth, today: CivilDate, share: Share = .all, services: DeliveryServices, onIssued: @escaping () -> Void
    ) {
        self.store = store
        self.month = month
        self.today = today
        self.services = services
        self.share = share
        self.onIssued = onIssued
        homeID = home.id
        homeName = home.label
        receivedOn = today
        rebuild()
    }

    // MARK: Ce que montre l'écran

    /// « Loyer de janvier », « Loyer de décembre 2026 » pour une autre année que celle en cours.
    var title: String {
        let period = month.due.period
        let year = period.year == today.year ? "" : " \(period.year)"
        return String(localized: "Loyer \(FrenchText.ofMonth(period) + year)")
    }
    var previousPayments: [PaymentEntry] { month.payments }
    var hasPreviousPayments: Bool { !month.payments.isEmpty }
    var remainingBefore: Decimal { month.settlement.remaining }

    /// Ce qui a été saisi ne se perd pas sans prévenir.
    var hasChanges: Bool { share == .part && !amountText.isEmpty }

    /// Quelque chose est en cours : on ne referme pas l'écran tout seul.
    var isBusy: Bool { hasChanges || delivery.isActive || consent != nil || saveFailed }

    private var newPayment: PaymentEntry? {
        let amount = share == .all ? remainingBefore : Money.parse(amountText)
        return amount.flatMap { $0 > 0 ? PaymentEntry(amount: $0, receivedOn: receivedOn, source: source) : nil }
    }

    private var settlement: PeriodSettlement? {
        newPayment.map { PaymentLedger.settle(due: month.due, payments: month.payments + [$0]) }
    }

    var outcome: Outcome? {
        guard let settlement else { return nil }
        guard settlement.isFullyPaid else { return .partial }
        if settlement.advance > 0 { return .receiptWithAdvance(FrenchText.shortEuros(settlement.advance)) }
        return hasPreviousPayments ? .completingReceipt : .receipt
    }

    /// « Reste dû » tant qu'il manque quelque chose, « Total reçu » ensuite.
    var remaining: Decimal? { settlement.flatMap { $0.isFullyPaid ? nil : $0.remaining } }
    var totalReceived: Decimal? { settlement?.received }

    /// Le problème à montrer. Un champ encore vide n'en est pas un.
    var problem: DraftProblem? {
        if share == .part {
            if amountText.isEmpty { return nil }
            if Money.parse(amountText) == nil { return .unreadableAmount }
        }
        if case .failure(let problem) = draft { return problem }
        return nil
    }

    private var home: Home? { store.home(homeID) }
    var canEmail: Bool { home?.delivery.canEmail == true }
    var tenants: String { FrenchText.list(home?.lease.tenantNames ?? []) }
    var consentDate: CivilDate? { canEmail ? home?.lease.emailConsentOn : nil }

    var outgoing: OutgoingDocument? {
        guard case .success(let draft) = draft else { return nil }
        return OutgoingDocument(
            content: draft.content, period: month.due.period, pdf: draft.pdf, recipient: canEmail ? home?.lease.email : nil
        )
    }

    // MARK: Gestes

    func askForConsent() {
        consent = home.map { ConsentModel(store: store, home: $0, today: today) }
    }

    func formatAmount() {
        if let amount = Money.parse(amountText) { amountText = HomeInput.fieldText(amount) }
    }

    private func rebuild() {
        guard let home, let landlord = store.landlord, let newPayment else {
            draft = .failure(.missingAmount)
            return
        }
        draft = store.draft(ReceiptRequest(
            number: store.nextNumber(for: month.due.period), issuedOn: today, landlord: landlord.identity,
            tenantNames: home.lease.tenantNames, propertyAddress: home.address, chargesKind: home.lease.terms.chargesKind,
            due: month.due, payments: month.payments + [newPayment]
        ))
    }

    private func delivered(_ method: DeliveryMethod) {
        pendingDelivery = DocumentDelivery(method: method, on: today)
        save()
    }

    /// Enregistre le versement et le document. En cas d'échec, l'écran reste ouvert et permet de réessayer.
    func save() {
        guard let pendingDelivery, case .success(let draft) = draft else { return }
        do {
            try store.issue(homeID: homeID, request: draft.request, content: draft.content, pdf: draft.pdf, delivery: pendingDelivery)
            self.pendingDelivery = nil
            onIssued()
        } catch {
            saveFailed = true
        }
    }
}

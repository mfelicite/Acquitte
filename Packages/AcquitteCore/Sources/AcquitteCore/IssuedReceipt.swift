import Foundation

/// Comment un document a été remis.
public enum DeliveryMethod: String, Codable, Sendable, CaseIterable {
    case emailed
    /// L'e-mail attend dans les brouillons de Mail : il n'est pas parti.
    case drafted
    case printed
    case shared
}

public struct DocumentDelivery: Hashable, Sendable {
    public let method: DeliveryMethod
    public let on: CivilDate

    public init(method: DeliveryMethod, on: CivilDate) {
        self.method = method
        self.on = on
    }
}

/// Un document émis, avec tout ce qui a servi à le rédiger. Il ne change plus.
public struct IssuedReceipt: Hashable, Sendable, Identifiable {
    public let id: UUID
    public let homeID: UUID
    /// Ce qui a servi à le rédiger : base d'une éventuelle correction.
    public let request: ReceiptRequest
    public let content: ReceiptContent
    /// La dernière remise. `nil` s'il a été créé sans être encore remis.
    public let delivery: DocumentDelivery?
    public let createdAt: Date

    public init(id: UUID, homeID: UUID, request: ReceiptRequest, content: ReceiptContent, delivery: DocumentDelivery?, createdAt: Date) {
        self.id = id
        self.homeID = homeID
        self.request = request
        self.content = content
        self.delivery = delivery
        self.createdAt = createdAt
    }

    public var kind: DocumentKind { content.kind }
    public var number: String { content.number }
    public var period: Period { request.due.period }
}

/// Un loyer pour un mois : ce qui est dû, ce qui est reçu, et le document en vigueur.
public struct RentMonth: Hashable, Sendable {
    public let due: AmountDue
    public let payments: [PaymentEntry]
    public let document: IssuedReceipt?

    /// Dès qu'un document existe, le montant dû est celui qu'il atteste : changer le loyer ensuite
    /// ne rouvre pas un mois déjà réglé. `nil` si rien n'est dû ce mois-là.
    public init?(period: Period, terms: LeaseTerms, payments: [PaymentEntry], document: IssuedReceipt?) {
        guard let due = document?.request.due ?? RentCalculator.amountDue(for: period, terms: terms) else { return nil }
        self.due = due
        self.payments = payments.sorted { $0.receivedOn < $1.receivedOn }
        self.document = document
    }

    public var settlement: PeriodSettlement { PaymentLedger.settle(due: due, payments: payments) }
}

public extension Sequence<IssuedReceipt> {
    /// Le document en vigueur d'un mois : le dernier émis. C'est le seul que l'on corrige,
    /// puisque les suivants tiennent compte des mêmes versements.
    func current(homeID: UUID, period: Period) -> IssuedReceipt? {
        filter { $0.homeID == homeID && $0.period == period }.max {
            ($0.createdAt, $0.number) < ($1.createdAt, $1.number)
        }
    }

    /// Le document qui annule et remplace celui-ci.
    func replacement(of receipt: IssuedReceipt) -> IssuedReceipt? {
        first { $0.request.replaces?.number == receipt.number && $0.homeID == receipt.homeID }
    }

    /// Un autre document en vigueur porte le même numéro : deux iPhone hors ligne l'ont attribué chacun.
    /// Corriger l'un des deux lui donne un nouveau numéro.
    func hasDuplicateNumber(_ receipt: IssuedReceipt) -> Bool {
        replacement(of: receipt) == nil
            && contains { $0.id != receipt.id && $0.number == receipt.number && replacement(of: $0) == nil }
    }
}

import Foundation

public enum PaymentSource: String, Codable, Sendable, CaseIterable {
    case tenant
    case housingAid
}

public struct PaymentEntry: Hashable, Sendable {
    public let amount: Decimal
    public let receivedOn: CivilDate
    public let source: PaymentSource

    /// Returns `nil` when the amount is not at least one cent.
    public init?(amount: Decimal, receivedOn: CivilDate, source: PaymentSource = .tenant) {
        let amount = amount.roundedToCents
        guard amount > 0 else { return nil }
        self.amount = amount
        self.receivedOn = receivedOn
        self.source = source
    }
}

/// Where a month stands once its payments are added up.
public struct Settlement: Hashable, Sendable {
    public enum Status: Hashable, Sendable {
        case pending
        case partial
        case complete
    }

    public let due: AmountDue
    public let received: Decimal
    /// What the housing aid paid directly to the landlord.
    public let receivedFromHousingAid: Decimal
    public let lastPaymentOn: CivilDate?

    public init(due: AmountDue, payments: [PaymentEntry]) {
        self.due = due
        received = payments.reduce(0) { $0 + $1.amount }
        receivedFromHousingAid = payments
            .filter { $0.source == .housingAid }
            .reduce(0) { $0 + $1.amount }
        lastPaymentOn = payments.map(\.receivedOn).max()
    }

    public var status: Status {
        if received == 0 { .pending } else if received < due.total { .partial } else { .complete }
    }

    public var remaining: Decimal { max(due.total - received, 0) }

    /// Money received beyond what is owed. Shown to the landlord, never moved to the next month.
    public var advance: Decimal { max(received - due.total, 0) }
}

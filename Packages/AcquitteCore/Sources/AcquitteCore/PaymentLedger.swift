import Foundation

/// Qui a versé l'argent.
public enum PaymentSource: String, Codable, Sendable, CaseIterable {
    case tenant
    /// Aide au logement versée directement au bailleur (tiers payant).
    case housingAid
}

/// Un versement reçu pour une période.
public struct PaymentEntry: Hashable, Sendable, Codable {
    public var amount: Decimal
    public var receivedOn: CivilDate
    public var source: PaymentSource

    public init(amount: Decimal, receivedOn: CivilDate, source: PaymentSource) {
        self.amount = amount
        self.receivedOn = receivedOn
        self.source = source
    }
}

/// L'état des versements pour une période : ce qui est dû, reçu, restant, en avance.
public struct PeriodSettlement: Hashable, Sendable {
    public let due: AmountDue
    public let fromTenant: Decimal
    public let fromHousingAid: Decimal
    /// Date du dernier versement, celle qui figure sur le document.
    public let lastPaymentDate: CivilDate?

    public var received: Decimal { fromTenant + fromHousingAid }
    public var remaining: Decimal { max(due.total - received, 0) }
    /// Trop-perçu, affiché comme « avance » et jamais imputé tout seul au mois suivant.
    public var advance: Decimal { max(received - due.total, 0) }
    public var isFullyPaid: Bool { received >= due.total }

    public var status: Status {
        if received == 0 { return .pending }
        return isFullyPaid ? .paid : .partial
    }

    public enum Status: Sendable {
        case pending
        case partial
        case paid
    }
}

public enum PaymentLedger {
    /// Additionne tous les versements d'une même période, quelle que soit leur source.
    public static func settle(due: AmountDue, payments: [PaymentEntry]) -> PeriodSettlement {
        func sum(_ source: PaymentSource) -> Decimal {
            payments.filter { $0.source == source }.reduce(Decimal(0)) { $0 + Money.rounded($1.amount) }
        }
        return PeriodSettlement(
            due: due,
            fromTenant: sum(.tenant),
            fromHousingAid: sum(.housingAid),
            lastPaymentDate: payments.map(\.receivedOn).max()
        )
    }
}

import Foundation

public enum ChargesKind: String, Codable, Sendable, CaseIterable {
    /// Provision, adjusted once a year against real costs.
    case provision
    /// Forfait, a fixed amount that is never adjusted.
    case flatRate
}

/// What the lease says about the rent.
public struct LeaseTerms: Hashable, Sendable {
    public enum ValidationError: Error, Equatable {
        case rentNotPositive
        case negativeCharges
        case dueDayOutOfRange
        case endBeforeStart
    }

    public let rent: Decimal
    public let charges: Decimal
    public let chargesKind: ChargesKind
    public let dueDay: Int
    /// First day of the tenancy, included.
    public let start: CivilDate
    /// Last day of the tenancy, included.
    public let end: CivilDate?

    public init(
        rent: Decimal,
        charges: Decimal,
        chargesKind: ChargesKind,
        dueDay: Int,
        start: CivilDate,
        end: CivilDate? = nil
    ) throws(ValidationError) {
        let rent = rent.roundedToCents
        let charges = charges.roundedToCents
        guard rent > 0 else { throw .rentNotPositive }
        guard charges >= 0 else { throw .negativeCharges }
        guard (1...31).contains(dueDay) else { throw .dueDayOutOfRange }
        if let end, end < start { throw .endBeforeStart }
        self.rent = rent
        self.charges = charges
        self.chargesKind = chargesKind
        self.dueDay = dueDay
        self.start = start
        self.end = end
    }

    /// What is owed for `period`, or `nil` when the tenant does not live there that month.
    public func amountDue(for period: RentPeriod) -> AmountDue? {
        let firstDay = max(start, period.firstDay)
        let lastDay = min(end ?? period.lastDay, period.lastDay)
        guard firstDay <= lastDay else { return nil }

        let occupiedDays = lastDay.day - firstDay.day + 1
        return AmountDue(
            period: period,
            firstDay: firstDay,
            lastDay: lastDay,
            rent: prorated(rent, days: occupiedDays, of: period.numberOfDays),
            charges: prorated(charges, days: occupiedDays, of: period.numberOfDays),
            chargesKind: chargesKind
        )
    }

    /// The day the rent is expected, moved inside the days the tenant lives there.
    public func dueDate(for period: RentPeriod) -> CivilDate? {
        guard let due = amountDue(for: period) else { return nil }
        let expected = CivilDate(period: period, day: min(dueDay, period.numberOfDays))
        return min(max(expected, due.firstDay), due.lastDay)
    }

    private func prorated(_ amount: Decimal, days: Int, of total: Int) -> Decimal {
        (amount * Decimal(days) / Decimal(total)).roundedToCents
    }
}

/// The rent and charges owed for one month.
public struct AmountDue: Hashable, Sendable {
    public let period: RentPeriod
    public let firstDay: CivilDate
    public let lastDay: CivilDate
    public let rent: Decimal
    public let charges: Decimal
    public let chargesKind: ChargesKind

    public var total: Decimal { rent + charges }
}

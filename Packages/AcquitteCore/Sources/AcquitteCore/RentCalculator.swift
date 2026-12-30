import Foundation

/// Nature des charges, à faire figurer sur la quittance.
public enum ChargesKind: String, Codable, Sendable, CaseIterable {
    /// Provision sur charges, régularisée chaque année.
    case provision
    /// Forfait de charges, sans régularisation.
    case flatRate
}

/// Les conditions financières d'un bail.
public struct LeaseTerms: Hashable, Sendable, Codable {
    public var rent: Decimal
    public var charges: Decimal
    public var chargesKind: ChargesKind
    public var dueDay: Int
    public var start: CivilDate
    public var end: CivilDate?

    public init(
        rent: Decimal,
        charges: Decimal,
        chargesKind: ChargesKind,
        dueDay: Int,
        start: CivilDate,
        end: CivilDate? = nil
    ) {
        self.rent = rent
        self.charges = charges
        self.chargesKind = chargesKind
        self.dueDay = dueDay
        self.start = start
        self.end = end
    }
}

/// Ce que doit le locataire pour un mois donné.
public struct AmountDue: Hashable, Sendable, Codable {
    public let period: Period
    public let rent: Decimal
    public let charges: Decimal
    /// Premier et dernier jour occupés dans le mois (date d'entrée et de sortie comprises).
    public let firstDay: CivilDate
    public let lastDay: CivilDate

    public var total: Decimal { rent + charges }
    public var occupiedDays: Int { lastDay.day - firstDay.day + 1 }
    public var isProrated: Bool { occupiedDays < period.numberOfDays }
}

public enum RentCalculator {
    /// Montant dû pour `period`, ou `nil` si le bail ne couvre aucun jour de ce mois.
    ///
    /// Mois d'entrée ou de sortie : loyer et charges au prorata des jours réels du mois,
    /// arrondis au centime chacun de leur côté. Le total est la somme des deux arrondis.
    public static func amountDue(for period: Period, terms: LeaseTerms) -> AmountDue? {
        let firstDay = max(period.firstDay, terms.start)
        let lastDay = min(period.lastDay, terms.end ?? period.lastDay)
        guard firstDay <= lastDay else { return nil }

        let days = Decimal(lastDay.day - firstDay.day + 1)
        let daysInMonth = Decimal(period.numberOfDays)
        let isFullMonth = days == daysInMonth

        return AmountDue(
            period: period,
            rent: isFullMonth ? Money.rounded(terms.rent) : Money.rounded(terms.rent * days / daysInMonth),
            charges: isFullMonth ? Money.rounded(terms.charges) : Money.rounded(terms.charges * days / daysInMonth),
            firstDay: firstDay,
            lastDay: lastDay
        )
    }
}

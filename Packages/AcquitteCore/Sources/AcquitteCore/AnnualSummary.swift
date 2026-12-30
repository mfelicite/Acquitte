import Foundation

/// Les loyers encaissés d'un logement sur une année. Un versement compte pour le mois de loyer
/// qu'il règle, quelle que soit sa date de réception.
public struct AnnualSummary: Hashable, Sendable {
    public struct Row: Hashable, Sendable {
        public let period: Period
        public let due: AmountDue
        public let received: Decimal
        public let lastPaymentDate: CivilDate?
        public let isPaid: Bool
        public let documentNumber: String?
    }

    public let year: Int
    public let homeName: String
    public let landlordName: String
    public let rows: [Row]

    /// - Parameters:
    ///   - lastPeriod: le mois en cours. Les mois à venir ne comptent que si un document existe.
    ///   - month: ce qui est enregistré pour un mois, `nil` si rien n'est dû.
    public init(year: Int, home: Home, landlordName: String, lastPeriod: Period, month: (Period) -> RentMonth?) {
        self.year = year
        homeName = home.label
        self.landlordName = landlordName
        rows = (1...12).compactMap { number in
            guard let period = Period(year: year, month: number), let month = month(period) else { return nil }
            // Un mois sans document ne compte que depuis l'ajout du logement et jusqu'au mois en cours.
            let isTracked = period <= lastPeriod && period >= home.trackedSince ?? period
            guard month.document != nil || isTracked else { return nil }
            let settlement = month.settlement
            return Row(
                period: period, due: month.due, received: settlement.received,
                lastPaymentDate: settlement.lastPaymentDate, isPaid: settlement.isFullyPaid,
                documentNumber: month.document?.number
            )
        }
    }

    public var totalReceived: Decimal { rows.reduce(0) { $0 + $1.received } }
    public var totalDue: Decimal { rows.reduce(0) { $0 + $1.due.total } }
    public var paidCount: Int { rows.filter(\.isPaid).count }

    /// Pour un tableur français : séparateur « ; », virgule décimale, UTF-8 avec BOM.
    public var csv: String {
        var lines = ["Logement;Mois;Loyer hors charges;Charges;Total dû;Encaissé;Reçu le;Document"]
        for row in rows {
            lines.append([
                Self.escape(homeName), FrenchText.period(row.period),
                Self.number(row.due.rent), Self.number(row.due.charges), Self.number(row.due.total), Self.number(row.received),
                row.lastPaymentDate.map(Self.date) ?? "", row.documentNumber ?? ""
            ].joined(separator: ";"))
        }
        lines.append("Total;;;;\(Self.number(totalDue));\(Self.number(totalReceived));;")
        return "\u{FEFF}" + lines.joined(separator: "\r\n") + "\r\n"
    }

    /// « 1250,50 » : sans séparateur de milliers, pour que le tableur lise un nombre.
    private static func number(_ value: Decimal) -> String {
        let cents = Money.cents(value)
        return "\(cents / 100)," + (cents % 100 < 10 ? "0" : "") + "\(cents % 100)"
    }

    /// « 05/01/2027 »
    private static func date(_ date: CivilDate) -> String {
        String(format: "%02d/%02d/%04d", date.day, date.month, date.year)
    }

    /// Entoure de guillemets ce qui casserait la ligne. Une apostrophe neutralise un nom
    /// que le tableur prendrait pour une formule.
    private static func escape(_ field: String) -> String {
        let safe = field.first.map { "=+-@".contains($0) } == true ? "'" + field : field
        guard safe.contains(where: { $0 == ";" || $0 == "\"" || $0.isNewline }) else { return safe }
        return "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

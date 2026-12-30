import Foundation

/// Mise en forme française des documents. Un document est toujours en français,
/// quelle que soit la langue de l'iPhone : rien ici ne dépend des réglages de l'appareil.
public enum FrenchText {
    private static let monthNames = [
        "janvier", "février", "mars", "avril", "mai", "juin",
        "juillet", "août", "septembre", "octobre", "novembre", "décembre"
    ]

    /// « janvier 2027 »
    public static func period(_ period: Period) -> String {
        "\(month(period)) \(period.year)"
    }

    /// « janvier »
    public static func month(_ period: Period) -> String {
        monthNames[period.month - 1]
    }

    /// « de janvier », « d’avril », « d’août », « d’octobre »
    public static func ofMonth(_ period: Period) -> String {
        [4, 8, 10].contains(period.month) ? "d’\(month(period))" : "de \(month(period))"
    }

    /// « 1er janvier 2027 », « 5 janvier 2027 »
    public static func date(_ date: CivilDate) -> String {
        "\(day(date.day)) \(period(date.period))"
    }

    /// « 1er janvier », « 5 janvier »
    public static func dayAndMonth(_ date: CivilDate) -> String {
        "\(day(date.day)) \(month(date.period))"
    }

    /// « 1er sept. 2025 », pour les lignes de formulaire.
    public static func shortDate(_ date: CivilDate) -> String {
        let months = ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."]
        return "\(dayNumber(date.day)) \(months[date.month - 1]) \(date.year)"
    }

    /// « 1er », « 5 »
    public static func dayNumber(_ day: Int) -> String {
        day == 1 ? "1er" : String(day)
    }

    /// « du 1er au 31 janvier 2027 », « du 12 au 31 janvier 2027 » au prorata.
    public static func range(from first: CivilDate, to last: CivilDate) -> String {
        first.period == last.period
            ? "du \(day(first.day)) au \(date(last))"
            : "du \(date(first)) au \(date(last))"
    }

    /// « 720,00 € », « 1 250,00 € » (espace fine insécable pour les milliers).
    public static func euros(_ amount: Decimal) -> String {
        let cents = Money.cents(amount)
        let fraction = abs(cents) % 100
        var digits = String(abs(cents) / 100)
        var grouped = ""
        while digits.count > 3 {
            grouped = "\u{202F}" + digits.suffix(3) + grouped
            digits.removeLast(3)
        }
        return "\(cents < 0 ? "-" : "")\(digits)\(grouped),\(fraction < 10 ? "0" : "")\(fraction)\u{00A0}€"
    }

    /// « 720 € », « 464,51 € » : sans les centimes nuls, pour les montants à l'écran.
    /// Les formulaires et les documents écrivent toujours les centimes (`euros`).
    public static func shortEuros(_ amount: Decimal) -> String {
        let full = euros(amount)
        return full.hasSuffix(",00\u{00A0}€") ? String(full.dropLast(5)) + "\u{00A0}€" : full
    }

    /// « A », « A et B », « A, B et C »
    public static func list(_ items: [String]) -> String {
        guard let last = items.last, items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " et " + last
    }

    /// « de Hugo Lemaire », « d’Awa Diallo »
    public static func of(_ name: String) -> String {
        let first = name.prefix(1).folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "fr_FR"))
        return ["a", "e", "i", "o", "u"].contains(first) ? "d’\(name)" : "de \(name)"
    }

    private static func day(_ day: Int) -> String {
        day == 1 ? "1er" : String(day)
    }
}

import Foundation

/// Arrondi et conversions des montants en euros.
public enum Money {
    /// Arrondi au centime le plus proche, moitié vers le haut (0,005 → 0,01).
    public static func rounded(_ value: Decimal) -> Decimal {
        var input = value
        var result = Decimal()
        NSDecimalRound(&result, &input, 2, .plain)
        return result
    }

    /// Montant en centimes entiers, après arrondi au centime.
    public static func cents(_ value: Decimal) -> Int {
        NSDecimalNumber(decimal: rounded(value) * 100).intValue
    }

    /// Montant exact en euros à partir de centimes entiers.
    public static func fromCents(_ cents: Int) -> Decimal {
        Decimal(cents) / 100
    }

    /// Lit un montant saisi au clavier : « 650 », « 650,50 », « 1 250,5 », « 650.5 », « 650 € ».
    /// Renvoie `nil` si le texte n'est pas un montant positif ou nul avec au plus deux décimales.
    public static func parse(_ text: String) -> Decimal? {
        let ignored: Set<Character> = [" ", "\u{00A0}", "\u{202F}", "€"]
        let compact = String(text.filter { !ignored.contains($0) }).replacingOccurrences(of: ",", with: ".")
        guard !compact.isEmpty,
              compact.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ".") }),
              compact.filter({ $0 == "." }).count <= 1 else { return nil }
        let parts = compact.split(separator: ".", omittingEmptySubsequences: false)
        guard !parts[0].isEmpty, parts.count == 1 || (1...2).contains(parts[1].count) else { return nil }
        return Decimal(string: compact, locale: Locale(identifier: "en_US_POSIX"))
    }
}

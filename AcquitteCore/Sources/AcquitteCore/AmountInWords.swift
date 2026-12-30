import Foundation

public enum AmountInWords {
    /// `720` gives « sept cent vingt euros ». Documents are always written in French.
    public static func french(_ amount: Decimal) -> String {
        let amount = amount.roundedToCents
        let euros = amount.rounded(scale: 0, mode: .down)
        let cents = (amount - euros) * 100

        if euros == 0, cents > 0 { return centsInWords(cents) }
        let eurosInWords = "\(spellOut(euros)) \(euroUnit(for: euros))"
        return cents == 0 ? eurosInWords : "\(eurosInWords) et \(centsInWords(cents))"
    }

    private static func centsInWords(_ cents: Decimal) -> String {
        "\(spellOut(cents)) \(cents < 2 ? "centime" : "centimes")"
    }

    private static func euroUnit(for euros: Decimal) -> String {
        if euros < 2 { return "euro" }
        let millions = (euros / 1_000_000).rounded(scale: 0, mode: .down)
        // « un million d’euros », but « un million deux cents euros ».
        return millions > 0 && millions * 1_000_000 == euros ? "d’euros" : "euros"
    }

    private static func spellOut(_ integer: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.numberStyle = .spellOut
        let number = NSDecimalNumber(decimal: integer)
        return formatter.string(from: number) ?? number.stringValue
    }
}

import Foundation

public enum AmountInWords {
    /// Montant en toutes lettres, en français : « sept cent vingt euros et cinquante centimes ».
    ///
    /// Les euros et les centimes sont épelés séparément par `NumberFormatter` (`.spellOut`, `fr_FR`),
    /// avec le singulier pour 0 et 1 (« zéro euro », « un euro », « un centime ») et « d'euros » après un nombre
    /// rond de millions (« deux millions d'euros »).
    public static func french(_ amount: Decimal) -> String {
        let totalCents = abs(Money.cents(amount))
        let euros = totalCents / 100
        let cents = totalCents % 100

        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.numberStyle = .spellOut

        func spell(_ value: Int) -> String {
            formatter.string(from: NSNumber(value: value)) ?? String(value)
        }

        let euroPart: String
        if euros >= 1_000_000 && euros % 1_000_000 == 0 {
            euroPart = "\(spell(euros)) d’euros"
        } else {
            euroPart = "\(spell(euros)) \(euros <= 1 ? "euro" : "euros")"
        }
        let centPart = "\(spell(cents)) \(cents == 1 ? "centime" : "centimes")"

        switch (euros, cents) {
        case (_, 0): return euroPart
        case (0, _): return centPart
        default: return "\(euroPart) et \(centPart)"
        }
    }
}

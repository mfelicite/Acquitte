import Foundation

extension Decimal {
    /// Rounded to the cent, with half a cent rounded away from zero.
    public var roundedToCents: Decimal { rounded(scale: 2, mode: .plain) }

    func rounded(scale: Int, mode: NSDecimalNumber.RoundingMode) -> Decimal {
        var source = self
        var result = Decimal()
        NSDecimalRound(&result, &source, scale, mode)
        return result
    }
}

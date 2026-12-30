import Foundation

/// `2027-01-001`: the month the rent is owed for, then a counter inside that month.
public struct DocumentNumber: Hashable, Codable, Sendable, CustomStringConvertible {
    public let period: RentPeriod
    public let sequence: Int

    init(period: RentPeriod, sequence: Int) {
        self.period = period
        self.sequence = sequence
    }

    /// The number after every one already used for `period`, across all properties.
    public static func next(for period: RentPeriod, after existing: some Sequence<DocumentNumber>) -> DocumentNumber {
        let last = existing.lazy.filter { $0.period == period }.map(\.sequence).max() ?? 0
        return DocumentNumber(period: period, sequence: last + 1)
    }

    public var description: String {
        String(format: "%04d-%02d-%03d", period.year, period.month, sequence)
    }
}

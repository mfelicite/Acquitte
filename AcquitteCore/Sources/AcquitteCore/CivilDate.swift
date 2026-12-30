import Foundation

/// A calendar day with no time and no time zone, so it never shifts when the device travels.
public struct CivilDate: Hashable, Comparable, Codable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// Returns `nil` when the day does not exist, such as 30 February.
    public init?(year: Int, month: Int, day: Int) {
        guard let period = RentPeriod(year: year, month: month),
              (1...period.numberOfDays).contains(day) else { return nil }
        self.init(period: period, day: day)
    }

    /// The day it is at `instant` in the calendar's time zone. Always Gregorian,
    /// even when the device is set to another calendar.
    public init(_ instant: Date, in calendar: Calendar) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        year = gregorian.component(.year, from: instant)
        month = gregorian.component(.month, from: instant)
        day = gregorian.component(.day, from: instant)
    }

    /// `day` must exist in `period`.
    init(period: RentPeriod, day: Int) {
        year = period.year
        month = period.month
        self.day = day
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let year = try container.decode(Int.self, forKey: .year)
        let month = try container.decode(Int.self, forKey: .month)
        let day = try container.decode(Int.self, forKey: .day)
        guard let date = CivilDate(year: year, month: month, day: day) else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: decoder.codingPath,
                debugDescription: "No such day: \(year)-\(month)-\(day)"
            ))
        }
        self = date
    }

    public static func < (lhs: CivilDate, rhs: CivilDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

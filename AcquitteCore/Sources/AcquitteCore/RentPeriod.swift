/// The month a rent is owed for.
public struct RentPeriod: Hashable, Comparable, Codable, Sendable {
    public let year: Int
    public let month: Int

    public init?(year: Int, month: Int) {
        guard (1...9999).contains(year), (1...12).contains(month) else { return nil }
        self.year = year
        self.month = month
    }

    public init(containing date: CivilDate) {
        year = date.year
        month = date.month
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let year = try container.decode(Int.self, forKey: .year)
        let month = try container.decode(Int.self, forKey: .month)
        guard let period = RentPeriod(year: year, month: month) else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: decoder.codingPath,
                debugDescription: "No such month: \(year)-\(month)"
            ))
        }
        self = period
    }

    public var numberOfDays: Int {
        switch month {
        case 2:
            let isLeap = (year.isMultiple(of: 4) && !year.isMultiple(of: 100)) || year.isMultiple(of: 400)
            return isLeap ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    public var firstDay: CivilDate { CivilDate(period: self, day: 1) }
    public var lastDay: CivilDate { CivilDate(period: self, day: numberOfDays) }

    public static func < (lhs: RentPeriod, rhs: RentPeriod) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}

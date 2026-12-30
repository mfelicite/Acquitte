import Foundation

/// Un mois civil (année et mois), sans heure ni fuseau.
public struct Period: Hashable, Comparable, Sendable, Codable {
    public let year: Int
    public let month: Int

    public init?(year: Int, month: Int) {
        guard (1...12).contains(month), (1...9999).contains(year) else { return nil }
        self.year = year
        self.month = month
    }

    /// Clé triable stockée en base : `202701` pour janvier 2027.
    public var key: Int { year * 100 + month }

    public init?(key: Int) {
        self.init(year: key / 100, month: key % 100)
    }

    /// Nombre réel de jours du mois, années bissextiles comprises (calendrier grégorien).
    public var numberOfDays: Int {
        switch month {
        case 2:
            let isLeap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
            return isLeap ? 29 : 28
        case 4, 6, 9, 11:
            return 30
        default:
            return 31
        }
    }

    public var firstDay: CivilDate { CivilDate(uncheckedYear: year, month: month, day: 1) }
    public var lastDay: CivilDate { CivilDate(uncheckedYear: year, month: month, day: numberOfDays) }

    public var next: Period {
        month == 12
            ? Period(uncheckedYear: year + 1, month: 1)
            : Period(uncheckedYear: year, month: month + 1)
    }

    public var previous: Period {
        month == 1
            ? Period(uncheckedYear: year - 1, month: 12)
            : Period(uncheckedYear: year, month: month - 1)
    }

    /// Jour d'échéance dans ce mois. Un jour 31 devient le dernier jour des mois plus courts.
    public func dueDate(dueDay: Int) -> CivilDate {
        CivilDate(uncheckedYear: year, month: month, day: min(max(dueDay, 1), numberOfDays))
    }

    public static func < (lhs: Period, rhs: Period) -> Bool { lhs.key < rhs.key }

    fileprivate init(uncheckedYear year: Int, month: Int) {
        self.year = year
        self.month = month
    }
}

/// Un jour civil (année, mois, jour). Jamais un instant : il ne glisse pas d'un jour
/// quand le fuseau horaire change.
public struct CivilDate: Hashable, Comparable, Sendable, Codable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init?(year: Int, month: Int, day: Int) {
        guard let period = Period(year: year, month: month),
              (1...period.numberOfDays).contains(day) else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// Clé triable stockée en base : `20270105` pour le 5 janvier 2027.
    public var key: Int { year * 10_000 + month * 100 + day }

    public init?(key: Int) {
        self.init(year: key / 10_000, month: (key / 100) % 100, day: key % 100)
    }

    public var period: Period { Period(uncheckedYear: year, month: month) }

    /// Le lendemain (« 1er janvier 2027 » pour le 31 décembre 2026).
    public var nextDay: CivilDate {
        day < period.numberOfDays ? CivilDate(uncheckedYear: year, month: month, day: day + 1) : period.next.firstDay
    }

    /// Ce jour décalé de `days` jours (positif ou nul), en restant sur le calendrier civil.
    public func adding(days: Int) -> CivilDate {
        var result = self
        for _ in 0..<max(days, 0) { result = result.nextDay }
        return result
    }

    /// La veille (« 31 décembre 2026 » pour le 1er janvier 2027).
    public var previousDay: CivilDate {
        day > 1 ? CivilDate(uncheckedYear: year, month: month, day: day - 1) : period.previous.lastDay
    }

    /// Le jour civil d'un instant, vu dans le fuseau du calendrier fourni.
    public init(_ instant: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        // Un calendrier grégorien renvoie toujours ces trois composantes.
        self.init(uncheckedYear: parts.year ?? 1, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    /// Le début de ce jour dans le fuseau du calendrier fourni (pour l'affichage et les rappels).
    public func startDate(in calendar: Calendar) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day))
    }

    public static func < (lhs: CivilDate, rhs: CivilDate) -> Bool { lhs.key < rhs.key }

    fileprivate init(uncheckedYear year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }
}

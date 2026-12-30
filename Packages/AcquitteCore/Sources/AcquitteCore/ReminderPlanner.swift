import Foundation

/// Le loyer d'un logement pour un mois : ce dont parle un rappel.
public struct RentKey: Hashable, Sendable {
    public let homeID: UUID
    public let period: Period

    public init(homeID: UUID, period: Period) {
        self.homeID = homeID
        self.period = period
    }

    /// Forme texte, pour les réglages et les notifications : « 8A6E…|202701 ».
    public var text: String { "\(homeID.uuidString)|\(period.key)" }

    public init?(text: String) {
        let parts = text.split(separator: "|")
        guard parts.count == 2, let homeID = UUID(uuidString: String(parts[0])),
              let period = Int(parts[1]).flatMap(Period.init(key:)) else { return nil }
        self.init(homeID: homeID, period: period)
    }
}

/// Un rappel à programmer le jour dit. L'heure est posée par l'app.
public struct Reminder: Hashable, Sendable {
    public let rent: RentKey
    public let day: CivilDate
    /// « Loyer de janvier reçu ? »
    public let title: String
    /// « Studio des Lilas, 720 € »
    public let body: String

    public init(rent: RentKey, day: CivilDate, title: String, body: String) {
        self.rent = rent
        self.day = day
        self.title = title
        self.body = body
    }
}

/// Choisit les rappels à programmer. iOS garde 64 notifications en attente au maximum :
/// on garde les plus proches, et l'app recalcule à chaque ouverture.
public enum ReminderPlanner {
    public static let systemLimit = 64
    /// « Pas encore » repousse le rappel de 3 jours.
    public static let snoozeDays = 3
    private static let monthsAhead = 12

    /// Les rappels d'aujourd'hui et à venir, du plus proche au plus lointain.
    /// Un mois payé en entier n'en a pas. Le jour du loyer ne précède jamais l'entrée du locataire.
    public static func plan(
        homes: [Home], today: CivilDate, snoozes: [RentKey: CivilDate], month: (Period, Home) -> RentMonth?
    ) -> [Reminder] {
        var reminders: [Reminder] = []
        for home in homes {
            // Le mois précédent peut porter un rappel repoussé jusque dans ce mois-ci.
            var period = today.period.previous
            for _ in 0...(monthsAhead + 1) {
                defer { period = period.next }
                guard let rent = month(period, home), !rent.settlement.isFullyPaid else { continue }
                let key = RentKey(homeID: home.id, period: period)
                let day = snoozes[key] ?? max(period.dueDate(dueDay: home.lease.terms.dueDay), rent.due.firstDay)
                guard day >= today else { continue }
                reminders.append(Reminder(rent: key, day: day, title: "Loyer \(FrenchText.ofMonth(period)) reçu ?", body: body(home, rent)))
            }
        }
        return Array(reminders.sorted { ($0.day, $0.rent.text) < ($1.day, $1.rent.text) }.prefix(systemLimit))
    }

    /// Le jour où revient un rappel repoussé par « Pas encore ».
    public static func snoozedDay(from today: CivilDate) -> CivilDate { today.adding(days: snoozeDays) }

    private static func body(_ home: Home, _ rent: RentMonth) -> String {
        let remaining = FrenchText.shortEuros(rent.settlement.remaining)
        return rent.settlement.status == .partial ? "\(home.label), reste \(remaining)" : "\(home.label), \(remaining)"
    }
}

import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// Ce que l'app demande aux notifications d'iOS. Remplacé par des réponses choisies dans les tests.
struct NotificationServices {
    enum Permission {
        case notAsked
        case allowed
        case denied
    }

    var permission: () async -> Permission
    /// Montre la demande d'iOS.
    var askPermission: () async -> Void
    /// Remplace tous les rappels en attente, et retire de l'écran ceux des loyers déjà payés.
    var replacePending: (_ reminders: [Reminder], _ isPaid: @escaping (RentKey) -> Bool) async -> Void
}

/// Les rappels du jour du loyer : le réglage, l'autorisation d'iOS et la programmation.
@Observable
final class Reminders {
    private static let enabledKey = "remindersEnabled"

    /// Le choix fait dans l'app. Les rappels n'arrivent que si iOS les autorise aussi.
    private(set) var isEnabled: Bool
    private(set) var permission = NotificationServices.Permission.notAsked

    @ObservationIgnored private let system: NotificationServices
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var updating: Task<Void, Never>?

    init(system: NotificationServices = .system, defaults: UserDefaults = .standard) {
        self.system = system
        self.defaults = defaults
        isEnabled = defaults.object(forKey: Self.enabledKey) as? Bool ?? true
    }

    /// L'interrupteur : allumé si des rappels vont vraiment arriver.
    var isOn: Bool { isEnabled && permission == .allowed }
    /// Ils sont voulus dans l'app, mais coupés dans les réglages de l'iPhone.
    var isBlocked: Bool { isEnabled && permission == .denied }

    func setEnabled(_ enabled: Bool, store: RentalStore, today: CivilDate) async {
        isEnabled = enabled
        defaults.set(enabled, forKey: Self.enabledKey)
        if enabled { await askIfNeeded() }
        await update(store: store, today: today)
    }

    /// Demande l'autorisation une seule fois, quand un premier logement rend les rappels utiles.
    func askIfNeeded() async {
        guard isEnabled, await system.permission() == .notAsked else { return }
        await system.askPermission()
    }

    /// Recalcule tous les rappels. Les passages s'enchaînent, jamais en parallèle.
    func update(store: RentalStore, today: CivilDate) async {
        let previous = updating
        let task = Task {
            await previous?.value
            permission = await system.permission()
            let reminders = isOn
                ? ReminderPlanner.plan(homes: store.homes, today: today, snoozes: ReminderSnoozes(defaults).all) { store.month($0, home: $1) }
                : []
            await system.replacePending(reminders) { rent in
                store.home(rent.homeID).flatMap { store.month(rent.period, home: $0) }?.settlement.isFullyPaid ?? true
            }
        }
        updating = task
        await task.value
    }
}

/// Les réponses « Pas encore », propres à l'appareil.
struct ReminderSnoozes {
    private static let key = "reminderSnoozes"
    private let defaults: UserDefaults

    init(_ defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var all: [RentKey: CivilDate] {
        stored.reduce(into: [:]) { result, entry in
            if let rent = RentKey(text: entry.key), let day = CivilDate(key: entry.value) { result[rent] = day }
        }
    }

    /// Repousse un rappel, et oublie les reports déjà passés.
    func snooze(_ rent: RentKey, from today: CivilDate) -> CivilDate {
        let day = ReminderPlanner.snoozedDay(from: today)
        var kept = stored.filter { $0.value >= today.key }
        kept[rent.text] = day.key
        defaults.set(kept, forKey: Self.key)
        return day
    }

    private var stored: [String: Int] { defaults.dictionary(forKey: Self.key) as? [String: Int] ?? [:] }
}

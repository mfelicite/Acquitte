#if DEBUG
import AcquitteCore
import AcquitteData
import Foundation
import UserNotifications

/// Les données fictives des captures de la fiche App Store (argument `-captures`, jamais dans l'app publiée) :
/// une année de loyers reçus, puis janvier 2027, un loyer sur deux reçu. En mémoire, à une date fixe,
/// pour que les captures soient toujours les mêmes. Voir `Design/AppStore/CAPTURES.md`.
enum StoreCaptures {
    private static let calendar = Calendar(identifier: .gregorian)

    static func makeAppModel() -> AppModel {
        let defaults = UserDefaults(suiteName: "captures") ?? .standard
        defaults.removePersistentDomain(forName: "captures")
        let arguments = ProcessInfo.processInfo.arguments
        let sendsReminder = arguments.contains("-captures-reminder")
        // L'année dépasse les documents gratuits : l'achat est fait, sauf pour montrer l'écran d'achat.
        var purchases = PurchaseServices.system
        if !arguments.contains("-captures-offer") { purchases.currentPlan = { .lifetime } }
        return AppModel(
            lock: AppLock(defaults: defaults), entitlements: Entitlements(system: purchases),
            reminders: Reminders(system: sendsReminder ? .soon : .silent, defaults: defaults),
            widget: WidgetUpdates { _ in }, now: { instant(2027, 1, 5) }, makeStore: makeStore
        )
    }

    private static func instant(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9, minute: 41)) ?? .now
    }

    private static func makeStore() throws -> RentalStore {
        let store = try DemoMode.makeStore(addedOn: instant(2026, 1, 1))
        for month in 1...12 {
            for home in store.homes { try receive(home, 2026, month, in: store) }
        }
        if let studio = store.homes.first { try receive(studio, 2027, 1, in: store) }
        return store
    }

    /// Le mois entier, reçu le 5 et envoyé par e-mail, avec un vrai PDF.
    private static func receive(_ home: Home, _ year: Int, _ month: Int, in store: RentalStore) throws {
        let moment = instant(year, month, 5)
        let day = CivilDate(moment, calendar: calendar)
        guard let landlord = store.landlord, let rent = store.month(day.period, home: home) else { return }
        let draft = try store.draft(ReceiptRequest(
            number: store.nextNumber(for: day.period), issuedOn: day, landlord: landlord.identity,
            tenantNames: home.lease.tenantNames, propertyAddress: home.address, chargesKind: home.lease.terms.chargesKind,
            due: rent.due, payments: [PaymentEntry(amount: rent.due.total, receivedOn: day, source: .tenant)]
        )).get()
        try store.issue(
            homeID: home.id, request: draft.request, content: draft.content, pdf: draft.pdf,
            delivery: DocumentDelivery(method: .emailed, on: day), now: moment
        )
    }
}

extension NotificationServices {
    /// Aucun rappel.
    static let silent = NotificationServices(permission: { .allowed }, askPermission: {}, replacePending: { _, _ in })

    /// Le prochain rappel, avec son vrai texte et ses vraies réponses, dans quelques secondes au lieu de 18 h.
    fileprivate static let soon = NotificationServices(
        permission: {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            return .allowed
        },
        askPermission: {},
        replacePending: { reminders, _ in
            guard let reminder = reminders.first else { return }
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.categoryIdentifier = RentNotification.category
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 12, repeats: false)
            try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: reminder.rent.text, content: content, trigger: trigger))
        }
    )
}
#endif

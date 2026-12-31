import AcquitteCore
import Foundation
import Observation
import UIKit
import UserNotifications

/// La réponse à un rappel qui ouvre l'app.
struct ReminderAnswer: Equatable {
    enum Choice: Equatable {
        /// « Oui, en entier », ou le rappel touché.
        case all
        /// « Une partie ».
        case part
    }

    let rent: RentKey
    let choice: Choice
}

/// Transmet les réponses aux rappels à l'écran principal, même si l'app vient d'être lancée.
@Observable
final class ReminderInbox {
    static let shared = ReminderInbox()
    var answer: ReminderAnswer?
}

extension NotificationServices {
    static let system = NotificationServices(
        permission: {
            switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
            case .notDetermined: .notAsked
            case .authorized, .provisional, .ephemeral: .allowed
            case .denied: .denied
            @unknown default: .denied
            }
        },
        askPermission: { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) },
        replacePending: { reminders, isPaid in
            let center = UNUserNotificationCenter.current()
            center.removeAllPendingNotificationRequests()
            let delivered = await center.deliveredNotifications().map(\.request.identifier)
            center.removeDeliveredNotifications(withIdentifiers: delivered.filter { RentKey(text: $0).map(isPaid) ?? false })
            for reminder in reminders {
                await RentNotification.schedule(reminder)
            }
        }
    )
}

/// Un rappel tel qu'iOS le montre : le jour dit à 18 h, avec trois réponses.
enum RentNotification {
    nonisolated static let category = "rent"
    static let all = "all"
    static let part = "part"
    static let notYet = "notYet"
    private static let hour = 18

    static func schedule(_ reminder: Reminder) async {
        let calendar = Calendar(identifier: .gregorian)
        let moment = DateComponents(
            calendar: calendar, year: reminder.day.year, month: reminder.day.month, day: reminder.day.day, hour: hour
        )
        guard let date = calendar.date(from: moment), date > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default
        content.categoryIdentifier = category
        // L'identifiant est le loyer : le reprogrammer remplace le précédent.
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: reminder.rent.text, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: moment, repeats: false)
        ))
    }

    /// « Oui, en entier » et « Une partie » ouvrent l'app. « Pas encore » se règle sans elle.
    static func registerActions() {
        let actions = [
            UNNotificationAction(identifier: all, title: String(localized: "Oui, en entier"), options: .foreground),
            UNNotificationAction(identifier: part, title: String(localized: "Une partie"), options: .foreground),
            UNNotificationAction(identifier: notYet, title: String(localized: "Pas encore"))
        ]
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: category, actions: actions, intentIdentifiers: [])
        ])
    }
}

/// Reçoit les réponses aux rappels, y compris quand elles lancent l'app.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        RentNotification.registerActions()
        return true
    }

    // Les formes à bloc de fin, et non `async` : UIKit exige que la fin soit annoncée sur le fil principal.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let request = response.notification.request
        guard let rent = RentKey(text: request.identifier) else { return completionHandler() }
        let action = response.actionIdentifier
        Task {
            await respond(action, rent: rent, title: request.content.title, body: request.content.body)
            completionHandler()
        }
    }

    private func respond(_ action: String, rent: RentKey, title: String, body: String) async {
        switch action {
        case RentNotification.notYet:
            let day = ReminderSnoozes().snooze(rent, from: CivilDate(.now, calendar: Calendar(identifier: .gregorian)))
            await RentNotification.schedule(Reminder(rent: rent, day: day, title: title, body: body))
        case RentNotification.part:
            ReminderInbox.shared.answer = ReminderAnswer(rent: rent, choice: .part)
        case RentNotification.all, UNNotificationDefaultActionIdentifier:
            ReminderInbox.shared.answer = ReminderAnswer(rent: rent, choice: .all)
        default:
            break
        }
    }
}

#if DEBUG
import CoreData

/// Écrit chaque envoi et chaque réception iCloud dans la console de Xcode, pour savoir
/// quand tout est parti avant de supprimer l'app. Jamais dans l'app publiée.
public enum SyncLog {
    public static func start() {
        NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification, object: nil, queue: nil
        ) { notification in
            let key = NSPersistentCloudKitContainer.eventNotificationUserInfoKey
            guard let event = notification.userInfo?[key] as? NSPersistentCloudKitContainer.Event, event.endDate != nil else { return }
            let step = switch event.type {
            case .setup: "préparation"
            case .import: "réception"
            case .export: "envoi"
            @unknown default: "étape inconnue"
            }
            let store = event.storeIdentifier.prefix(4)
            if event.succeeded {
                print("ACQUITTE iCloud [\(store)] \(step) : OK")
            } else {
                print("ACQUITTE iCloud [\(store)] \(step) : ÉCHEC, \(event.error.map { "\($0)" } ?? "sans détail")")
            }
        }
    }
}
#endif

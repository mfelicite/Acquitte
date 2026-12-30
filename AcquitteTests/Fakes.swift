import AcquitteCore
import Foundation
@testable import Acquitte

/// iOS tel que le test le décide : aucune vraie notification, aucun Face ID, aucun achat.
@MainActor
final class FakeSystem {
    // Remise
    var canSendMail = true
    var printSucceeds = true

    // Notifications
    var permission = NotificationServices.Permission.notAsked
    var answersYes = true
    private(set) var pending: [Reminder] = []
    private(set) var isPaid: (RentKey) -> Bool = { _ in false }

    // Widget
    private(set) var roundups: SharedRoundups?

    // Face ID
    var authentication = AuthenticationServices.Outcome.success
    private(set) var authenticationCount = 0

    // Achats
    var owned: Plan?
    var purchase = PurchaseServices.Outcome.bought
    var isOnline = true

    let defaults: UserDefaults

    init() {
        let suite = "tests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
    }

    var services: DeliveryServices {
        DeliveryServices(canSendMail: { self.canSendMail }, print: { _, _ in self.printSucceeds })
    }

    var reminders: Reminders {
        Reminders(system: NotificationServices(
            permission: { self.permission },
            askPermission: { self.permission = self.answersYes ? .allowed : .denied },
            replacePending: { self.pending = $0; self.isPaid = $1 }
        ), defaults: defaults)
    }

    var widget: WidgetUpdates { WidgetUpdates { self.roundups = $0 } }

    var lock: AppLock {
        AppLock(system: AuthenticationServices(method: { .faceID }, authenticate: { _ in
            self.authenticationCount += 1
            return self.authentication
        }), defaults: defaults)
    }

    var entitlements: Entitlements {
        struct Offline: Error {}
        return Entitlements(system: PurchaseServices(
            offers: {
                guard self.isOnline else { throw Offline() }
                return [Offer(plan: .yearly, price: "9,99 €"), Offer(plan: .lifetime, price: "24,99 €")]
            },
            buy: { plan in
                if self.purchase == .bought { self.owned = plan }
                return self.purchase
            },
            sync: { if !self.isOnline { throw Offline() } },
            currentPlan: { self.owned },
            updates: { AsyncStream { $0.finish() } }
        ))
    }
}

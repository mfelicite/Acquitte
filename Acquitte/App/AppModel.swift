import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// Ouvre les données au lancement. L'ouverture peut échouer, par exemple si l'iPhone est encore
/// verrouillé : l'app le dit et permet de réessayer.
@Observable
final class AppModel {
    enum State {
        case opening
        /// Tant que le bailleur n'est pas enregistré.
        case welcoming(OnboardingModel)
        case ready(MainModel)
        case failed
    }

    private(set) var state = State.opening
    private let lock: AppLock
    let curtain: LockCurtain
    let entitlements: Entitlements
    private let reminders: Reminders
    private let widget: WidgetUpdates

    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let makeStore: () throws -> RentalStore

    init(
        lock: AppLock = AppLock(), entitlements: Entitlements = Entitlements(), reminders: Reminders = Reminders(),
        widget: WidgetUpdates = .system, now: @escaping () -> Date = { .now },
        makeStore: @escaping () throws -> RentalStore = { try RentalStore(.device) }
    ) {
        self.lock = lock
        curtain = LockCurtain(lock: lock)
        self.entitlements = entitlements
        self.reminders = reminders
        self.widget = widget
        self.now = now
        self.makeStore = makeStore
    }

    func open() {
        switch state {
        case .ready, .welcoming: return
        case .opening, .failed: break
        }
        do {
            let store = try makeStore()
            if store.landlord == nil {
                let today = CivilDate(now(), calendar: Calendar(identifier: .gregorian))
                state = .welcoming(OnboardingModel(store: store, today: today) { [weak self] in
                    guard let self, isWelcoming else { return }
                    start(store)
                })
            } else {
                start(store)
            }
        } catch {
            state = .failed
        }
    }

    private func start(_ store: RentalStore) {
        state = .ready(MainModel(store: store, reminders: reminders, lock: lock, entitlements: entitlements, widget: widget, now: now))
    }

    var isWelcoming: Bool { if case .welcoming = state { true } else { false } }
}

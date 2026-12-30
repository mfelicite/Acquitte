import AcquitteData
import Observation

/// Ouvre les données au lancement. L'ouverture peut échouer, par exemple si l'iPhone est encore
/// verrouillé : l'app le dit et permet de réessayer.
@Observable
final class AppModel {
    enum State {
        case opening
        case ready(MainModel)
        case failed
    }

    private(set) var state = State.opening
    private let lock: AppLock
    let curtain: LockCurtain
    let entitlements: Entitlements
    private let reminders: Reminders

    @ObservationIgnored private let makeStore: () throws -> RentalStore

    init(
        lock: AppLock = AppLock(), entitlements: Entitlements = Entitlements(), reminders: Reminders = Reminders(),
        makeStore: @escaping () throws -> RentalStore = { try RentalStore(.device) }
    ) {
        self.lock = lock
        curtain = LockCurtain(lock: lock)
        self.entitlements = entitlements
        self.reminders = reminders
        self.makeStore = makeStore
    }

    func open() {
        if case .ready = state { return }
        do {
            state = .ready(MainModel(store: try makeStore(), reminders: reminders, lock: lock, entitlements: entitlements))
        } catch {
            state = .failed
        }
    }
}

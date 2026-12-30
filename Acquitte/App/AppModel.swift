import AcquitteData
import Observation

/// Ouvre les données au lancement. L'ouverture peut échouer, par exemple si l'iPhone est encore
/// verrouillé : l'app le dit et permet de réessayer.
@Observable
final class AppModel {
    enum State {
        case opening
        case ready(ThisMonthViewModel)
        case failed
    }

    private(set) var state = State.opening

    @ObservationIgnored private let makeStore: () throws -> RentalStore

    init(makeStore: @escaping () throws -> RentalStore = { try RentalStore(.device) }) {
        self.makeStore = makeStore
    }

    func open() {
        if case .ready = state { return }
        do {
            state = .ready(ThisMonthViewModel(store: try makeStore()))
        } catch {
            state = .failed
        }
    }
}

import AcquitteCore
import AcquitteData
import Foundation
import WidgetKit

/// Donne au widget le point du mois en cours et des suivants.
struct WidgetUpdates {
    var publish: (SharedRoundups) -> Void

    func update(store: RentalStore, today: CivilDate) {
        let months = sequence(first: today.period, next: \.next).prefix(12)
        publish(SharedRoundups(months: months.map(store.roundup)))
    }

    static let system = WidgetUpdates { roundups in
        // Un échec laisse le widget sur son dernier point ; le prochain enregistrement réessaie.
        guard let file = SharedRoundups.sharedFile, (try? roundups.write(to: file)) == true else { return }
        WidgetCenter.shared.reloadAllTimelines()
    }
}

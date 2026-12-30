import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// Les deux onglets de l'app, et ce qui se partage entre eux.
@Observable
final class MainModel {
    enum Tab: Hashable {
        case thisMonth
        case history
    }

    var tab = Tab.thisMonth
    var settings: SettingsViewModel?
    let thisMonth: ThisMonthViewModel
    let history: HistoryViewModel

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let reminders: Reminders
    @ObservationIgnored private let lock: AppLock
    @ObservationIgnored private let entitlements: Entitlements
    @ObservationIgnored private let widget: WidgetUpdates
    @ObservationIgnored private let inbox: ReminderInbox
    @ObservationIgnored private let today: () -> CivilDate

    init(
        store: RentalStore, reminders: Reminders, lock: AppLock, entitlements: Entitlements, widget: WidgetUpdates,
        inbox: ReminderInbox = .shared, services: DeliveryServices = .system,
        calendar: Calendar = Calendar(identifier: .gregorian), now: @escaping () -> Date = { .now }
    ) {
        let today = { CivilDate(now(), calendar: calendar) }
        self.store = store
        self.reminders = reminders
        self.lock = lock
        self.entitlements = entitlements
        self.widget = widget
        self.inbox = inbox
        self.today = today
        thisMonth = ThisMonthViewModel(store: store, entitlements: entitlements, services: services, calendar: calendar, now: now)
        history = HistoryViewModel(store: store, entitlements: entitlements, services: services, today: today)
    }

    /// Sans logement, l'écran vide a déjà son bouton.
    var showsAdd: Bool { tab == .thisMonth && !store.homes.isEmpty }

    func openSettings() {
        settings = SettingsViewModel(store: store, reminders: reminders, lock: lock, entitlements: entitlements, today: today())
    }

    // MARK: Rappels

    /// Change à chaque enregistrement.
    var revision: Int { store.revision }

    /// À l'ouverture, au retour dans l'app et après chaque enregistrement.
    func refresh() async {
        store.refresh()
        thisMonth.refresh()
        widget.update(store: store, today: today())
        await reminders.update(store: store, today: today())
    }

    /// Le premier logement est enregistré : les rappels deviennent utiles.
    func homeFormClosed() async {
        guard !store.homes.isEmpty else { return }
        await reminders.askIfNeeded()
        await reminders.update(store: store, today: today())
    }

    /// La réponse à un rappel, dès que rien d'autre n'est en cours.
    var readyAnswer: ReminderAnswer? {
        thisMonth.isBusy || history.isBusy || settings?.isBusy == true ? nil : inbox.answer
    }

    /// Referme ce qui est ouvert, puis montre le loyer du rappel. `closing` laisse aux feuilles le temps de descendre.
    func handle(_ answer: ReminderAnswer, closing: Duration = .milliseconds(700)) async {
        inbox.answer = nil
        let closed = [thisMonth.closeSheets(), history.closeSheets(), settings != nil].contains(true)
        settings = nil
        tab = .thisMonth
        if closed { try? await Task.sleep(for: closing) }
        thisMonth.answer(answer)
    }
}

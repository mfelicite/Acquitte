import Foundation
import Testing
@testable import AcquitteCore

@Suite("Rappels")
struct ReminderTests {
    private let id = UUID()

    private func home(_ id: UUID? = nil, start: CivilDate = day(2026, 1, 1), end: CivilDate? = nil, dueDay: Int = 5) -> Home {
        var terms = standardTerms(start: start, end: end)
        terms.dueDay = dueDay
        return Home(
            id: id ?? self.id, label: "Studio des Lilas", address: PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon"),
            lease: LeaseDetails(tenantNames: ["Hugo Lemaire"], email: nil, emailConsentOn: nil, terms: terms)
        )
    }

    private func plan(
        _ homes: [Home], on today: CivilDate = day(2027, 1, 3), paid: [Period: Int] = [:], snoozes: [RentKey: CivilDate] = [:]
    ) -> [Reminder] {
        ReminderPlanner.plan(homes: homes, today: today, snoozes: snoozes) { period, home in
            RentMonth(
                period: period, terms: home.lease.terms,
                payments: paid[period].map { [PaymentEntry(amount: euros($0), receivedOn: period.firstDay, source: .tenant)] } ?? [], document: nil
            )
        }
    }

    @Test("Le jour du loyer, avec le mois, le logement et le montant")
    func text() {
        let first = plan([home()])[0]
        #expect(first.day == day(2027, 1, 5))
        #expect(first.title == "Loyer de janvier reçu ?")
        #expect(first.body == "Studio des Lilas, \(FrenchText.shortEuros(720))")
    }

    @Test("Un mois payé n'a pas de rappel ; un mois payé en partie rappelle le reste")
    func payments() {
        let reminders = plan([home()], paid: [period(2027, 1): 72_000, period(2027, 2): 40_000])
        #expect(reminders[0].rent.period == period(2027, 2))
        #expect(reminders[0].body == "Studio des Lilas, reste \(FrenchText.shortEuros(320))")
    }

    @Test("Un jour passé ne se rappelle plus, sauf s'il a été repoussé, même au mois suivant")
    func snoozed() {
        #expect(plan([home()], on: day(2027, 1, 6))[0].rent.period == period(2027, 2))
        let january = RentKey(homeID: id, period: period(2027, 1))
        #expect(ReminderPlanner.snoozedDay(from: day(2027, 1, 30)) == day(2027, 2, 2))
        let reminders = plan([home()], on: day(2027, 2, 1), snoozes: [january: day(2027, 2, 2)])
        #expect(reminders.prefix(2).map(\.rent.period) == [period(2027, 1), period(2027, 2)])
        #expect(reminders[0].day == day(2027, 2, 2))
    }

    @Test("Jamais avant l'entrée ni après la sortie ; le 31 devient le dernier jour du mois")
    func leaseLimits() {
        let reminders = plan([home(start: day(2027, 1, 17), end: day(2027, 2, 15), dueDay: 31)])
        #expect(reminders.map(\.day) == [day(2027, 1, 31), day(2027, 2, 28)])
        #expect(plan([home(start: day(2027, 1, 17))])[0].day == day(2027, 1, 17))
    }

    @Test("Au plus 64 rappels, les plus proches")
    func limit() {
        let reminders = plan((0..<10).map { _ in home(UUID()) })
        #expect(reminders.count == 64)
        #expect(reminders == reminders.sorted { $0.day < $1.day })
    }

    @Test("La clé d'un loyer se relit")
    func key() {
        let key = RentKey(homeID: id, period: period(2027, 1))
        #expect(RentKey(text: key.text) == key)
        #expect(RentKey(text: "abc|202701") == nil)
        #expect(RentKey(text: "\(id.uuidString)|202713") == nil)
    }
}

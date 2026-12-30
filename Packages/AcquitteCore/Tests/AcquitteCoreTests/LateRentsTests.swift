import Foundation
import Testing
@testable import AcquitteCore

@Suite("Loyers en retard")
struct LateRentsTests {
    private func home(since: Period?, start: CivilDate = day(2026, 1, 1), end: CivilDate? = nil) -> Home {
        Home(
            id: UUID(), label: "Studio", address: PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon"),
            lease: LeaseDetails(tenantNames: ["Hugo Lemaire"], email: nil, emailConsentOn: nil, terms: standardTerms(start: start, end: end)),
            trackedSince: since
        )
    }

    private func late(_ home: Home, paid: [Period: Int] = [:], current: Period = period(2027, 2)) -> [RentMonth] {
        home.lateRents(before: current) { month in
            RentMonth(
                period: month, terms: home.lease.terms,
                payments: paid[month].map { [PaymentEntry(amount: euros($0), receivedOn: month.firstDay, source: .tenant)] } ?? [], document: nil
            )
        }
    }

    @Test("Un mois passé non payé reste dû, du plus ancien au plus récent ; le mois en cours n'est pas en retard")
    func unpaidMonths() {
        #expect(late(home(since: period(2026, 11))).map(\.due.period) == [period(2026, 11), period(2026, 12), period(2027, 1)])
        #expect(late(home(since: period(2027, 2))).isEmpty)
        #expect(late(home(since: nil)).isEmpty)
    }

    @Test("Un mois payé n'y est plus, un mois payé en partie y reste avec son reste dû")
    func paidAndPartial() {
        let rents = late(home(since: period(2026, 12)), paid: [period(2026, 12): 72_000, period(2027, 1): 40_000])
        #expect(rents.map(\.due.period) == [period(2027, 1)])
        #expect(rents.map(\.settlement.remaining) == [320])
    }

    @Test("Rien n'est dû hors du bail")
    func outsideLease() {
        let home = home(since: period(2026, 11), start: day(2026, 12, 12), end: day(2026, 12, 31))
        #expect(late(home).map(\.due.period) == [period(2026, 12)])
    }
}

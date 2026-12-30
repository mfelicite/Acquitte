import Foundation
import Testing
@testable import AcquitteCore

/// The table in section 10 of the specification.
struct SpecificationTests {
    @Test func fullMonth() throws {
        let due = try #require(try lease().amountDue(for: period(2027, 1)))
        #expect(due.total == 720)
        #expect(AmountInWords.french(due.total) == "sept cent vingt euros")
    }

    @Test func moveInOnThe12thOfJanuary() throws {
        let due = try #require(try lease(start: date(2027, 1, 12)).amountDue(for: period(2027, 1)))
        #expect(due.rent == decimal("419.35"))
        #expect(due.charges == decimal("45.16"))
        #expect(due.total == decimal("464.51"))
    }

    @Test func moveOutOnThe15thOfJune() throws {
        let due = try #require(try lease(end: date(2027, 6, 15)).amountDue(for: period(2027, 6)))
        #expect(due.rent == 325)
        #expect(due.charges == 35)
        #expect(due.total == 360)
    }

    @Test func partialPaymentGivesAPartialReceipt() throws {
        let document = try issue([paid("400")], lease: lease())
        #expect(document.kind == .partialReceipt)
        #expect(document.title == "Reçu de paiement partiel")
        #expect(document.amountPaid == 400)
        #expect(document.remaining == 320)
        #expect(document.cancelsPartialReceiptsText == nil)
    }

    @Test func secondPaymentCompletesTheMonth() throws {
        let receipt = try issue([paid("400")], lease: lease())
        let quittance = try issue(
            [paid("400"), paid("320", on: date(2027, 1, 20))],
            lease: lease(), existing: [receipt.number], today: date(2027, 1, 20)
        )
        #expect(quittance.kind == .rentReceipt)
        #expect(quittance.amountPaid == 720)
        #expect(quittance.remaining == 0)
        #expect(quittance.paidOn == date(2027, 1, 20))
        #expect(quittance.number.description == "2027-01-002")
        #expect(quittance.cancelsPartialReceiptsText
            == "Cette quittance annule les reçus partiels remis pour la même période.")
    }

    @Test func housingAidIsShownApart() throws {
        let document = try issue([paid("500"), paid("220", from: .housingAid)], lease: lease())
        #expect(document.kind == .rentReceipt)
        #expect(document.amountPaid == 720)
        #expect(document.tenantPart == 500)
        #expect(document.housingAidPart == 220)
    }

    @Test func emailNeedsTheTenantsConsent() {
        let today = date(2027, 1, 5)
        #expect(EmailPermission(address: "a@example.com", consentOn: nil, today: today) == .missingConsent)
        #expect(EmailPermission(address: "a@example.com", consentOn: date(2027, 1, 6), today: today) == .missingConsent)
        #expect(EmailPermission(address: " ", consentOn: today, today: today) == .missingAddress)
        #expect(EmailPermission(address: "a@example.com", consentOn: today, today: today)
            == .allowed(address: "a@example.com"))
    }

    @Test(arguments: [
        ("0", "zéro euro"), ("0.01", "un centime"), ("0.5", "cinquante centimes"),
        ("1", "un euro"), ("1.01", "un euro et un centime"), ("2", "deux euros"),
        ("80", "quatre-vingts euros"), ("81", "quatre-vingt-un euros"),
        ("200", "deux cents euros"), ("201", "deux cent un euros"),
        ("464.52", "quatre cent soixante-quatre euros et cinquante-deux centimes"),
        ("1000", "mille euros"), ("80000", "quatre-vingt mille euros"),
        ("1000000", "un million d’euros"),
    ])
    func amountInWords(amount: String, words: String) {
        #expect(AmountInWords.french(decimal(amount)) == words)
    }

    @Test func changingTheRentLeavesIssuedDocumentsAlone() throws {
        let issued = try issue([paid("720")], lease: lease())
        let stored = try JSONEncoder().encode(issued)
        let later = try issue([paid("750")], lease: lease(rent: "680"), existing: [issued.number])
        #expect(later.totalDue == 750)
        #expect(issued.totalDue == 720)
        #expect(try JSONDecoder().decode(RentDocument.self, from: stored) == issued)
    }

    @Test func endedLeaseAsksForNothing() throws {
        let ended = try lease(end: date(2027, 6, 15))
        #expect(ended.amountDue(for: period(2027, 7)) == nil)
        #expect(ended.dueDate(for: period(2027, 7)) == nil)
    }
}

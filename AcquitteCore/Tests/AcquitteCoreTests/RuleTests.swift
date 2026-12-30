import Foundation
import Testing
@testable import AcquitteCore

struct RuleTests {
    @Test func oneCentShortIsNotAQuittance() throws {
        #expect(try issue([paid("719.99")], lease: lease()).kind == .partialReceipt)
    }

    @Test func overpaymentStaysAnAdvance() throws {
        let due = try #require(try lease().amountDue(for: period(2027, 1)))
        let settlement = Settlement(due: due, payments: [paid("530"), paid("220", from: .housingAid)])
        #expect(settlement.advance == 30)
        #expect(settlement.remaining == 0)
        let document = try issue([paid("530"), paid("220", from: .housingAid)], lease: lease())
        #expect(document.amountPaid == 720)
        #expect(document.tenantPart == 500)
    }

    @Test func issuingIsRefusedWithoutAPaymentReceived() throws {
        #expect(throws: RentDocument.IssueError.nothingReceived) { try issue([], lease: lease()) }
        #expect(throws: RentDocument.IssueError.paymentInTheFuture) {
            try issue([paid("720", on: date(2027, 1, 6))], lease: lease())
        }
        #expect(PaymentEntry(amount: 0, receivedOn: date(2027, 1, 5)) == nil)
        #expect(PaymentEntry(amount: -5, receivedOn: date(2027, 1, 5)) == nil)
    }

    @Test func issuingIsRefusedWithMissingDetails() throws {
        let due = try #require(try lease().amountDue(for: period(2027, 1)))
        let settlement = Settlement(due: due, payments: [paid("720")])
        #expect(throws: RentDocument.IssueError.missingLandlordDetails) {
            try RentDocument.issue(
                for: settlement, landlord: LandlordDetails(name: " ", address: "x", city: "Lyon"),
                tenancy: tenancy, existingNumbers: [], today: date(2027, 1, 5)
            )
        }
        #expect(throws: RentDocument.IssueError.missingTenancyDetails) {
            try RentDocument.issue(
                for: settlement, landlord: landlord,
                tenancy: TenancyDetails(tenantNames: [""], propertyAddress: "x"),
                existingNumbers: [], today: date(2027, 1, 5)
            )
        }
    }

    @Test func correctionIsANewDocument() throws {
        let wrong = try issue([paid("720")], lease: lease())
        let corrected = try issue([paid("720")], lease: lease(), existing: [wrong.number], replacing: wrong.reference)
        #expect(corrected.number.description == "2027-01-002")
        #expect(corrected.replacesText == "Annule et remplace la quittance 2027-01-001")
        let receipt = try issue([paid("400")], lease: lease())
        #expect(try issue([paid("300")], lease: lease(), replacing: receipt.reference).replacesText
            == "Annule et remplace le reçu 2027-01-001")
    }

    @Test func numbersRestartEachMonth() {
        let january = DocumentNumber(period: period(2027, 1), sequence: 7)
        #expect(DocumentNumber.next(for: period(2027, 1), after: [january]).description == "2027-01-008")
        #expect(DocumentNumber.next(for: period(2027, 2), after: [january]).description == "2027-02-001")
    }

    @Test func documentSentences() throws {
        let document = try issue([paid("720")], lease: lease())
        #expect(document.title == "Quittance de loyer")
        #expect(document.periodText == "du 1er au 31 janvier 2027")
        #expect(document.signatureLine == "Fait à Lyon, le 5 janvier 2027")
        let entry = try issue([paid("720")], lease: lease(start: date(2027, 1, 12)))
        #expect(entry.periodText == "du 12 au 31 janvier 2027")
        let oneDay = try issue([paid("720")], lease: lease(start: date(2027, 1, 31)), today: date(2027, 1, 31))
        #expect(oneDay.periodText == "le 31 janvier 2027")
    }

    @Test func dueDateStaysInsideTheTenancy() throws {
        #expect(try lease(dueDay: 31).dueDate(for: period(2027, 2)) == date(2027, 2, 28))
        #expect(try lease(start: date(2027, 1, 12)).dueDate(for: period(2027, 1)) == date(2027, 1, 12))
        #expect(try lease(end: date(2027, 6, 3)).dueDate(for: period(2027, 6)) == date(2027, 6, 3))
    }

    @Test func prorataInsideASingleMonth() throws {
        let short = try lease(start: date(2027, 1, 10), end: date(2027, 1, 19))
        #expect(short.amountDue(for: period(2027, 1))?.rent == decimal("209.68"))
        #expect(short.amountDue(for: period(2026, 12)) == nil)
    }

    @Test func invalidLeasesAreRefused() {
        #expect(throws: LeaseTerms.ValidationError.rentNotPositive) { try lease(rent: "0") }
        #expect(throws: LeaseTerms.ValidationError.dueDayOutOfRange) { try lease(dueDay: 32) }
        #expect(throws: LeaseTerms.ValidationError.endBeforeStart) { try lease(end: date(2025, 8, 31)) }
    }

    @Test func leapYearsAndImpossibleDays() {
        #expect(period(2028, 2).numberOfDays == 29)
        #expect(period(2100, 2).numberOfDays == 28)
        #expect(CivilDate(year: 2027, month: 2, day: 29) == nil)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(CivilDate.self, from: Data(#"{"year":2027,"month":2,"day":30}"#.utf8))
        }
    }

    @Test func todayFollowsTheTimeZoneAndStaysGregorian() throws {
        // 31 December 2026, 23:30 UTC, already 1 January in Paris.
        let instant = Date(timeIntervalSince1970: 1_798_759_800)
        var paris = Calendar(identifier: .buddhist)
        paris.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        var newYork = Calendar(identifier: .gregorian)
        newYork.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        #expect(CivilDate(instant, in: paris) == date(2027, 1, 1))
        #expect(CivilDate(instant, in: newYork) == date(2026, 12, 31))
    }
}

import Foundation
import Testing
@testable import AcquitteCore

@Suite("Versements et documents")
struct PaymentLedgerTests {
    private func januaryDue() throws -> AmountDue {
        try #require(RentCalculator.amountDue(for: period(2027, 1), terms: standardTerms()))
    }

    @Test("Aucun versement : rien à émettre")
    func nothingReceived() throws {
        let settlement = PaymentLedger.settle(due: try januaryDue(), payments: [])
        #expect(settlement.status == .pending)
        #expect(DocumentRules.kindToIssue(for: settlement) == nil)
    }

    @Test("400 € reçus sur 720 € → reçu partiel, reste dû 320 €")
    func partialPayment() throws {
        let payments = [PaymentEntry(amount: euros(40_000), receivedOn: day(2027, 1, 5), source: .tenant)]
        let settlement = PaymentLedger.settle(due: try januaryDue(), payments: payments)
        #expect(settlement.received == euros(40_000))
        #expect(settlement.remaining == euros(32_000))
        #expect(!settlement.isFullyPaid)
        #expect(DocumentRules.kindToIssue(for: settlement) == .partialPaymentReceipt)
    }

    @Test("400 €, puis 320 € sur la même période → quittance de 720 €")
    func twoPaymentsComplete() throws {
        let payments = [
            PaymentEntry(amount: euros(40_000), receivedOn: day(2027, 1, 5), source: .tenant),
            PaymentEntry(amount: euros(32_000), receivedOn: day(2027, 1, 18), source: .tenant)
        ]
        let settlement = PaymentLedger.settle(due: try januaryDue(), payments: payments)
        #expect(settlement.received == euros(72_000))
        #expect(settlement.remaining == 0)
        #expect(settlement.lastPaymentDate == day(2027, 1, 18))
        #expect(DocumentRules.kindToIssue(for: settlement) == .rentReceipt)
    }

    @Test("500 € du locataire et 220 € d'aide au logement → quittance, deux parts")
    func housingAid() throws {
        let payments = [
            PaymentEntry(amount: euros(50_000), receivedOn: day(2027, 1, 5), source: .tenant),
            PaymentEntry(amount: euros(22_000), receivedOn: day(2027, 1, 6), source: .housingAid)
        ]
        let settlement = PaymentLedger.settle(due: try januaryDue(), payments: payments)
        #expect(settlement.fromTenant == euros(50_000))
        #expect(settlement.fromHousingAid == euros(22_000))
        #expect(DocumentRules.kindToIssue(for: settlement) == .rentReceipt)
    }

    @Test("Trop-perçu : affiché comme avance, la quittance reste de 720 €")
    func overpayment() throws {
        let payments = [PaymentEntry(amount: euros(75_000), receivedOn: day(2027, 1, 5), source: .tenant)]
        let settlement = PaymentLedger.settle(due: try januaryDue(), payments: payments)
        #expect(settlement.advance == euros(3_000))
        #expect(settlement.remaining == 0)
        #expect(settlement.due.total == euros(72_000))
        #expect(DocumentRules.kindToIssue(for: settlement) == .rentReceipt)
    }

    @Test("Un centime manquant interdit la quittance")
    func oneCentShort() throws {
        let payments = [PaymentEntry(amount: euros(71_999), receivedOn: day(2027, 1, 5), source: .tenant)]
        let settlement = PaymentLedger.settle(due: try januaryDue(), payments: payments)
        #expect(DocumentRules.kindToIssue(for: settlement) == .partialPaymentReceipt)
        #expect(settlement.remaining == euros(1))
    }
}

@Suite("Numérotation et envoi")
struct DocumentRulesTests {
    @Test("Premier numéro de la période")
    func firstNumber() {
        #expect(DocumentRules.nextNumber(for: period(2027, 1), existingNumbers: []) == "2027-01-001")
    }

    @Test("Le compteur suit le plus grand numéro de la période, suffixes compris")
    func nextNumber() {
        let existing = ["2027-01-001", "2027-01-003-b", "2026-12-007", "2027-02-009"]
        #expect(DocumentRules.nextNumber(for: period(2027, 1), existingNumbers: existing) == "2027-01-004")
    }

    @Test("Pas d'accord du locataire : e-mail bloqué, impression possible")
    func noConsent() {
        let options = DeliveryOptions(tenantEmail: "locataire@example.com", emailConsentOn: nil)
        #expect(!options.canEmail)
        #expect(options.canPrint)
        #expect(options.canShare)
    }

    @Test("Accord daté et adresse : e-mail possible")
    func consentGiven() {
        let options = DeliveryOptions(tenantEmail: "locataire@example.com", emailConsentOn: day(2026, 12, 1))
        #expect(options.canEmail)
    }

    @Test("Accord sans adresse : e-mail impossible")
    func consentWithoutAddress() {
        let options = DeliveryOptions(tenantEmail: "  ", emailConsentOn: day(2026, 12, 1))
        #expect(!options.canEmail)
    }
}

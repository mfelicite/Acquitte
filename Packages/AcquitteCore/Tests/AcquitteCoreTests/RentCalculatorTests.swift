import Foundation
import Testing
@testable import AcquitteCore

@Suite("Montant dû")
struct RentCalculatorTests {
    @Test("Loyer 650 €, charges 70 €, mois complet → 720,00 €")
    func fullMonth() throws {
        let due = try #require(RentCalculator.amountDue(for: period(2027, 1), terms: standardTerms()))
        #expect(due.rent == euros(65_000))
        #expect(due.charges == euros(7_000))
        #expect(due.total == euros(72_000))
        #expect(!due.isProrated)
        #expect(AmountInWords.french(due.total) == "sept cent vingt euros")
    }

    @Test("Entrée le 12 janvier : 20 jours sur 31")
    func moveInProrata() throws {
        let terms = standardTerms(start: day(2027, 1, 12))
        let due = try #require(RentCalculator.amountDue(for: period(2027, 1), terms: terms))
        #expect(due.occupiedDays == 20)
        #expect(due.rent == euros(41_935))
        #expect(due.charges == euros(4_516))
        #expect(due.total == euros(46_451))
        #expect(due.isProrated)
    }

    @Test("Sortie le 15 juin : 15 jours sur 30")
    func moveOutProrata() throws {
        let terms = standardTerms(end: day(2027, 6, 15))
        let due = try #require(RentCalculator.amountDue(for: period(2027, 6), terms: terms))
        #expect(due.occupiedDays == 15)
        #expect(due.rent == euros(32_500))
        #expect(due.charges == euros(3_500))
        #expect(due.total == euros(36_000))
    }

    @Test("Un bail qui finit le 15 juin ne demande rien en juillet")
    func nothingAfterEnd() {
        let terms = standardTerms(end: day(2027, 6, 15))
        #expect(RentCalculator.amountDue(for: period(2027, 7), terms: terms) == nil)
    }

    @Test("Rien n'est dû avant le mois d'entrée")
    func nothingBeforeStart() {
        let terms = standardTerms(start: day(2027, 3, 1))
        #expect(RentCalculator.amountDue(for: period(2027, 2), terms: terms) == nil)
    }

    @Test("Entrée et sortie dans le même mois de février bissextile")
    func sameMonthLeapYear() throws {
        let terms = standardTerms(start: day(2028, 2, 10), end: day(2028, 2, 19))
        let due = try #require(RentCalculator.amountDue(for: period(2028, 2), terms: terms))
        #expect(due.occupiedDays == 10)
        // 650 × 10 / 29 = 224,137… → 224,14 ; 70 × 10 / 29 = 24,137… → 24,14
        #expect(due.rent == euros(22_414))
        #expect(due.charges == euros(2_414))
    }

    @Test("Le montant dû suit le bail fourni, sans mémoire des calculs précédents")
    func recomputedFromTerms() throws {
        var terms = standardTerms()
        let before = try #require(RentCalculator.amountDue(for: period(2027, 1), terms: terms))
        terms.rent = euros(70_000)
        let after = try #require(RentCalculator.amountDue(for: period(2027, 1), terms: terms))
        #expect(before.total == euros(72_000))
        #expect(after.total == euros(77_000))
    }
}

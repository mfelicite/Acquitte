import Foundation
import Testing
@testable import AcquitteCore

@Suite("Montant en lettres")
struct AmountInWordsTests {
    @Test("Accords de vingt et cent", arguments: [
        (8_000, "quatre-vingts euros"),
        (8_100, "quatre-vingt-un euros"),
        (20_000, "deux cents euros"),
        (20_100, "deux cent un euros"),
        (72_000, "sept cent vingt euros")
    ])
    func agreement(cents: Int, expected: String) {
        #expect(AmountInWords.french(euros(cents)) == expected)
    }

    @Test("Singulier pour 1")
    func singular() {
        #expect(AmountInWords.french(euros(100)) == "un euro")
        #expect(AmountInWords.french(euros(1)) == "un centime")
        #expect(AmountInWords.french(euros(101)) == "un euro et un centime")
    }

    @Test("Euros et centimes séparés")
    func eurosAndCents() {
        #expect(AmountInWords.french(euros(46_451)) == "quatre cent soixante-quatre euros et cinquante-et-un centimes")
        #expect(AmountInWords.french(euros(50)) == "cinquante centimes")
    }

    @Test("Zéro et millions")
    func edgeCases() {
        #expect(AmountInWords.french(0) == "zéro euro")
        #expect(AmountInWords.french(euros(200_000_000)) == "deux millions d’euros")
        #expect(AmountInWords.french(euros(100_000)) == "mille euros")
    }
}

@Suite("Dates civiles")
struct CivilDateTests {
    @Test("Clés de stockage aller-retour")
    func keys() {
        #expect(day(2027, 1, 5).key == 20_270_105)
        #expect(CivilDate(key: 20_270_105) == day(2027, 1, 5))
        #expect(period(2027, 1).key == 202_701)
        #expect(Period(key: 202_701) == period(2027, 1))
        #expect(CivilDate(key: 20_270_230) == nil)
    }

    @Test("Jours réels du mois")
    func daysInMonth() {
        #expect(period(2027, 2).numberOfDays == 28)
        #expect(period(2028, 2).numberOfDays == 29)
        #expect(period(2100, 2).numberOfDays == 28)
        #expect(period(2000, 2).numberOfDays == 29)
        #expect(period(2027, 6).numberOfDays == 30)
    }

    @Test("Échéance le 31 dans un mois court")
    func dueDayClamped() {
        #expect(period(2027, 2).dueDate(dueDay: 31) == day(2027, 2, 28))
        #expect(period(2027, 1).dueDate(dueDay: 5) == day(2027, 1, 5))
    }

    @Test("Mois suivant et précédent")
    func navigation() {
        #expect(period(2026, 12).next == period(2027, 1))
        #expect(period(2027, 1).previous == period(2026, 12))
    }

    @Test("Le jour civil dépend du fuseau du calendrier fourni")
    func timeZone() throws {
        // 31 décembre 2026 à 23 h 30 UTC : déjà le 1er janvier à Paris.
        let instant = Date(timeIntervalSince1970: 1_798_759_800)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = try #require(TimeZone(identifier: "UTC"))
        var paris = Calendar(identifier: .gregorian)
        paris.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        #expect(CivilDate(instant, calendar: utc) == day(2026, 12, 31))
        #expect(CivilDate(instant, calendar: paris) == day(2027, 1, 1))
    }
}

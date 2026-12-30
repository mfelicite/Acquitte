import Foundation
import Testing
@testable import AcquitteCore

@Suite("Saisie du logement et du bailleur")
struct HomeInputTests {
    private func validInput() -> HomeInput {
        var input = HomeInput(today: day(2027, 1, 5))
        input.label = "Studio des Lilas"
        input.address = PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon")
        input.tenantNames = [" Hugo Lemaire ", ""]
        input.rentText = "650"
        input.chargesText = "70,00"
        return input
    }

    @Test("Une saisie complète donne un bail")
    func valid() throws {
        let input = validInput()
        #expect(input.problems.isEmpty)
        #expect(input.monthlyTotal == euros(72_000))
        let lease = try #require(input.lease)
        #expect(lease.tenantNames == ["Hugo Lemaire"])
        #expect(lease.email == nil)
        #expect(lease.terms.start == day(2027, 1, 1))
        #expect(lease.terms.rent == euros(65_000))
    }

    @Test("Un formulaire vide signale chaque champ obligatoire, dans l'ordre")
    func empty() {
        let input = HomeInput(today: day(2027, 1, 5))
        #expect(input.problems == [.missingLabel, .missingStreet, .missingCity, .missingTenant, .invalidRent])
        #expect(input.lease == nil)
    }

    @Test("Montants : loyer positif et lisible, charges facultatives")
    func amounts() {
        var input = validInput()
        input.chargesText = " "
        #expect(input.monthlyTotal == euros(65_000))
        #expect(input.problems.isEmpty)
        input.chargesText = "70,123"
        #expect(input.problems == [.invalidCharges])
        #expect(input.monthlyTotal == nil)
        input.chargesText = ""
        for text in ["", "0", "abc"] {
            input.rentText = text
            #expect(input.problems == [.invalidRent])
        }
    }

    @Test("L'accord suppose une adresse e-mail valide")
    func email() {
        var input = validInput()
        input.emailConsentOn = day(2025, 9, 1)
        #expect(input.problems == [.consentWithoutEmail])
        for text in ["hugo", "hugo@exemple", "hugo@exemple.", "hugo lemaire@exemple.fr"] {
            input.email = text
            #expect(input.problems == [.invalidEmail])
        }
        input.email = " hugo.lemaire@example.fr "
        #expect(input.lease?.email == "hugo.lemaire@example.fr")
    }

    @Test("La sortie ne précède pas l'entrée ; le même jour est permis")
    func end() {
        var input = validInput()
        input.end = day(2026, 12, 31)
        #expect(input.problems == [.endBeforeStart])
        input.end = day(2027, 1, 1)
        #expect(input.problems.isEmpty)
    }

    @Test("Un code postal seul n'est pas une ville")
    func postalCodeOnly() {
        var input = validInput()
        input.address.city = "69007"
        #expect(input.problems == [.missingCity])
    }

    @Test("Rouvrir un logement redonne la même saisie")
    func roundTrip() throws {
        var input = validInput()
        input.email = "hugo.lemaire@example.fr"
        input.emailConsentOn = day(2025, 9, 1)
        input.end = day(2027, 6, 15)
        input.rentText = "1250,5"
        let home = Home(id: UUID(), label: input.label, address: input.address, lease: try #require(input.lease))
        let reopened = HomeInput(home: home)
        #expect(reopened.rentText == "1\u{202F}250,50")
        #expect(reopened.lease == input.lease)
    }

    @Test("Bailleur : nom et adresse obligatoires")
    func landlord() {
        let empty = LandlordIdentity(name: " ", kind: .person, address: PostalAddress(street: "", city: ""))
        #expect(empty.problems == [.missingName, .missingStreet, .missingCity])
        let claire = LandlordIdentity(name: "Claire Vasseur", kind: .person, address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon"))
        #expect(claire.problems.isEmpty)
    }

    @Test("Dates courtes des formulaires")
    func shortDates() {
        #expect(FrenchText.shortDate(day(2025, 9, 1)) == "1er sept. 2025")
        #expect(FrenchText.shortDate(day(2027, 12, 31)) == "31 déc. 2027")
    }
}

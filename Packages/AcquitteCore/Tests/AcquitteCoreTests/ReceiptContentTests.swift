import Foundation
import Testing
@testable import AcquitteCore

@Suite("Contenu des documents")
struct ReceiptContentTests {
    private let claire = LandlordIdentity(
        name: "Claire Vasseur",
        kind: .person,
        address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon")
    )

    private func request(
        _ payments: [PaymentEntry],
        terms: LeaseTerms = standardTerms(),
        tenants: [String] = ["Hugo Lemaire"],
        landlord: LandlordIdentity? = nil,
        replaces: ReplacedDocument? = nil
    ) throws -> ReceiptRequest {
        ReceiptRequest(
            number: "2027-01-001",
            issuedOn: day(2027, 1, 5),
            landlord: landlord ?? claire,
            tenantNames: tenants,
            propertyAddress: PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon"),
            chargesKind: terms.chargesKind,
            due: try #require(RentCalculator.amountDue(for: period(2027, 1), terms: terms)),
            payments: payments,
            replaces: replaces
        )
    }

    private func paid(_ cents: Int, on date: CivilDate = day(2027, 1, 5), _ source: PaymentSource = .tenant) -> PaymentEntry {
        PaymentEntry(amount: euros(cents), receivedOn: date, source: source)
    }

    @Test("Quittance de 720 € : tout le contenu demandé, rien d'autre")
    func rentReceipt() throws {
        let content = try ReceiptBuilder.content(for: request([paid(72_000)]))
        #expect(content == ReceiptContent(
            kind: .rentReceipt,
            title: "Quittance de loyer",
            number: "2027-01-001",
            periodText: "du 1er au 31 janvier 2027",
            replacementText: nil,
            landlordName: "Claire Vasseur",
            landlordAddressLines: ["8 rue du Moulin", "69003 Lyon"],
            tenantNames: ["Hugo Lemaire"],
            propertyAddressLines: ["12 rue des Lilas", "69007 Lyon"],
            amountLines: [
                AmountLine(label: "Loyer hors charges", amount: "650,00\u{00A0}€"),
                AmountLine(label: "Provision pour charges", amount: "70,00\u{00A0}€"),
                AmountLine(label: "Total payé", amount: "720,00\u{00A0}€", isEmphasized: true)
            ],
            amountInWords: "Soit sept cent vingt euros.",
            paymentText: "Paiement reçu le 5 janvier 2027.",
            placeAndDate: "Fait à Lyon, le 5 janvier 2027",
            cancellationText: "Cette quittance annule les reçus partiels remis pour la même période."
        ))
    }

    @Test("400 € reçus sur 720 € : reçu partiel, reste dû 320 €, jamais une quittance")
    func partialReceipt() throws {
        let content = try ReceiptBuilder.content(for: request([paid(40_000)]))
        #expect(content.kind == .partialPaymentReceipt)
        #expect(content.title == "Reçu de paiement partiel")
        #expect(content.amountLines.map(\.label) == ["Loyer hors charges", "Provision pour charges", "Total dû", "Somme reçue", "Reste dû"])
        #expect(content.amountLines.last?.amount == "320,00\u{00A0}€")
        #expect(content.amountInWords == "Somme reçue en lettres : quatre cents euros.")
        #expect(content.cancellationText == nil)
    }

    @Test("Un centime manquant : toujours un reçu partiel")
    func oneCentShort() throws {
        #expect(try ReceiptBuilder.content(for: request([paid(71_999)])).kind == .partialPaymentReceipt)
    }

    @Test("400 €, puis 320 € : quittance de 720 € qui annule le reçu")
    func twoPayments() throws {
        let content = try ReceiptBuilder.content(for: request([paid(32_000, on: day(2027, 1, 18)), paid(40_000)]))
        #expect(content.kind == .rentReceipt)
        #expect(content.amountLines.last?.amount == "720,00\u{00A0}€")
        #expect(content.paymentText == "Paiements reçus : 400,00\u{00A0}€ le 5 janvier 2027 et 320,00\u{00A0}€ le 18 janvier 2027.")
        #expect(content.cancellationText != nil)
    }

    @Test("500 € du locataire et 220 € d'aide au logement : les deux parts indiquées")
    func housingAid() throws {
        let sameDay = try ReceiptBuilder.content(for: request([paid(50_000), paid(22_000, .housingAid)]))
        #expect(sameDay.kind == .rentReceipt)
        #expect(sameDay.paymentText == "Paiement reçu le 5 janvier 2027 : 500,00\u{00A0}€ du locataire et 220,00\u{00A0}€ versés directement par l’aide au logement.")

        let twoDays = try ReceiptBuilder.content(for: request(
            [paid(50_000), paid(22_000, on: day(2027, 1, 8), .housingAid)], tenants: ["Awa Diallo", "Thomas Nguyen"]
        ))
        #expect(twoDays.paymentText == "Paiements reçus : 500,00\u{00A0}€ des locataires le 5 janvier 2027 et 220,00\u{00A0}€ versés directement par l’aide au logement le 8 janvier 2027.")

        let aidOnly = try ReceiptBuilder.content(for: request([paid(22_000, .housingAid)]))
        #expect(aidOnly.paymentText == "Paiement reçu le 5 janvier 2027, versé directement par l’aide au logement.")
    }

    @Test("Mois d'entrée : période et montants au prorata")
    func prorated() throws {
        let content = try ReceiptBuilder.content(for: request([paid(46_451)], terms: standardTerms(start: day(2027, 1, 12))))
        #expect(content.periodText == "du 12 au 31 janvier 2027")
        #expect(content.amountLines.map(\.amount) == ["419,35\u{00A0}€", "45,16\u{00A0}€", "464,51\u{00A0}€"])
    }

    @Test("Trop-perçu : la quittance atteste le total dû")
    func overpaid() throws {
        #expect(try ReceiptBuilder.content(for: request([paid(75_000)])).amountLines.last?.amount == "720,00\u{00A0}€")
    }

    @Test("Correction : annule et remplace")
    func replacement() throws {
        let receipt = try ReceiptBuilder.content(for: request([paid(72_000)], replaces: .init(number: "2027-01-001", kind: .rentReceipt)))
        #expect(receipt.replacementText == "Annule et remplace la quittance 2027-01-001")
        let partial = try ReceiptBuilder.content(for: request([paid(40_000)], replaces: .init(number: "2027-01-001", kind: .partialPaymentReceipt)))
        #expect(partial.replacementText == "Annule et remplace le reçu de paiement partiel 2027-01-001")
    }

    @Test("Forfait de charges et SCI")
    func flatRateAndCompany() throws {
        var terms = standardTerms()
        terms.chargesKind = .flatRate
        let sci = LandlordIdentity(name: "Les Tilleuls", kind: .sci, address: PostalAddress(street: "", city: ""))
        let content = try ReceiptBuilder.content(for: request([paid(72_000)], terms: terms, landlord: sci))
        #expect(content.amountLines[1].label == "Forfait de charges")
        #expect(content.landlordName == "SCI Les Tilleuls")
        #expect(content.landlordAddressLines.isEmpty)
        #expect(content.placeAndDate == "Fait le 5 janvier 2027")
        #expect(LandlordIdentity(name: "SCI Les Tilleuls", kind: .sci, address: sci.address).displayName == "SCI Les Tilleuls")
    }

    @Test("Refus : aucun versement, bailleur sans nom, aucun locataire")
    func refusals() throws {
        var unnamed = claire
        unnamed.name = " "
        #expect(throws: ReceiptError.nothingReceived) { try ReceiptBuilder.content(for: request([])) }
        #expect(throws: ReceiptError.missingLandlordName) { try ReceiptBuilder.content(for: request([paid(72_000)], landlord: unnamed)) }
        #expect(throws: ReceiptError.missingTenant) { try ReceiptBuilder.content(for: request([paid(72_000)], tenants: [" "])) }
    }

    @Test("Modifier le loyer ne change aucun document déjà émis")
    func frozenOnceIssued() throws {
        var terms = standardTerms()
        let issued = try ReceiptBuilder.content(for: request([paid(72_000)], terms: terms))
        let stored = try JSONEncoder().encode(issued)
        terms.rent = euros(70_000)
        #expect(try ReceiptBuilder.content(for: request([paid(72_000)], terms: terms)).kind == .partialPaymentReceipt)
        #expect(try JSONDecoder().decode(ReceiptContent.self, from: stored) == issued)
    }
}

@Suite("Mise en forme française")
struct FrenchTextTests {
    @Test("Montants")
    func amounts() {
        #expect(FrenchText.euros(euros(125_050)) == "1\u{202F}250,50\u{00A0}€")
        #expect(FrenchText.euros(euros(5)) == "0,05\u{00A0}€")
        #expect(FrenchText.shortEuros(euros(72_000)) == "720\u{00A0}€")
        #expect(FrenchText.shortEuros(euros(46_451)) == "464,51\u{00A0}€")
    }

    @Test("Dates, élision, listes")
    func words() {
        #expect(FrenchText.date(day(2027, 8, 1)) == "1er août 2027")
        #expect(FrenchText.range(from: day(2027, 6, 1), to: day(2027, 6, 15)) == "du 1er au 15 juin 2027")
        #expect(FrenchText.ofMonth(period(2027, 1)) == "de janvier")
        #expect(FrenchText.ofMonth(period(2027, 4)) == "d’avril")
        #expect(FrenchText.list(["A", "B", "C"]) == "A, B et C")
        #expect(FrenchText.list([]) == "")
    }

    @Test("Ville sans code postal")
    func cityName() {
        #expect(PostalAddress(street: "", city: "69003 Lyon").cityName == "Lyon")
        #expect(PostalAddress(street: "", city: " Saint-Étienne ").cityName == "Saint-Étienne")
    }
}

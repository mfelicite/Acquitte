import Foundation
import Testing
@testable import AcquitteCore

@Suite("Historique, corrections et récapitulatif")
struct HistoryTests {
    private let homeID = UUID()

    private func paid(_ cents: Int, on date: CivilDate, _ source: PaymentSource = .tenant) -> PaymentEntry {
        PaymentEntry(amount: euros(cents), receivedOn: date, source: source)
    }

    private func receipt(
        _ number: String, _ payments: [PaymentEntry], period month: Period = period(2027, 1), created: TimeInterval = 0, replaces: String? = nil
    ) throws -> IssuedReceipt {
        let request = ReceiptRequest(
            number: number, issuedOn: payments[0].receivedOn,
            landlord: LandlordIdentity(name: "Claire Vasseur", kind: .person, address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon")),
            tenantNames: ["Hugo Lemaire"], propertyAddress: PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon"),
            chargesKind: .provision, due: try #require(RentCalculator.amountDue(for: month, terms: standardTerms())), payments: payments,
            replaces: replaces.map { ReplacedDocument(number: $0, kind: .rentReceipt) }
        )
        return IssuedReceipt(
            id: UUID(), homeID: homeID, request: request, content: try ReceiptBuilder.content(for: request),
            delivery: nil, createdAt: Date(timeIntervalSince1970: created)
        )
    }

    private func home(name: String = "Studio", start: CivilDate = day(2026, 1, 1), end: CivilDate? = nil, since: Period? = nil) -> Home {
        Home(
            id: homeID, label: name, address: PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon"),
            lease: LeaseDetails(tenantNames: ["Hugo Lemaire"], email: nil, emailConsentOn: nil, terms: standardTerms(start: start, end: end)),
            trackedSince: since
        )
    }

    // MARK: Documents

    @Test("Le document en vigueur est le dernier émis ; celui qu'il remplace le sait")
    func currentAndReplaced() throws {
        let first = try receipt("2027-01-001", [paid(72_000, on: day(2027, 1, 5))])
        let second = try receipt("2027-01-002", [paid(72_000, on: day(2027, 1, 6))], created: 10, replaces: "2027-01-001")
        let all = [first, second]
        #expect(all.current(homeID: homeID, period: period(2027, 1)) == second)
        #expect(all.current(homeID: homeID, period: period(2027, 2)) == nil)
        #expect(all.current(homeID: UUID(), period: period(2027, 1)) == nil)
        #expect(all.replacement(of: first) == second)
        #expect(all.replacement(of: second) == nil)
    }

    @Test("Un numéro attribué deux fois se voit sur les deux documents, jusqu'à ce que l'un soit corrigé")
    func duplicateNumbers() throws {
        let payment = [paid(72_000, on: day(2027, 1, 5))]
        let first = try receipt("2027-01-001", payment)
        let other = try receipt("2027-01-001", payment, created: 5)
        let unique = try receipt("2027-01-002", payment, created: 6)
        #expect([first, unique].contains(where: [first, unique].hasDuplicateNumber) == false)
        let all = [first, other, unique]
        #expect(all.filter(all.hasDuplicateNumber).map(\.id) == [first.id, other.id])
        let corrected = all + [try receipt("2027-01-003", payment, created: 7, replaces: "2027-01-001")]
        #expect(!corrected.contains(where: corrected.hasDuplicateNumber))
    }

    @Test("Trois documents gratuits ; une correction ne compte pas")
    func freeAllowance() throws {
        let payment = [paid(72_000, on: day(2027, 1, 5))]
        #expect(FreeAllowance.remaining(after: []) == 3)
        var issued = [try receipt("2027-01-001", payment), try receipt("2027-01-002", payment, replaces: "2027-01-001")]
        #expect(FreeAllowance.remaining(after: issued) == 2)
        issued += try ["2027-02-001", "2027-03-001", "2027-04-001"].map { try receipt($0, payment) }
        #expect(FreeAllowance.remaining(after: issued) == 0)
    }

    @Test("Changer le loyer ne rouvre pas un mois déjà attesté")
    func frozenDue() throws {
        var terms = standardTerms()
        terms.rent = 700
        let payments = [paid(72_000, on: day(2027, 1, 5))]
        let january = try #require(RentMonth(period: period(2027, 1), terms: terms, payments: payments, document: receipt("2027-01-001", payments)))
        #expect(january.settlement.status == .paid)
        let february = try #require(RentMonth(period: period(2027, 2), terms: terms, payments: [], document: nil))
        #expect(february.due.total == 770)
        #expect(RentMonth(period: period(2025, 12), terms: terms, payments: [], document: nil) == nil)
    }

    @Test("E-mail d'une quittance et d'un reçu partiel")
    func email() throws {
        let full = ReceiptEmail(try receipt("2027-01-001", [paid(72_000, on: day(2027, 1, 5))]).content, period: period(2027, 1))
        #expect(full.subject == "Quittance de loyer, janvier 2027")
        #expect(full.fileName == "Quittance 2027-01-001.pdf")
        #expect(full.body == "Bonjour Hugo Lemaire,\n\nVous trouverez ci-joint votre quittance de loyer du 1er au 31 janvier 2027, pour un montant de 720,00\u{00A0}€.\n\nBonne journée,\nClaire Vasseur")
        let partial = ReceiptEmail(try receipt("2027-01-001", [paid(40_000, on: day(2027, 1, 5))]).content, period: period(2027, 1))
        #expect(partial.fileName == "Reçu 2027-01-001.pdf")
        #expect(partial.body.contains("votre reçu de paiement partiel du 1er au 31 janvier 2027, pour un montant de 400,00\u{00A0}€."))
    }

    // MARK: Correction

    @Test("Correction : une ligne par jour, deux parts, et rien ne se perd")
    func correction() {
        let payments = [paid(50_000, on: day(2027, 1, 5)), paid(12_000, on: day(2027, 1, 12)), paid(10_000, on: day(2027, 1, 5), .housingAid)]
        var input = CorrectionInput(payments: payments)
        #expect(input.days.map(\.tenantText) == ["500,00", "120,00"])
        #expect(input.days.map(\.housingAidText) == ["100,00", ""])
        #expect(input.payments.map(Set.init) == Set(payments))
        input.days[1].tenantText = " "
        #expect(input.payments?.count == 2)
        input.days[1].tenantText = "12,345"
        #expect(input.payments == nil)
    }

    @Test("L'accord demande une adresse complète")
    func consent() {
        #expect(ConsentInput(date: day(2027, 1, 5), email: " hugo@example.fr ").validEmail == "hugo@example.fr")
        #expect(ConsentInput(date: day(2027, 1, 5), email: "hugo@").validEmail == nil)
        #expect(ConsentInput(date: day(2027, 1, 5), email: "").validEmail == nil)
    }

    // MARK: Récapitulatif

    private func summary(_ home: Home, last: Period, receipts: [IssuedReceipt] = []) -> AnnualSummary {
        AnnualSummary(year: 2027, home: home, landlordName: "Claire Vasseur", lastPeriod: last) { month in
            let document = receipts.current(homeID: homeID, period: month)
            return RentMonth(period: month, terms: home.lease.terms, payments: document?.request.payments ?? [], document: document)
        }
    }

    @Test("Mois couverts par le bail, sans les mois à venir ni ceux d'avant l'ajout du logement")
    func months() throws {
        #expect(summary(home(), last: period(2027, 3)).rows.map(\.period.month) == [1, 2, 3])
        #expect(summary(home(end: day(2027, 6, 15)), last: period(2027, 12)).rows.last?.due.total == euros(36_000))
        let february = try receipt("2027-02-001", [paid(72_000, on: day(2027, 2, 5))], period: period(2027, 2))
        #expect(summary(home(since: period(2027, 5)), last: period(2027, 6), receipts: [february]).rows.map(\.period.month) == [2, 5, 6])
    }

    @Test("Totaux et fichier pour tableur")
    func totalsAndCSV() throws {
        let january = try receipt("2027-01-001", [paid(40_000, on: day(2027, 1, 5)), paid(32_000, on: day(2027, 1, 12))])
        let february = try receipt("2027-02-001", [paid(40_050, on: day(2027, 2, 5))], period: period(2027, 2))
        let result = summary(home(name: "Studio; Lyon"), last: period(2027, 2), receipts: [january, february])
        #expect(result.totalReceived == euros(112_050))
        #expect(result.paidCount == 1)
        let lines = result.csv.dropFirst().components(separatedBy: "\r\n")
        #expect(result.csv.hasPrefix("\u{FEFF}"))
        #expect(lines[1] == "\"Studio; Lyon\";janvier 2027;650,00;70,00;720,00;720,00;12/01/2027;2027-01-001")
        #expect(lines[3] == "Total;;;;1440,00;1120,50;;")
        #expect(summary(home(name: "=1+1"), last: period(2027, 1)).csv.contains("'=1+1;janvier 2027"))
    }

    @Test("« de » s'élide devant une voyelle")
    func elision() {
        #expect(FrenchText.of("Hugo Lemaire") == "de Hugo Lemaire")
        #expect(FrenchText.of("Awa Diallo") == "d’Awa Diallo")
        #expect(FrenchText.of("Élise Roy et Hugo Lemaire") == "d’Élise Roy et Hugo Lemaire")
        #expect(FrenchText.of("") == "de ")
    }
}

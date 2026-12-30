import AcquitteCore
import AcquitteData
import Foundation
import MessageUI
import Testing
import UIKit
@testable import Acquitte

/// Du loyer reçu à la correction, sans Mail ni imprimante : leurs réponses sont choisies par le test.
@MainActor
@Suite("Parcours des documents")
struct DocumentFlowTests {
    private let store: RentalStore
    private let system = FakeSystem()
    private let inbox = ReminderInbox()
    private let calendar = Calendar(identifier: .gregorian)
    private let day = CivilDate(year: 2027, month: 1, day: 5)!

    init() throws {
        store = try RentalStore(.memory)
        let identity = LandlordIdentity(name: "Claire Vasseur", kind: .person, address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon"))
        let ink = UIGraphicsImageRenderer(size: CGSize(width: 60, height: 20)).pngData { $0.fill(CGRect(x: 5, y: 8, width: 50, height: 3)) }
        try store.saveLandlord(identity, newSignature: ink)
        let form = HomeFormModel(store: store, today: day)
        form.input.label = "Studio des Lilas"
        form.input.address = PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon")
        form.tenants[0].name = "Hugo Lemaire"
        form.input.rentText = "650"
        form.input.chargesText = "70"
        form.input.start = CivilDate(year: 2026, month: 12, day: 1)!
        #expect(form.proceed())
    }

    private var home: Home { store.homes[0] }

    private func main(_ entitlements: Entitlements? = nil) -> MainModel {
        let now = day.startDate(in: calendar)!
        return MainModel(
            store: store, reminders: system.reminders, lock: system.lock, entitlements: entitlements ?? system.entitlements, widget: system.widget,
            inbox: inbox, services: system.services, now: { now }
        )
    }

    private func giveConsent() throws {
        try store.saveEmailConsent(homeID: home.id, email: "hugo@example.com", on: day)
    }

    private func receive(_ model: ThisMonthViewModel) throws -> IssueViewModel {
        model.receiveRent(home.id)
        return try #require(model.issue)
    }

    @Test("Annuler l'impression ou l'e-mail n'enregistre rien ; l'envoi confirmé enregistre tout")
    func nothingIsSavedBeforeDelivery() async throws {
        try giveConsent()
        let thisMonth = main().thisMonth
        let issue = try receive(thisMonth)
        #expect(issue.outcome == .receipt)
        let document = try #require(issue.outgoing)

        system.printSucceeds = false
        await issue.delivery.print(document)
        issue.delivery.sendByEmail(document)
        #expect(issue.delivery.mail?.recipient == "hugo@example.com")
        issue.delivery.mailFinished(.cancelled)
        #expect(store.documents.isEmpty)
        #expect(thisMonth.issue != nil)
        #expect(thisMonth.cards[0].status == .pending)

        issue.delivery.sendByEmail(document)
        issue.delivery.mailFinished(.sent)
        #expect(thisMonth.issue == nil)
        #expect(store.documents.map(\.number) == ["2027-01-001"])
        #expect(store.documents[0].delivery == DocumentDelivery(method: .emailed, on: day))
        #expect(store.documents[0].cardLine == "Quittance envoyée le 5 janvier")
        #expect(thisMonth.cards[0].isPaid)
        #expect(thisMonth.progress.isComplete)
    }

    @Test("Un versement partiel, puis le reste : un reçu, puis une quittance")
    func partialThenRest() async throws {
        let thisMonth = main().thisMonth
        let first = try receive(thisMonth)
        first.share = .part
        #expect(first.outgoing == nil)
        #expect(first.problem == nil)
        first.amountText = "abc"
        #expect(first.problem == .unreadableAmount)
        #expect(first.outgoing == nil)
        first.amountText = "400"
        #expect(first.outcome == .partial)
        #expect(first.remaining == 320)
        await first.delivery.print(try #require(first.outgoing))
        #expect(thisMonth.cards[0].status == .partial(
            remaining: FrenchText.shortEuros(320), received: FrenchText.shortEuros(400), fraction: 400.0 / 720
        ))
        #expect(thisMonth.progress.paid == 0)

        let second = try receive(thisMonth)
        #expect(second.hasPreviousPayments)
        #expect(second.outcome == .completingReceipt)
        #expect(second.totalReceived == 720)
        await second.delivery.print(try #require(second.outgoing))
        #expect(store.documents.map(\.kind) == [.rentReceipt, .partialPaymentReceipt])
        #expect(thisMonth.cards[0].isPaid)
    }

    @Test("Une somme trop élevée reste affichée en avance")
    func advance() async throws {
        let thisMonth = main().thisMonth
        let issue = try receive(thisMonth)
        issue.share = .part
        issue.amountText = "750"
        #expect(issue.outcome == .receiptWithAdvance(FrenchText.shortEuros(30)))
        await issue.delivery.print(try #require(issue.outgoing))
        guard case .paid(let advance, _) = thisMonth.cards[0].status else { Issue.record("Le loyer est payé"); return }
        #expect(advance == FrenchText.shortEuros(30))
    }

    @Test("Sans accord, pas d'adresse d'envoi ; l'accord donné, elle apparaît")
    func consent() throws {
        let issue = try receive(main().thisMonth)
        #expect(!issue.canEmail)
        #expect(issue.outgoing?.recipient == nil)
        issue.askForConsent()
        let consent = try #require(issue.consent)
        #expect(!consent.save())
        #expect(consent.isEmailInvalid)
        consent.input.email = "hugo@example.com"
        #expect(consent.save())
        #expect(issue.outgoing?.recipient == "hugo@example.com")
    }

    @Test("Sans Mail configuré, l'e-mail passe par le partage, et le fichier temporaire disparaît")
    func shareFallback() throws {
        try giveConsent()
        system.canSendMail = false
        let issue = try receive(main().thisMonth)
        issue.delivery.sendByEmail(try #require(issue.outgoing))
        #expect(issue.delivery.mail == nil)
        let file = try #require(issue.delivery.share)
        #expect(FileManager.default.fileExists(atPath: file.url.path))
        issue.delivery.shareFinished(completed: false)
        #expect(!FileManager.default.fileExists(atPath: file.url.path))
        #expect(store.documents.isEmpty)
    }

    @Test("Corriger crée un second document ; le premier ne change pas et ne se corrige plus")
    func correction() async throws {
        let main = main()
        let issue = try receive(main.thisMonth)
        await issue.delivery.print(try #require(issue.outgoing))
        let original = store.documents[0]
        let originalPDF = try store.pdf(documentID: original.id)

        main.history.open(original)
        let document = try #require(main.history.document)
        #expect(document.canCorrect)
        document.correct()
        let correction = try #require(document.correction)
        #expect(!correction.canCreate)
        #expect(!correction.canChooseBasis)
        correction.input.days[0].tenantText = "500"
        #expect(correction.newKind == .partialPaymentReceipt)
        correction.input.days[0].housingAidText = "250"
        #expect(correction.advance == FrenchText.shortEuros(30))
        correction.input.days[0].housingAidText = "220"
        #expect(correction.advance == nil)
        #expect(correction.newKind == .rentReceipt)
        correction.create()

        #expect(document.correction == nil)
        #expect(document.receipt?.number == "2027-01-002")
        #expect(document.receipt?.request.replaces?.number == "2027-01-001")
        #expect(document.receipt?.delivery == nil)
        #expect(store.documents.contains(original))
        #expect(try store.pdf(documentID: original.id) == originalPDF)
        #expect(main.history.isReplaced(original))

        main.history.open(original)
        #expect(main.history.document?.canCorrect == false)
        #expect(main.history.document?.replacedBy == "2027-01-002")
    }

    @Test("Si le loyer a changé depuis, la correction laisse choisir")
    func correctionBasis() async throws {
        let main = main()
        let issue = try receive(main.thisMonth)
        await issue.delivery.print(try #require(issue.outgoing))
        let edit = HomeFormModel(store: store, home: home, today: day)
        edit.input.rentText = "700"
        #expect(edit.proceed())
        #expect(main.thisMonth.cards[0].isPaid, "Un document émis garde son loyer")

        main.history.open(store.documents[0])
        main.history.document?.correct()
        let correction = try #require(main.history.document?.correction)
        #expect(correction.canChooseBasis)
        correction.basis = .current
        #expect(correction.newKind == .partialPaymentReceipt)
    }

    @Test("L'historique : le total de l'année, ses documents, et les deux fichiers")
    func history() async throws {
        system.owned = .yearly
        let entitlements = system.entitlements
        await entitlements.refresh()
        let main = main(entitlements)
        #expect(main.showsDock)
        #expect(main.history.isEmpty)
        let issue = try receive(main.thisMonth)
        await issue.delivery.print(try #require(issue.outgoing))
        #expect(main.history.year == 2027)
        #expect(main.history.documents.map(\.number) == ["2027-01-001"])
        #expect(main.history.summary?.totalReceived == 720)

        main.history.sharePDF()
        let pdf = try #require(main.history.share)
        #expect(try Data(contentsOf: pdf.url).starts(with: Data("%PDF".utf8)))
        main.history.shareFinished()
        main.history.shareCSV()
        #expect(main.history.share?.url.pathExtension == "csv")
        main.history.shareFinished()
    }

    // MARK: Mois précédents

    @Test("Un mois passé reste sous le mois en cours jusqu'à ce qu'il soit payé en entier")
    func lateRent() async throws {
        let added = CivilDate(year: 2026, month: 11, day: 20)!.startDate(in: calendar)!
        try store.saveHome(
            id: nil, label: "Maison Bellevue", address: PostalAddress(street: "3 chemin des Vignes", city: "69004 Lyon"),
            lease: home.lease, now: added
        )
        let house = try #require(store.homes.first { $0.label == "Maison Bellevue" })
        let thisMonth = main().thisMonth
        func late() -> [ThisMonthViewModel.LateRent] { thisMonth.lateRents.filter { $0.id.homeID == house.id } }
        let december = Period(year: 2026, month: 12)!
        #expect(late().map(\.id.period) == [december])
        #expect(late()[0].remaining == FrenchText.shortEuros(720))

        thisMonth.receiveRent(house.id, for: december)
        let part = try #require(thisMonth.issue)
        #expect(part.title == "Loyer de décembre 2026")
        part.share = .part
        part.amountText = "400"
        await part.delivery.print(try #require(part.outgoing))
        #expect(late().map(\.remaining) == [FrenchText.shortEuros(320)])
        #expect(late()[0].isPartial)

        thisMonth.receiveRent(house.id, for: december)
        let rest = try #require(thisMonth.issue)
        await rest.delivery.print(try #require(rest.outgoing))
        #expect(late().isEmpty)
        #expect(store.documents.map(\.number).sorted() == ["2026-12-001", "2026-12-002"])
        #expect(thisMonth.cards.first { $0.id == house.id }?.status == .pending)
    }

    // MARK: Achats

    /// Trois mois payés d'avance : les documents gratuits sont utilisés.
    private func useFreeDocuments() async throws {
        for month in 1...3 {
            let date = CivilDate(year: 2027, month: month, day: 5)!.startDate(in: calendar)!
            let model = ThisMonthViewModel(store: store, entitlements: system.entitlements, services: system.services, now: { date })
            let issue = try receive(model)
            await issue.delivery.print(try #require(issue.outgoing))
        }
        #expect(store.documents.count == 3)
    }

    private func april(_ entitlements: Entitlements) -> ThisMonthViewModel {
        let date = CivilDate(year: 2027, month: 4, day: 5)!.startDate(in: calendar)!
        return ThisMonthViewModel(store: store, entitlements: entitlements, services: system.services, now: { date })
    }

    @Test("Le quatrième document ouvre l'offre ; une fois l'achat fait, « Loyer reçu » reprend")
    func offerAtFourthDocument() async throws {
        try await useFreeDocuments()
        let entitlements = system.entitlements
        let model = april(entitlements)
        model.receiveRent(home.id, share: .part)
        #expect(model.issue == nil)
        let offer = try #require(model.offer)
        #expect(offer.freeDocumentsLeft == 0)
        await offer.load()
        #expect(offer.selectedOffer?.price == "9,99 €")

        system.purchase = .cancelled
        await offer.buy()
        #expect(offer.message == nil)
        system.purchase = .pending
        await offer.buy()
        #expect(offer.message == .pending)
        #expect(model.offer != nil)

        system.purchase = .bought
        offer.selection = .lifetime
        await offer.buy()
        #expect(entitlements.plan == .lifetime)
        #expect(model.offer == nil)
        model.offerClosed()
        #expect(model.issue?.share == .part)
    }

    @Test("« Plus tard » n'ouvre rien ; l'historique et la correction restent possibles")
    func laterKeepsHistory() async throws {
        try await useFreeDocuments()
        let model = april(system.entitlements)
        model.receiveRent(home.id)
        model.offer = nil
        model.offerClosed()
        #expect(model.issue == nil)
        model.open(store.documents[0])
        let document = try #require(model.document)
        #expect(document.outgoing != nil)
        document.correct()
        #expect(document.correction != nil)
    }

    @Test("Partager le récapitulatif annuel demande l'achat, puis reprend tout seul")
    func summaryNeedsPurchase() async throws {
        let entitlements = system.entitlements
        let history = main(entitlements).history
        history.shareCSV()
        #expect(history.share == nil)
        let offer = try #require(history.offer)
        await offer.restore()
        #expect(offer.message == .nothingToRestore)
        system.owned = .yearly
        await offer.restore()
        #expect(history.offer == nil)
        history.offerClosed()
        #expect(history.share != nil)
        history.shareFinished()
    }

    @Test("Sans connexion, l'écran d'achat le dit et permet de réessayer")
    func offline() async {
        system.isOnline = false
        let offer = OfferViewModel(entitlements: system.entitlements, store: store) {}
        await offer.load()
        #expect(offer.offers == .unavailable)
        await offer.restore()
        #expect(offer.message == .restoreFailed)
        system.isOnline = true
        await offer.load()
        #expect(offer.selectedOffer?.plan == .yearly)
    }

    // MARK: Rappels

    @Test("L'autorisation est demandée une fois le logement enregistré, puis les rappels suivent les loyers")
    func reminders() async throws {
        let model = main()
        await model.refresh()
        #expect(system.permission == .notAsked)
        #expect(system.pending.isEmpty)
        await model.homeFormClosed()
        #expect(system.pending.first?.title == "Loyer de janvier reçu ?")
        #expect(system.pending.first?.day == day)

        let issue = try receive(model.thisMonth)
        await issue.delivery.print(try #require(issue.outgoing))
        await model.refresh()
        #expect(system.pending.first?.rent.period == Period(year: 2027, month: 2))
        #expect(system.isPaid(RentKey(homeID: home.id, period: Period(year: 2027, month: 1)!)))
        #expect(!system.isPaid(RentKey(homeID: home.id, period: Period(year: 2027, month: 2)!)))
    }

    @Test("Couper les rappels les retire ; un refus d'iOS se voit dans les réglages")
    func reminderSettings() async {
        let reminders = system.reminders
        await reminders.setEnabled(true, store: store, today: day)
        #expect(reminders.isOn)
        #expect(!system.pending.isEmpty)
        await reminders.setEnabled(false, store: store, today: day)
        #expect(!reminders.isOn)
        #expect(system.pending.isEmpty)
        #expect(!system.reminders.isEnabled)
        system.permission = .denied
        await reminders.setEnabled(true, store: store, today: day)
        #expect(reminders.isBlocked)
        #expect(!reminders.isOn)
    }

    @Test("« Pas encore » repousse de trois jours, et les vieux reports s'oublient")
    func snooze() {
        let snoozes = ReminderSnoozes(system.defaults)
        let january = RentKey(homeID: home.id, period: Period(year: 2027, month: 1)!)
        let february = RentKey(homeID: home.id, period: Period(year: 2027, month: 2)!)
        #expect(snoozes.snooze(january, from: day) == CivilDate(year: 2027, month: 1, day: 8))
        #expect(snoozes.all.keys.contains(january))
        _ = snoozes.snooze(february, from: CivilDate(year: 2027, month: 2, day: 5)!)
        #expect(Set(snoozes.all.keys) == [february])
    }

    @Test("Répondre au rappel ouvre le loyer, sans jamais fermer une saisie en cours")
    func reminderAnswer() async throws {
        let model = main()
        let rent = RentKey(homeID: home.id, period: Period(year: 2027, month: 1)!)
        model.tab = .history
        model.openSettings()
        model.settings?.editLandlord()
        model.settings?.landlordForm?.identity.name = "Claire"
        inbox.answer = ReminderAnswer(rent: rent, choice: .part)
        #expect(model.readyAnswer == nil)

        model.settings?.landlordForm = nil
        let answer = try #require(model.readyAnswer)
        await model.handle(answer, closing: .zero)
        #expect(inbox.answer == nil)
        #expect(model.settings == nil)
        #expect(model.tab == .thisMonth)
        let issue = try #require(model.thisMonth.issue)
        #expect(issue.share == .part)

        issue.share = .all
        await issue.delivery.print(try #require(issue.outgoing))
        await model.handle(ReminderAnswer(rent: rent, choice: .all), closing: .zero)
        #expect(model.thisMonth.issue == nil)
        #expect(model.thisMonth.document?.documentID == store.documents.first?.id)
    }

    @Test("Le widget suit chaque loyer reçu, et connaît déjà le mois prochain")
    func widgetFollows() async throws {
        let main = main()
        await main.refresh()
        #expect(system.roundups?[day.period]?.headline == "0 loyer sur 1")
        let issue = try receive(main.thisMonth)
        await issue.delivery.print(try #require(issue.outgoing))
        await main.refresh()
        #expect(system.roundups?[day.period]?.isComplete == true)
        #expect(system.roundups?[day.period.next]?.paid == 0)
    }
}

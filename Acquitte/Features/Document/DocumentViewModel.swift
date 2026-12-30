import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état d'un document émis : on le relit, on le renvoie, on le corrige.
@Observable
final class DocumentViewModel: Identifiable {
    private(set) var documentID: IssuedReceipt.ID
    private(set) var pdf: Data?
    /// Le document est là, mais son PDF arrive encore d'iCloud.
    private(set) var isPDFOnItsWay = false
    var consent: ConsentModel?
    var correction: CorrectionViewModel?
    var saveFailed = false
    @ObservationIgnored private(set) lazy var delivery = DeliveryModel(services: services) { [weak self] in self?.delivered($0) }

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let today: CivilDate
    @ObservationIgnored private let services: DeliveryServices

    init(store: RentalStore, documentID: IssuedReceipt.ID, today: CivilDate, services: DeliveryServices) {
        self.store = store
        self.documentID = documentID
        self.today = today
        self.services = services
        loadPDF()
    }

    /// Change quand iCloud apporte quelque chose.
    var revision: Int { store.revision }

    /// Un PDF émis ne change plus : une fois lu, il est gardé.
    func loadPDF() {
        guard pdf == nil else { return }
        do {
            pdf = try store.pdf(documentID: documentID)
            isPDFOnItsWay = pdf == nil
        } catch {
            isPDFOnItsWay = false
        }
    }

    var receipt: IssuedReceipt? { store.documents.first { $0.id == documentID } }
    private var home: Home? { receipt.flatMap { store.home($0.homeID) } }

    /// Le numéro du document qui l'annule et le remplace.
    var replacedBy: String? { receipt.flatMap(store.documents.replacement(of:))?.number }

    var isDuplicate: Bool { receipt.map(store.documents.hasDuplicateNumber) ?? false }

    /// Seul le document en vigueur du mois se corrige.
    var canCorrect: Bool {
        guard let receipt else { return false }
        return store.documents.current(homeID: receipt.homeID, period: receipt.period)?.id == documentID
    }

    /// Quelque chose est en cours : on ne referme pas l'écran tout seul.
    var isBusy: Bool { delivery.isActive || consent != nil || correction?.hasChanges == true }

    var canEmail: Bool { home?.delivery.canEmail == true }
    var tenants: String { FrenchText.list(home?.lease.tenantNames ?? []) }

    var outgoing: OutgoingDocument? {
        guard let receipt, let pdf else { return nil }
        return OutgoingDocument(content: receipt.content, period: receipt.period, pdf: pdf, recipient: canEmail ? home?.lease.email : nil)
    }

    func askForConsent() {
        consent = home.map { ConsentModel(store: store, home: $0, today: today) }
    }

    func correct() {
        guard canCorrect, let receipt, let home else { return }
        correction = CorrectionViewModel(store: store, home: home, original: receipt, today: today) { [weak self] newID in
            guard let self else { return }
            documentID = newID
            pdf = nil
            loadPDF()
            correction = nil
        }
    }

    private func delivered(_ method: DeliveryMethod) {
        do {
            try store.recordDelivery(DocumentDelivery(method: method, on: today), documentID: documentID)
        } catch {
            saveFailed = true
        }
    }
}

import AcquitteCore
import AcquitteData
import AcquitteDocuments
import Foundation
import Observation

/// L'état de l'historique : un logement, une année, ses documents et son récapitulatif.
@Observable
final class HistoryViewModel {
    private var chosenHomeID: UUID?
    private var chosenYear: Int?
    var document: DocumentViewModel?
    var share: ShareFile?
    var exportFailed = false
    var offer: OfferViewModel?

    @ObservationIgnored private var waitingForPurchase: (() -> Void)?
    @ObservationIgnored private let entitlements: Entitlements

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let today: () -> CivilDate
    @ObservationIgnored private let services: DeliveryServices

    init(store: RentalStore, entitlements: Entitlements, services: DeliveryServices, today: @escaping () -> CivilDate) {
        self.store = store
        self.entitlements = entitlements
        self.services = services
        self.today = today
    }

    var isEmpty: Bool { store.documents.isEmpty }
    var homes: [Home] { store.homes }

    /// Le logement choisi, ou celui du dernier document émis.
    var homeID: UUID? {
        get { chosenHomeID ?? store.documents.first?.homeID ?? store.homes.first?.id }
        set { chosenHomeID = newValue; chosenYear = nil }
    }

    private var homeDocuments: [IssuedReceipt] { store.documents.filter { $0.homeID == homeID } }

    /// Les années qui ont un document, et l'année en cours, de la plus récente à la plus ancienne.
    var years: [Int] { Set(homeDocuments.map(\.period.year) + [today().year]).sorted(by: >) }

    /// L'année choisie, ou celle du dernier mois attesté.
    var year: Int {
        get { chosenYear ?? homeDocuments.map(\.period.year).max() ?? today().year }
        set { chosenYear = newValue }
    }

    /// Les documents de l'année, le mois le plus récent d'abord.
    var documents: [IssuedReceipt] {
        homeDocuments.filter { $0.period.year == year }.sorted { ($0.period, $0.number) > ($1.period, $1.number) }
    }

    func isReplaced(_ receipt: IssuedReceipt) -> Bool { store.documents.replacement(of: receipt) != nil }

    func isDuplicate(_ receipt: IssuedReceipt) -> Bool { store.documents.hasDuplicateNumber(receipt) }

    var summary: AnnualSummary? {
        guard let home = homeID.flatMap(store.home) else { return nil }
        return AnnualSummary(
            year: year, home: home, landlordName: store.landlord?.identity.displayName ?? "", lastPeriod: today().period
        ) { store.month($0, home: home) }
    }

    func open(_ receipt: IssuedReceipt) {
        document = DocumentViewModel(store: store, documentID: receipt.id, today: today(), services: services)
    }

    // MARK: Récapitulatif

    func sharePDF() { export("pdf") { try SummaryPDF.data(for: $0) } }
    func shareCSV() { export("csv") { Data($0.csv.utf8) } }

    func shareFinished() {
        share?.delete()
        share = nil
    }

    /// L'écran d'achat s'est refermé : si l'achat est fait, le partage reprend.
    func offerClosed() {
        if entitlements.canExportSummary { waitingForPurchase?() }
        waitingForPurchase = nil
    }

    /// Un envoi ou un achat est en cours.
    var isBusy: Bool { share != nil || document?.isBusy == true || offer?.isWorking == true }

    /// Referme ce qui est ouvert. `true` s'il y avait quelque chose.
    func closeSheets() -> Bool {
        let hadSheet = document != nil || offer != nil
        waitingForPurchase = nil
        document = nil
        offer = nil
        return hadSheet
    }

    /// Le total de l'année se lit toujours. Le partager fait partie de l'offre.
    private func export(_ type: String, _ make: @escaping (AnnualSummary) throws -> Data) {
        guard entitlements.canExportSummary else {
            waitingForPurchase = { [weak self] in self?.export(type, make) }
            offer = OfferViewModel(entitlements: entitlements, store: store) { [weak self] in self?.offer = nil }
            return
        }
        guard let summary else { return }
        do {
            share = try ShareFile(try make(summary), named: "Loyers \(summary.year), \(summary.homeName).\(type)")
        } catch {
            exportFailed = true
        }
    }
}

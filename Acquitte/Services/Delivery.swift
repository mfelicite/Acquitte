import AcquitteCore
import Foundation
import MessageUI
import Observation
import UIKit

/// Un document prêt à partir.
struct OutgoingDocument {
    let content: ReceiptContent
    let period: Period
    let pdf: Data
    /// L'adresse du locataire, s'il a donné son accord.
    let recipient: String?
}

/// Ce que l'app demande au système. Remplacé par des réponses choisies dans les tests.
struct DeliveryServices {
    var canSendMail: () -> Bool
    /// `true` si l'impression a été lancée, `false` si elle a été annulée.
    var print: (_ pdf: Data, _ jobName: String) async -> Bool

    static let system = DeliveryServices(
        canSendMail: { MFMailComposeViewController.canSendMail() },
        print: { await DocumentPrinter.print($0, jobName: $1) }
    )
}

/// Remet un document : Mail, impression ou partage. Le système confirme la fin de chaque geste ;
/// c'est seulement là que la remise est notée.
@Observable
final class DeliveryModel {
    struct MailDraft: Identifiable {
        let id = UUID()
        let recipient: String
        let email: ReceiptEmail
        let pdf: Data
    }

    var mail: MailDraft?
    var share: ShareFile?
    var failed = false
    private(set) var isPrinting = false

    @ObservationIgnored private let services: DeliveryServices
    @ObservationIgnored private let onDelivered: (DeliveryMethod) -> Void

    init(services: DeliveryServices, onDelivered: @escaping (DeliveryMethod) -> Void) {
        self.services = services
        self.onDelivered = onDelivered
    }

    /// Ouvre Mail, tout rempli. Si Mail n'est pas configuré, ouvre la feuille de partage.
    func sendByEmail(_ document: OutgoingDocument) {
        guard let recipient = document.recipient else { return }
        guard services.canSendMail() else { return share(document) }
        mail = MailDraft(recipient: recipient, email: ReceiptEmail(document.content, period: document.period), pdf: document.pdf)
    }

    func share(_ document: OutgoingDocument) {
        do {
            share = try ShareFile(document.pdf, named: ReceiptEmail(document.content, period: document.period).fileName)
        } catch {
            failed = true
        }
    }

    func print(_ document: OutgoingDocument) async {
        guard !isPrinting else { return }
        isPrinting = true
        defer { isPrinting = false }
        if await services.print(document.pdf, ReceiptEmail(document.content, period: document.period).fileName) {
            onDelivered(.printed)
        }
    }

    func mailFinished(_ result: MFMailComposeResult) {
        mail = nil
        switch result {
        case .sent: onDelivered(.emailed)
        case .saved: onDelivered(.drafted)
        case .failed: failed = true
        case .cancelled: break
        @unknown default: break
        }
    }

    func shareFinished(completed: Bool) {
        share?.delete()
        share = nil
        if completed { onDelivered(.shared) }
    }
}

/// Un fichier temporaire à partager, chiffré quand l'iPhone est verrouillé, et effacé ensuite.
struct ShareFile: Identifiable {
    let id = UUID()
    let url: URL

    init(_ data: Data, named name: String) throws {
        let folder = URL.temporaryDirectory.appending(path: "Partage/\(id.uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appending(path: name.replacing("/", with: "-"))
        try data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    func delete() {
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }
}

private enum DocumentPrinter {
    static func print(_ pdf: Data, jobName: String) async -> Bool {
        let info = UIPrintInfo.printInfo()
        info.outputType = .general
        info.jobName = jobName
        let controller = UIPrintInteractionController.shared
        controller.printInfo = info
        controller.printingItem = pdf
        return await withCheckedContinuation { continuation in
            let finish: UIPrintInteractionController.CompletionHandler = { _, completed, _ in
                continuation.resume(returning: completed)
            }
            let isPresented: Bool
            // Sur iPad, la feuille d'impression s'ancre à un endroit de l'écran.
            if UIDevice.current.userInterfaceIdiom == .pad, let view = frontView {
                let bottom = CGRect(x: view.bounds.midX, y: view.bounds.maxY - 80, width: 1, height: 1)
                isPresented = controller.present(from: bottom, in: view, animated: true, completionHandler: finish)
            } else {
                isPresented = controller.present(animated: true, completionHandler: finish)
            }
            if !isPresented { continuation.resume(returning: false) }
        }
    }

    private static var frontView: UIView? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var controller = scenes.compactMap(\.keyWindow).first?.rootViewController
        while let next = controller?.presentedViewController { controller = next }
        return controller?.view
    }
}

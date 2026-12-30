import AcquitteCore
import MessageUI
import SwiftUI

extension View {
    /// Mail et la feuille de partage, au-dessus de l'écran qui remet un document.
    func deliverySheets(_ model: DeliveryModel) -> some View {
        modifier(DeliverySheets(model: model))
    }
}

private struct DeliverySheets: ViewModifier {
    @Bindable var model: DeliveryModel

    func body(content: Content) -> some View {
        content
            .sheet(item: $model.mail) { draft in
                MailComposer(draft: draft) { model.mailFinished($0) }.ignoresSafeArea()
            }
            .sheet(item: $model.share) { file in
                ShareSheet(file: file) { model.shareFinished(completed: $0) }.ignoresSafeArea()
            }
            .alert("Le document n’est pas parti", isPresented: $model.failed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Réessayez, ou imprimez-le.")
            }
    }
}

/// L'e-mail prérempli de Mail. iOS demande toujours d'appuyer soi-même sur « Envoyer ».
private struct MailComposer: UIViewControllerRepresentable {
    let draft: DeliveryModel.MailDraft
    let onFinish: (MFMailComposeResult) -> Void

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.mailComposeDelegate = context.coordinator
        controller.setToRecipients([draft.recipient])
        controller.setSubject(draft.email.subject)
        controller.setMessageBody(draft.email.body, isHTML: false)
        controller.addAttachmentData(draft.pdf, mimeType: "application/pdf", fileName: draft.email.fileName)
        return controller
    }

    func updateUIViewController(_ controller: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        private let onFinish: (MFMailComposeResult) -> Void

        init(onFinish: @escaping (MFMailComposeResult) -> Void) {
            self.onFinish = onFinish
        }

        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: (any Error)?) {
            onFinish(result)
        }
    }
}

/// La feuille de partage du système.
struct ShareSheet: UIViewControllerRepresentable {
    let file: ShareFile
    let onFinish: (Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [file.url], applicationActivities: nil)
        controller.completionWithItemsHandler = { activity, completed, _, _ in
            // Fermer une app choisie sans rien envoyer ramène à la liste : ce n'est pas fini.
            if completed || activity == nil { onFinish(completed) }
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

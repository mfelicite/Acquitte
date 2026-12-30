import AcquitteCore
import SwiftUI

public enum ReceiptPDFError: Error, Equatable {
    case unreadableSignature
    /// Même réduit, le texte ne tient pas sur une page.
    case tooLong
    case renderingFailed
}

/// Le PDF d'un document : une seule page A4, en texte vectoriel.
@MainActor
public enum ReceiptPDF {
    /// A4 en points (210 × 297 mm).
    public static var pageSize: CGSize { A4Page.size }

    /// - Parameter signature: l'image PNG transparente dessinée par le bailleur.
    public static func data(for content: ReceiptContent, signature: Data) throws(ReceiptPDFError) -> Data {
        guard let image = UIImage(data: signature) else { throw .unreadableSignature }
        return try A4Page.pdf(
            of: ReceiptSheet(content: content, signature: image),
            title: "\(content.title) \(content.number)", author: content.landlordName
        )
    }
}

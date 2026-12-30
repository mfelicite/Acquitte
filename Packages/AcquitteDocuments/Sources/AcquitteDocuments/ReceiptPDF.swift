import AcquitteCore
import CoreGraphics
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
    public static let pageSize = CGSize(width: 595.28, height: 841.89)

    /// En dessous, le texte courant imprimé ferait moins de 8 points.
    static let smallestScale: CGFloat = 0.52

    /// - Parameter signature: l'image PNG transparente dessinée par le bailleur.
    public static func data(for content: ReceiptContent, signature: Data) throws(ReceiptPDFError) -> Data {
        guard let image = UIImage(data: signature) else { throw .unreadableSignature }
        let sheet = ReceiptSheet(content: content, signature: image)
        guard let scale = fittingScale(for: sheet) else { throw .tooLong }

        let width = ReceiptSheet.size.width - ReceiptSheet.margins.leading - ReceiptSheet.margins.trailing
        let toPage = pageSize.width / ReceiptSheet.size.width
        let page = sheet
            .frame(width: width / scale, height: availableHeight / scale, alignment: .topLeading)
            .scaleEffect(scale * toPage, anchor: .topLeading)
            .frame(width: width * toPage, height: availableHeight * toPage, alignment: .topLeading)
            .padding(.leading, ReceiptSheet.margins.leading * toPage)
            .padding(.top, ReceiptSheet.margins.top * toPage)
            .frame(width: pageSize.width, height: pageSize.height, alignment: .topLeading)
            .background(.white)
            .modifier(PaperEnvironment())

        let data = NSMutableData()
        var mediaBox = CGRect(origin: .zero, size: pageSize)
        let info = [
            kCGPDFContextTitle: "\(content.title) \(content.number)",
            kCGPDFContextAuthor: content.landlordName
        ] as CFDictionary
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let pdf = CGContext(consumer: consumer, mediaBox: &mediaBox, info) else { throw .renderingFailed }
        let renderer = ImageRenderer(content: page)
        renderer.proposedSize = ProposedViewSize(pageSize)
        renderer.render { _, draw in
            pdf.beginPDFPage(nil)
            draw(pdf)
            pdf.endPDFPage()
        }
        pdf.closePDF()
        return data as Data
    }

    /// La plus grande échelle, 1 au plus, à laquelle tout tient sur la page. Réduire élargit aussi
    /// les lignes : chaque échelle est donc mesurée. `nil` si le texte deviendrait illisible.
    static func fittingScale(for sheet: ReceiptSheet) -> CGFloat? {
        let width = ReceiptSheet.size.width - ReceiptSheet.margins.leading - ReceiptSheet.margins.trailing
        return stride(from: 1, through: smallestScale, by: -0.04).first { scale in
            height(of: sheet, width: width / scale) * scale <= availableHeight
        }
    }

    private static var availableHeight: CGFloat {
        ReceiptSheet.size.height - ReceiptSheet.margins.top - ReceiptSheet.margins.bottom
    }

    private static func height(of sheet: ReceiptSheet, width: CGFloat) -> CGFloat {
        let renderer = ImageRenderer(content: sheet.frame(width: width).fixedSize(horizontal: false, vertical: true).modifier(PaperEnvironment()))
        var height = CGFloat.infinity
        renderer.render { size, _ in height = size.height }
        return height
    }
}

/// Le papier ne suit pas les réglages de l'iPhone : ni mode sombre, ni taille de texte.
private struct PaperEnvironment: ViewModifier {
    func body(content: Content) -> some View {
        content
            .environment(\.colorScheme, .light)
            .environment(\.dynamicTypeSize, .large)
            .environment(\.legibilityWeight, .regular)
            .environment(\.locale, Locale(identifier: "fr_FR"))
            .environment(\.layoutDirection, .leftToRight)
    }
}

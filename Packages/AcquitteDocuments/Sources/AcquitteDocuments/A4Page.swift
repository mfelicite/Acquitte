import CoreGraphics
import SwiftUI

/// Imprime une mise en page sur une seule feuille A4, en texte vectoriel.
@MainActor
enum A4Page {
    /// A4 en points (210 × 297 mm).
    static let size = CGSize(width: 595.28, height: 841.89)

    /// La feuille telle que dessinée, avant agrandissement.
    static let sheet = CGSize(width: 420, height: 594)
    static let margins = EdgeInsets(top: 38, leading: 36, bottom: 30, trailing: 36)

    /// En dessous, le texte courant imprimé ferait moins de 8 points.
    static let smallestScale: CGFloat = 0.52

    static func pdf(of content: some View, title: String, author: String) throws(ReceiptPDFError) -> Data {
        guard let scale = fittingScale(for: content) else { throw .tooLong }

        let toPage = size.width / sheet.width
        let page = content
            .frame(width: width / scale, height: height / scale, alignment: .topLeading)
            .scaleEffect(scale * toPage, anchor: .topLeading)
            .frame(width: width * toPage, height: height * toPage, alignment: .topLeading)
            .padding(.leading, margins.leading * toPage)
            .padding(.top, margins.top * toPage)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .background(.white)
            .modifier(PaperEnvironment())

        let data = NSMutableData()
        var mediaBox = CGRect(origin: .zero, size: size)
        let info = [kCGPDFContextTitle: title, kCGPDFContextAuthor: author] as CFDictionary
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let pdf = CGContext(consumer: consumer, mediaBox: &mediaBox, info) else { throw .renderingFailed }
        let renderer = ImageRenderer(content: page)
        renderer.proposedSize = ProposedViewSize(size)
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
    static func fittingScale(for content: some View) -> CGFloat? {
        stride(from: 1, through: smallestScale, by: -0.04).first { scale in
            measuredHeight(of: content, width: width / scale) * scale <= height
        }
    }

    private static var width: CGFloat { sheet.width - margins.leading - margins.trailing }
    private static var height: CGFloat { sheet.height - margins.top - margins.bottom }

    private static func measuredHeight(of content: some View, width: CGFloat) -> CGFloat {
        let renderer = ImageRenderer(content: content.frame(width: width).fixedSize(horizontal: false, vertical: true).modifier(PaperEnvironment()))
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

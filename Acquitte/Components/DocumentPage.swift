import AcquitteCore
import AcquitteDesign
import PDFKit
import SwiftUI

/// La page A4 d'un document, dessinée en vectoriel à la largeur disponible.
struct DocumentPage: View {
    let pdf: Data
    let content: ReceiptContent

    var body: some View {
        if let page = PDFDocument(data: pdf)?.page(at: 0) {
            let bounds = page.bounds(for: .mediaBox)
            Canvas { context, size in
                context.withCGContext { cg in
                    cg.translateBy(x: 0, y: size.height)
                    cg.scaleBy(x: size.width / bounds.width, y: -size.height / bounds.height)
                    page.draw(with: .mediaBox, to: cg)
                }
            }
            .aspectRatio(bounds.width / bounds.height, contentMode: .fit)
            .background(Color.sheet)
            .clipShape(.rect(cornerRadius: Radius.sheet))
            .overlay { RoundedRectangle(cornerRadius: Radius.sheet).stroke(Color.rule) }
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: content.spokenText))
        }
    }
}

/// La page en grand, à agrandir du bout des doigts.
struct DocumentReader: View {
    let pdf: Data

    var body: some View {
        // Une vue neuve par document : changer celui d'une PDFView déjà affichée lui fait prendre le focus
        // pendant la mise à jour de SwiftUI, et l'app se fige.
        PDFReader(pdf: pdf).id(pdf)
    }
}

private struct PDFReader: UIViewRepresentable {
    let pdf: Data

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.displayMode = .singlePage
        view.backgroundColor = UIColor(Color.paper)
        view.autoScales = true
        view.document = PDFDocument(data: pdf)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {}
}

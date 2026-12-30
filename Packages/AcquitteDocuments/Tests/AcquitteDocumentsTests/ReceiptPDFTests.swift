import AcquitteCore
import Foundation
import PDFKit
import Testing
import UIKit
@testable import AcquitteDocuments

@MainActor
@Suite("PDF des documents")
struct ReceiptPDFTests {
    enum Sample: CaseIterable {
        case full, partial, correction, longest

        @MainActor var content: ReceiptContent {
            get throws {
                switch self {
                case .full: try Samples.full()
                case .partial: try Samples.partial()
                case .correction: try Samples.correction()
                case .longest: try Samples.longest()
                }
            }
        }
    }

    @Test("Une seule page A4, où l'on retrouve chaque texte du document", arguments: Sample.allCases)
    func onePage(sample: Sample) throws {
        let content = try sample.content
        let document = try #require(PDFDocument(data: ReceiptPDF.data(for: content, signature: Samples.signature)))
        #expect(document.pageCount == 1)
        let page = try #require(document.page(at: 0))
        let box = page.bounds(for: .mediaBox)
        #expect(abs(box.width - 595.28) < 0.1 && abs(box.height - 841.89) < 0.1)

        let text = squeezed(try #require(page.string))
        let expected = [content.title, content.number, content.periodText, content.landlordName, content.amountInWords, content.paymentText, content.placeAndDate]
            + [content.replacementText, content.attestation, content.cancellationText].compactMap(\.self)
            + content.landlordAddressLines + content.tenantNames + content.propertyAddressLines
            + content.amountLines.flatMap { [$0.label, $0.amount] }
        for string in expected {
            #expect(text.contains(squeezed(string)), "\(string)")
        }
        #expect(document.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String == "\(content.title) \(content.number)")
    }

    @Test("Rien ne sort des marges, même dans le cas le plus long", arguments: Sample.allCases)
    func insideMargins(sample: Sample) throws {
        let pdf = try ReceiptPDF.data(for: sample.content, signature: Samples.signature)
        let ink = try #require(inkBounds(pdf))
        #expect(ink.minX >= 45 && ink.maxX <= ReceiptPDF.pageSize.width - 45)
        #expect(ink.minY >= 40 && ink.maxY <= ReceiptPDF.pageSize.height - 35)
    }

    @Test("Un filet au-dessus du tableau et sous chaque ligne, sauf la dernière", arguments: Sample.allCases)
    func rules(sample: Sample) throws {
        let content = try sample.content
        #expect(ruleCount(try ReceiptPDF.data(for: content, signature: Samples.signature)) == content.amountLines.count)
    }

    @Test("Les documents courants gardent leur taille dessinée ; le plus long reste lisible")
    func scale() throws {
        let image = try #require(UIImage(data: Samples.signature))
        for content in [try Samples.full(), try Samples.partial(), try Samples.correction()] {
            #expect(A4Page.fittingScale(for: ReceiptSheet(content: content, signature: image)) == 1)
        }
        let longest = try #require(A4Page.fittingScale(for: ReceiptSheet(content: Samples.longest(), signature: image)))
        #expect(longest >= 0.75)
    }

    @Test("Un texte démesuré ou une signature illisible sont refusés, jamais tronqués")
    func refusals() throws {
        let endless = try Samples.content(
            address: PostalAddress(street: String(repeating: "Résidence Les Lilas, ", count: 200), city: "69007 Lyon"),
            payments: [PaymentEntry(amount: 720, receivedOn: day(2027, 1, 5), source: .tenant)]
        )
        #expect(throws: ReceiptPDFError.tooLong) { try ReceiptPDF.data(for: endless, signature: Samples.signature) }
        let full = try Samples.full()
        #expect(throws: ReceiptPDFError.unreadableSignature) { try ReceiptPDF.data(for: full, signature: Data([1])) }
    }

    @Test("Récapitulatif : douze mois et le total sur une page")
    func summary() throws {
        let terms = LeaseTerms(rent: 1_650, charges: 170, chargesKind: .provision, dueDay: 5, start: day(2025, 9, 1))
        let home = Home(
            id: UUID(), label: "Studio des Lilas", address: PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon"),
            lease: LeaseDetails(tenantNames: ["Hugo Lemaire"], email: nil, emailConsentOn: nil, terms: terms)
        )
        let summary = AnnualSummary(year: 2027, home: home, landlordName: "Claire Vasseur", lastPeriod: day(2027, 12, 1).period) { period in
            RentMonth(period: period, terms: terms, payments: [PaymentEntry(amount: 1_820, receivedOn: period.dueDate(dueDay: 5), source: .tenant)], document: nil)
        }
        let pdf = try SummaryPDF.data(for: summary)
        let document = try #require(PDFDocument(data: pdf))
        #expect(document.pageCount == 1)
        let text = squeezed(try #require(document.page(at: 0)?.string))
        for string in ["Loyers encaissés en 2027", "Studio des Lilas", "janvier", "décembre", FrenchText.euros(21_840)] {
            #expect(text.contains(squeezed(string)), "\(string)")
        }
        let ink = try #require(inkBounds(pdf))
        #expect(ink.minX >= 45 && ink.maxX <= ReceiptPDF.pageSize.width - 45)
    }

    /// Le PDF coupe les lignes et remplace les espaces insécables : seules les lettres comptent.
    private func squeezed(_ text: String) -> String {
        text.filter { !$0.isWhitespace }.precomposedStringWithCompatibilityMapping
    }

    /// Le rectangle qui contient tout ce qui est imprimé, en points depuis le haut de la page.
    private func inkBounds(_ pdf: Data) -> CGRect? {
        let rows = grayRows(pdf, scale: 1)
        let dark = rows.indices.filter { rows[$0].contains { $0 < 200 } }
        guard let first = dark.first, let last = dark.last else { return nil }
        let columns = dark.flatMap { y in rows[y].indices.filter { rows[y][$0] < 200 } }
        guard let minX = columns.min(), let maxX = columns.max() else { return nil }
        return CGRect(x: minX, y: first, width: maxX - minX, height: last - first)
    }

    /// Le nombre de filets : des bandes continues d'une marge à l'autre.
    private func ruleCount(_ pdf: Data) -> Int {
        let isRule = grayRows(pdf, scale: 2).map { row in
            row[(row.count / 7)..<(row.count * 6 / 7)].allSatisfy { $0 < 235 }
        }
        return isRule.indices.filter { isRule[$0] && ($0 == 0 || !isRule[$0 - 1]) }.count
    }

    private func grayRows(_ pdf: Data, scale: Int) -> [[UInt8]] {
        guard let page = PDFDocument(data: pdf)?.page(at: 0)?.pageRef else { return [] }
        let width = Int(ReceiptPDF.pageSize.width) * scale, height = Int(ReceiptPDF.pageSize.height) * scale
        var pixels = [UInt8](repeating: 255, count: width * height)
        pixels.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
            )
            context?.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
            context?.drawPDFPage(page)
        }
        return (0..<height).map { Array(pixels[($0 * width)..<(($0 + 1) * width)]) }
    }
}

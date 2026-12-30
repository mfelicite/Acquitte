import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Une quittance ou un reçu, tel que dessiné : une feuille A4 de 420 points de large.
/// `A4Page` l'agrandit aux dimensions réelles.
struct ReceiptSheet: View {
    let content: ReceiptContent
    let signature: UIImage

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: content.title)
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .padding(.bottom, 2)
            paragraph("N° \(content.number), période \(content.periodText)").foregroundStyle(Color.sheetSoft)
            if let replacement = content.replacementText {
                paragraph(replacement).foregroundStyle(Color.sheetSoft)
            }
            parties
                .padding(.top, 22)
                .padding(.bottom, content.attestation == nil ? 32 : 18)
            if let attestation = content.attestation {
                paragraph(attestation).padding(.bottom, 18)
            }
            amounts
            paragraph(content.amountInWords)
            paragraph(content.paymentText)
            signatureBlock.padding(.top, 14)
            Spacer(minLength: 12)
            if let cancellation = content.cancellationText {
                Text(verbatim: cancellation)
                    .font(.system(size: 9, design: .serif))
                    .foregroundStyle(Color.sheetSoft)
            }
        }
        .font(.system(size: 11, design: .serif))
        .foregroundStyle(Color.sheetInk)
    }

    private var parties: some View {
        HStack(alignment: .top, spacing: 16) {
            party("Bailleur", lines: [content.landlordName] + content.landlordAddressLines)
            party(
                content.tenantNames.count > 1 ? "Locataires" : "Locataire",
                lines: content.tenantNames + content.propertyAddressLines
            )
        }
    }

    private func party(_ role: String, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            paragraph(role).foregroundStyle(Color.sheetSoft)
            ForEach(Array(lines.enumerated()), id: \.offset) { paragraph($0.element) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var amounts: some View {
        VStack(spacing: 0) {
            rule
            ForEach(Array(content.amountLines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(verbatim: line.label)
                    Spacer(minLength: 0)
                    Text(verbatim: line.amount).monospacedDigit().fixedSize()
                }
                .font(.system(size: line.isEmphasized ? 15 : 11, weight: line.isEmphasized ? .semibold : .regular, design: .serif))
                .frame(minHeight: line.isEmphasized ? 20 : 16)
                .padding(.vertical, 6)
                if !line.isEmphasized { rule }
            }
        }
    }

    private var rule: some View {
        // Un point entier : une hauteur plus fine peut être arrondie à zéro et disparaître.
        Color.sheetRule.frame(height: 1)
    }

    /// Dans la moitié droite, sous le nom du locataire.
    private var signatureBlock: some View {
        HStack(alignment: .top, spacing: 16) {
            Color.clear.frame(maxWidth: .infinity, maxHeight: 0)
            VStack(alignment: .leading, spacing: 4) {
                // Si la ligne est trop longue, elle se coupe après la ville, jamais dans la date.
                paragraph(placeAndDate)
                Image(uiImage: signature)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 150, height: 60, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var placeAndDate: String {
        guard let comma = content.placeAndDate.lastIndex(of: ",") else { return content.placeAndDate }
        let date = content.placeAndDate[content.placeAndDate.index(after: comma)...].dropFirst()
        return content.placeAndDate[...comma] + " " + date.replacing(" ", with: "\u{A0}")
    }

    /// Du texte de 11 points sur des lignes de 16.
    private func paragraph(_ text: String) -> some View {
        Text(verbatim: text)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 1.5)
    }
}

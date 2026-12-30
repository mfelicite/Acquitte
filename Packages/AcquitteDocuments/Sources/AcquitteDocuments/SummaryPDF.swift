import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Le récapitulatif annuel d'un logement, sur une page A4.
@MainActor
public enum SummaryPDF {
    public static func data(for summary: AnnualSummary) throws(ReceiptPDFError) -> Data {
        try A4Page.pdf(
            of: SummarySheet(summary: summary),
            title: "Loyers encaissés en \(summary.year), \(summary.homeName)", author: summary.landlordName
        )
    }
}

/// Dans le style des documents : un mois par ligne, et le total.
struct SummarySheet: View {
    let summary: AnnualSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "Loyers encaissés en \(summary.year)")
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .padding(.bottom, 4)
            Text(verbatim: summary.homeName).padding(.bottom, 2)
            Text(verbatim: "Bailleur : \(summary.landlordName)")
                .foregroundStyle(Color.sheetSoft)
                .padding(.bottom, 28)
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 8, verticalSpacing: 6) {
                row(["Mois", "Loyer", "Charges", "Encaissé", "Reçu le", "Document"]).foregroundStyle(Color.sheetSoft)
                rule
                ForEach(summary.rows, id: \.period) { row in
                    self.row([
                        FrenchText.month(row.period), FrenchText.euros(row.due.rent), FrenchText.euros(row.due.charges),
                        FrenchText.euros(row.received), row.lastPaymentDate.map(FrenchText.shortDate) ?? "", row.documentNumber ?? ""
                    ])
                    rule
                }
                GridRow {
                    Text(verbatim: "Total encaissé").gridCellColumns(3)
                    Text(verbatim: FrenchText.euros(summary.totalReceived)).gridCellColumns(3)
                }
                .font(.system(size: 13, weight: .semibold, design: .serif))
                .padding(.top, 2)
            }
            .monospacedDigit()
            .font(.system(size: 9.5, design: .serif))
            Text(verbatim: "Chaque versement compte pour le mois de loyer qu’il règle.")
                .font(.system(size: 9, design: .serif))
                .foregroundStyle(Color.sheetSoft)
                .padding(.top, 16)
            Spacer(minLength: 0)
        }
        .font(.system(size: 11, design: .serif))
        .foregroundStyle(Color.sheetInk)
    }

    private func row(_ cells: [String]) -> some View {
        GridRow {
            ForEach(Array(cells.enumerated()), id: \.offset) { index, cell in
                Text(verbatim: cell)
                    .fixedSize()
                    .frame(maxWidth: index == 0 ? .infinity : nil, alignment: .leading)
            }
        }
    }

    private var rule: some View {
        Color.sheetRule.frame(height: 1).gridCellColumns(6)
    }
}

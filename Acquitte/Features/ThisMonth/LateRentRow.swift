import AcquitteDesign
import SwiftUI

/// Un mois passé, ce qui reste à recevoir, et le chemin vers « Loyer reçu ».
struct LateRentRow: View {
    let rent: ThisMonthViewModel.LateRent
    let month: String
    let onReceive: () -> Void

    var body: some View {
        Button(action: onReceive) {
            HStack(spacing: Spacing.s) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.s) {
                        names.lineLimit(1)
                        Spacer(minLength: Spacing.s)
                        amounts(alignment: .trailing).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        names
                        amounts(alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.graphiteSoft)
                    .accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, 10)
            .frame(minHeight: 64)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Enregistrer ce qui a été reçu")
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: month).foregroundStyle(Color.graphite)
            Text(verbatim: rent.name).font(.footnote).foregroundStyle(Color.graphiteSoft)
        }
    }

    private func amounts(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(verbatim: rent.remaining).monospacedDigit().foregroundStyle(Color.graphite)
            (rent.isPartial ? Text("Reste dû") : Text("En attente")).font(.footnote).foregroundStyle(Color.graphiteSoft)
        }
    }
}

import AcquitteDesign
import SwiftUI

/// Une ligne qui mène ailleurs : un titre, un détail et un chevron.
struct LinkRow: View {
    let title: Text
    let detail: Text
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s) {
                VStack(alignment: .leading, spacing: 2) {
                    title.foregroundStyle(Color.graphite)
                    detail.font(.footnote).foregroundStyle(Color.graphiteSoft)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.graphiteSoft)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.card)
    }
}

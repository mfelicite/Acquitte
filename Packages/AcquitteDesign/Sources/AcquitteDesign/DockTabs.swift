import SwiftUI

/// Les onglets de l'app : une pilule pâle, où le fond bleu glisse vers l'onglet choisi.
public struct DockTabs<Tab: Hashable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var namespace
    @Binding private var selection: Tab
    private let tabs: [Tab]
    private let title: (Tab) -> Text

    public init(selection: Binding<Tab>, tabs: [Tab], title: @escaping (Tab) -> Text) {
        _selection = selection
        self.tabs = tabs
        self.title = title
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.self) { tab in
                let isSelected = tab == selection
                Button {
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.42)) { selection = tab }
                } label: {
                    title(tab)
                        .font(.body.weight(isSelected ? .bold : .semibold))
                        .foregroundStyle(isSelected ? Color.onAction : Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, Spacing.xs)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background {
                            if isSelected {
                                Capsule().fill(Color.action).matchedGeometryEffect(id: "tab", in: namespace)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(5)
        .frame(maxWidth: 248)
        .background(Color.inkWash, in: .capsule)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }
}

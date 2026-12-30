import SwiftUI

/// Les onglets de l'app : une pilule de verre, où le fond bleu glisse vers l'onglet choisi.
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
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.48)) { selection = tab }
                } label: {
                    title(tab)
                        .font(.body.weight(isSelected ? .bold : .semibold))
                        .foregroundStyle(isSelected ? Color.onAction : Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, Spacing.xs)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .matchedGeometryEffect(id: tab, in: namespace)
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .background { SelectionGlass(cornerRadius: 26).matchedGeometryEffect(id: selection, in: namespace, isSource: false) }
        .padding(5)
        .frame(maxWidth: 248)
        .modifier(PillGlass())
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }
}

/// La pilule des onglets : les cartes se voient au travers quand elles passent dessous.
private struct PillGlass: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(.regular, in: .capsule)
        } else {
            content.background(Color.inkWash, in: .capsule)
        }
    }
}

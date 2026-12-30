import SwiftUI

/// Un choix entre quelques options : le fond bleu glisse vers celle que l'on touche.
public struct PillChoice<Option: Hashable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Namespace private var namespace
    @Binding private var selection: Option
    private let options: [Option]
    private let title: (Option) -> Text

    public init(selection: Binding<Option>, options: [Option], title: @escaping (Option) -> Text) {
        _selection = selection
        self.options = options
        self.title = title
    }

    public var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(options, id: \.self) { option in
                let isSelected = option == selection
                Button {
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.38)) { selection = option }
                } label: {
                    title(option)
                        .font(.body.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? Color.onAction : Color.graphite)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.s)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 22)
                                    .fill(Color.action)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Color.well, in: .rect(cornerRadius: 25))
    }
}

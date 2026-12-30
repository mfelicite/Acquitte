import SwiftUI

/// Un grand aplat de couleur vive, pour marquer une étape. Un seul par écran.
public struct BrightPanel<Content: View>: View {
    private let color: Color
    private let content: Content

    public init(_ color: Color, @ViewBuilder content: () -> Content) {
        self.color = color
        self.content = content()
    }

    public var body: some View {
        content
            .foregroundStyle(Color.onBright)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.xxl)
            .padding(.bottom, Spacing.l)
            .background(color, in: .rect(cornerRadius: Radius.card))
    }
}

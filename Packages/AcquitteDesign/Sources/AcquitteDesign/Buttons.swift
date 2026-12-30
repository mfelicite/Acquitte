import SwiftUI

/// Le bouton principal : une pilule pleine, sur toute la largeur.
public struct FilledButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    private let color: Color

    /// `cobalt` sur un aplat vif, `action` partout ailleurs.
    public init(_ color: Color = .action) {
        self.color = color
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(isEnabled ? Color.onAction : Color.graphiteSoft)
            .padding(.horizontal, 20)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(isEnabled ? color : Color.well, in: .rect(cornerRadius: 25))
            .contentShape(.rect(cornerRadius: 25))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

/// Le bouton secondaire : la même pilule, en bleu pâle.
public struct SoftButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(isEnabled ? Color.ink : Color.graphiteSoft)
            .padding(.horizontal, Spacing.s)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(isEnabled ? Color.inkWash : Color.well, in: .rect(cornerRadius: 25))
            .contentShape(.rect(cornerRadius: 25))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Un bouton rond qui ne porte qu'une icône. Toujours lui donner un libellé pour VoiceOver.
public struct RoundButtonStyle: ButtonStyle {
    private let diameter: CGFloat

    public init(diameter: CGFloat = 44) {
        self.diameter = diameter
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: diameter * 0.42, weight: .medium))
            .foregroundStyle(Color.ink)
            .frame(width: diameter, height: diameter)
            .background(Color.inkWash, in: .circle)
            .contentShape(.circle)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

import SwiftUI

/// Le bouton principal : une pilule en verre teinté, sur toute la largeur.
public struct FilledButtonStyle: PrimitiveButtonStyle {
    private let color: Color
    private let label: Color

    /// `cobalt` sur un aplat vif, `sheet` au libellé `cobalt` sur l'écran bleu d'accueil, `action` partout ailleurs.
    public init(_ color: Color = .action, label: Color = .onAction) {
        self.color = color
        self.label = label
    }

    public func makeBody(configuration: Configuration) -> some View {
        WideGlassButton(configuration: configuration, tint: color, label: label)
    }
}

/// Le bouton secondaire : le même verre, en bleu pâle.
public struct SoftButtonStyle: PrimitiveButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        WideGlassButton(configuration: configuration, tint: .inkWash, label: .ink)
    }
}

/// Un bouton rond qui ne porte qu'une icône. Toujours lui donner un libellé pour VoiceOver.
public struct RoundButtonStyle: PrimitiveButtonStyle {
    private let diameter: CGFloat
    private let color: Color
    private let icon: Color

    /// Bleu pâle pour les réglages, `action` pour « + ».
    public init(diameter: CGFloat = 44, _ color: Color = .inkWash, icon: Color = .ink) {
        self.diameter = diameter
        self.color = color
        self.icon = icon
    }

    public func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label
                .labelStyle(.iconOnly)
                .font(.system(size: diameter * 0.42, weight: .medium))
                .foregroundStyle(icon)
                .frame(width: diameter, height: diameter)
                .padding(.vertical, -SystemPadding.vertical)
                .padding(.horizontal, -SystemPadding.round)
        }
        .prominentGlass(tint: color, shape: .circle)
    }
}

private struct WideGlassButton: View {
    @Environment(\.isEnabled) private var isEnabled
    let configuration: PrimitiveButtonStyleConfiguration
    let tint: Color
    let label: Color

    var body: some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(isEnabled ? label : Color.graphiteSoft)
                .padding(.horizontal, Spacing.s)
                .padding(.vertical, Spacing.s)
                .frame(maxWidth: .infinity, minHeight: 50)
                .padding(.vertical, -SystemPadding.vertical)
                .padding(.horizontal, -SystemPadding.horizontal)
        }
        .prominentGlass(tint: isEnabled ? tint : .well, shape: .roundedRectangle(radius: 25))
    }
}

/// Ce que le système ajoute autour du libellé d'un bouton de taille `regular`. `ButtonSizeTests` le vérifie.
private enum SystemPadding {
    static let vertical: CGFloat = 7
    static let horizontal: CGFloat = 12
    static var round: CGFloat { if #available(iOS 26, *) { 7 } else { 12 } }
}

public extension View {
    /// Le verre d'Apple à partir d'iOS 26, le bouton plein du système avant.
    @ViewBuilder func prominentGlass(tint: Color, shape: ButtonBorderShape = .capsule) -> some View {
        if #available(iOS 26, *) {
            buttonStyle(.glassProminent).buttonBorderShape(shape).controlSize(.regular).tint(tint)
        } else {
            buttonStyle(.borderedProminent).buttonBorderShape(shape).controlSize(.regular).tint(tint)
        }
    }

    /// Un bouton de barre : en bleu pâle pour « Annuler », « Fermer » ou le retour, plein pour « Terminer ».
    /// Avant iOS 26, le texte seul, comme le système.
    @ViewBuilder func barGlass(isFilled: Bool = false) -> some View {
        if #available(iOS 26, *) {
            buttonStyle(BarGlassStyle(isFilled: isFilled))
        } else {
            self
        }
    }
}

@available(iOS 26, *)
private struct BarGlassStyle: PrimitiveButtonStyle {
    let isFilled: Bool

    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label.foregroundStyle(isFilled ? Color.onAction : Color.ink)
        }
        .buttonStyle(.glassProminent)
        .tint(isFilled ? .action : .inkWash)
    }
}

/// Le fond bleu de l'option choisie, en verre teinté : il glisse d'une option à l'autre.
struct SelectionGlass: View {
    let cornerRadius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        if #available(iOS 26, *) {
            Color.clear.glassEffect(.regular.tint(.action).interactive(), in: shape)
        } else {
            shape.fill(Color.action)
        }
    }
}

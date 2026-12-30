import SwiftUI

/// Les perforations entre la souche et l'action d'une carte de loyer.
public struct Perforation: View {
    public init() {}

    public var body: some View {
        Canvas { context, size in
            let count = max(Int(size.width / 14), 1)
            let step = size.width / CGFloat(count)
            for index in 0..<count {
                let center = CGPoint(x: (CGFloat(index) + 0.5) * step, y: size.height / 2)
                context.fill(Path(ellipseIn: CGRect(x: center.x - 2.5, y: center.y - 2.5, width: 5, height: 5)), with: .color(.rule))
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

public extension View {
    /// La surface d'une carte de loyer. Payée, elle repose sur ses deux copies, la rose et la jaune,
    /// qui dépassent en éventail comme sur l'icône.
    func rentCard(isFanned: Bool) -> some View {
        background(Color.card, in: .rect(cornerRadius: Radius.card))
            .overlay { RoundedRectangle(cornerRadius: Radius.card).stroke(Color.rule) }
            .background { CardCopy(color: .brightPink, lift: isFanned ? 11 : 0) }
            .background { CardCopy(color: .brightYellow, lift: isFanned ? 22 : 0) }
            .padding(.top, isFanned ? 22 : 0)
    }
}

/// Une copie qui pivote autour du coin bas droit, jusqu'à dépasser de `lift` points en haut à gauche.
/// Derrière une carte haute (très grand texte), elle pivote moins, pour ne pas sortir de l'écran à droite.
private struct CardCopy: View {
    let color: Color
    let lift: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.card)
            .fill(color)
            .opacity(lift == 0 ? 0 : 1)
            .visualEffect { [lift] content, proxy in
                let sine = min(lift / max(proxy.size.width, 1), lift * 0.75 / max(proxy.size.height, 1), 1)
                return content.rotationEffect(.radians(asin(sine)), anchor: .bottomTrailing)
            }
            .accessibilityHidden(true)
    }
}

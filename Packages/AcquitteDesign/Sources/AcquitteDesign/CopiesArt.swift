import SwiftUI

/// Le A de l'icône et ses deux copies, qui s'ouvrent derrière lui à l'apparition.
public struct CopiesArt: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOpen = false

    public init() {}

    public var body: some View {
        ZStack {
            copy(.brightYellow, x: 444, y: 401.15, angle: 17, delay: 0.42)
            copy(.brightPink, x: 416.6, y: 369.6, angle: 8, delay: 0.34)
            PerforatedLetter(x: 380, y: 340, angle: -2).fill(Color.sheet, style: FillStyle(eoFill: true))
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .onAppear { isOpen = true }
    }

    private func copy(_ color: Color, x: CGFloat, y: CGFloat, angle: Double, delay: Double) -> some View {
        let isShown = isOpen || reduceMotion
        return PerforatedLetter(x: x, y: y, angle: angle)
            .fill(color, style: FillStyle(eoFill: true))
            .rotationEffect(.degrees(isShown ? 0 : -10), anchor: UnitPoint(x: 380 / 1024, y: 620 / 1024))
            .opacity(isShown ? 1 : 0)
            .animation(reduceMotion ? nil : .smooth(duration: 0.62).delay(delay), value: isOpen)
    }
}

/// Le A découpé comme une feuille de carnet, placé comme sur l'icône (dessinée sur 1024 points).
private struct PerforatedLetter: Shape {
    let x: CGFloat
    let y: CGFloat
    let angle: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines([CGPoint(x: -64.4, y: -216), CGPoint(x: 49.8, y: -216), CGPoint(x: 196.3, y: 216)])
        // Le bas de chaque pied porte des demi-trous, de droite à gauche.
        notches(from: [178.1, 143.4, 108.7], in: &path)
        for point in [CGPoint(x: 89.8, y: 216), CGPoint(x: 62, y: 126.3), CGPoint(x: -76.5, y: 126.3), CGPoint(x: -104.4, y: 216)] {
            path.addLine(to: point)
        }
        notches(from: [-123.3, -158, -192.7], in: &path)
        path.addLine(to: CGPoint(x: -210.8, y: 216))
        path.closeSubpath()
        path.addLines([CGPoint(x: -7.3, y: -118), CGPoint(x: -52, y: 24.5), CGPoint(x: 37.3, y: 24.5)])
        path.closeSubpath()
        for index in 0..<9 {
            path.addEllipse(in: CGRect(x: -155.6 + 34.7 * CGFloat(index), y: 65.5, width: 19, height: 19))
        }
        let scale = min(rect.width, rect.height) / 1024
        return path.applying(
            CGAffineTransform(translationX: rect.minX, y: rect.minY)
                .scaledBy(x: scale * 1.306122, y: scale * 1.306122)
                .translatedBy(x: x, y: y)
                .rotated(by: angle * .pi / 180)
        )
    }

    private func notches(from centers: [CGFloat], in path: inout Path) {
        for center in centers {
            path.addLine(to: CGPoint(x: center + 10.5, y: 216))
            path.addArc(center: CGPoint(x: center, y: 216), radius: 10.5, startAngle: .zero, endAngle: .degrees(180), clockwise: true)
        }
    }
}

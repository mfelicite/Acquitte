import AcquitteDesign
import PencilKit
import SwiftUI

/// Zone de signature au doigt (PencilKit). Encre bleue sur papier blanc, dans les deux thèmes :
/// la signature est faite pour être posée sur un document.
struct SignatureCanvas: UIViewRepresentable {
    @Binding var drawing: PKDrawing

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = SigningCanvas()
        canvas.drawingPolicy = .anyInput
        canvas.tool = PKInkingTool(.pen, color: UIColor(Color.sheetPen), width: 3)
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        // Sans cela, PencilKit inverse l'encre en mode sombre.
        canvas.overrideUserInterfaceStyle = .light
        canvas.isScrollEnabled = false
        canvas.delegate = context.coordinator
        // Un seul élément pour VoiceOver, qui laisse signer au doigt sans quitter VoiceOver.
        canvas.isAccessibilityElement = true
        canvas.accessibilityTraits = .allowsDirectInteraction
        canvas.accessibilityLabel = String(localized: "Zone de signature")
        canvas.accessibilityHint = String(localized: "Signez avec le doigt.")
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        guard canvas.drawing != drawing else { return }
        // PencilKit annonce aussi ce changement-là : le renvoyer à SwiftUI modifierait l'état pendant l'affichage.
        context.coordinator.isUpdating = true
        canvas.drawing = drawing
        context.coordinator.isUpdating = false
    }

    func makeCoordinator() -> Coordinator { Coordinator(drawing: $drawing) }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        private let drawing: Binding<PKDrawing>
        var isUpdating = false

        init(drawing: Binding<PKDrawing>) {
            self.drawing = drawing
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            if !isUpdating { drawing.wrappedValue = canvasView.drawing }
        }
    }
}

/// Dans une page qui défile, le doigt posé dans le cadre signe : il ne fait pas défiler la page.
private final class SigningCanvas: PKCanvasView {
    override func didMoveToWindow() {
        super.didMoveToWindow()
        var ancestor = superview
        while let view = ancestor {
            if let scrollView = view as? UIScrollView {
                scrollView.panGestureRecognizer.require(toFail: drawingGestureRecognizer)
                return
            }
            ancestor = view.superview
        }
    }
}

extension PKDrawing {
    /// Le tracé seul, avec une petite marge, en PNG transparent. `nil` s'il est vide.
    func signaturePNG(scale: CGFloat) -> Data? {
        let bounds = bounds.insetBy(dx: -8, dy: -8)
        guard !strokes.isEmpty, !bounds.isEmpty else { return nil }
        var image = UIImage()
        // Rendu en apparence claire, pour garder la couleur de l'encre.
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            image = self.image(from: bounds, scale: max(scale, 3))
        }
        return image.pngData()
    }
}

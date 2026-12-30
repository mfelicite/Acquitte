import SwiftUI
import Testing
@testable import AcquitteDesign

/// Le système ajoute ses marges autour du libellé : elles sont retirées, et ces tailles le vérifient.
@MainActor
@Suite("Taille des boutons")
struct ButtonSizeTests {
    private func size(_ view: some View) -> CGSize {
        UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 361, height: 800))
    }

    @Test("Ronds : 44 et 62 points", arguments: [44, 62])
    func round(diameter: CGFloat) {
        #expect(size(Button("Réglages", systemImage: "plus") {}.buttonStyle(RoundButtonStyle(diameter: diameter))) == CGSize(width: diameter, height: diameter))
    }

    @Test("Large : toute la largeur, 50 points de haut")
    func wide() {
        #expect(size(Button("Loyer reçu") {}.buttonStyle(FilledButtonStyle())) == CGSize(width: 361, height: 50))
        #expect(size(Button("Imprimer") {}.buttonStyle(SoftButtonStyle())) == CGSize(width: 361, height: 50))
    }
}

import SwiftUI

extension View {
    /// Le bouton « Annuler » d'une feuille. S'il y a des modifications, il demande confirmation,
    /// et le geste de fermeture est bloqué : une saisie ne se perd jamais par accident.
    func sheetCancellation(hasChanges: Bool) -> some View {
        modifier(SheetCancellation(hasChanges: hasChanges))
    }

    /// L'enregistrement a échoué : la saisie reste à l'écran.
    func saveFailureAlert(isPresented: Binding<Bool>) -> some View {
        alert("Enregistrement impossible", isPresented: isPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Votre saisie est toujours à l’écran. Vérifiez l’espace libre de votre iPhone, puis réessayez.")
        }
    }
}

private struct SheetCancellation: ViewModifier {
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirming = false
    let hasChanges: Bool

    func body(content: Content) -> some View {
        content
            .interactiveDismissDisabled(hasChanges)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        if hasChanges { isConfirming = true } else { dismiss() }
                    }
                    .confirmationDialog("Abandonner votre saisie ?", isPresented: $isConfirming, titleVisibility: .visible) {
                        Button("Abandonner", role: .destructive) { dismiss() }
                        Button("Continuer la saisie", role: .cancel) {}
                    }
                }
            }
    }
}

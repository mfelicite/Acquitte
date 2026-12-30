import AcquitteDesign
import PencilKit
import SwiftUI

/// Dessiner sa signature, une fois. Le tracé en cours est le seul état de l'écran.
struct SignatureView: View {
    let onSave: (Data) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale
    @State private var drawing = PKDrawing()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.m) {
                    Text("Signez une fois du doigt. Votre signature sera posée sur chaque document.")
                        .foregroundStyle(Color.graphite)
                    pad
                    Button { drawing = PKDrawing() } label: {
                        Label("Recommencer", systemImage: "arrow.uturn.backward")
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(.rect)
                    }
                        .foregroundStyle(isEmpty ? Color.graphiteSoft : Color.ink)
                        .disabled(isEmpty)
                }
                .padding(Spacing.m)
            }
            .background(Color.paper)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button("Enregistrer", action: save)
                    .buttonStyle(FilledButtonStyle())
                    .disabled(isEmpty)
                    .padding(.horizontal, Spacing.m)
                    .padding(.vertical, Spacing.s)
                    .background(Color.paper)
                    .overlay(alignment: .top) { Color.rule.frame(height: 1) }
            }
            .navigationTitle("Signature")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
            }
        }
        // Un trait vers le bas ne doit pas fermer la feuille.
        .interactiveDismissDisabled()
    }

    private var isEmpty: Bool { drawing.strokes.isEmpty }

    private var pad: some View {
        SignatureCanvas(drawing: $drawing)
            .background {
                Color.sheet.overlay(alignment: .bottom) {
                    // La ligne où signer. Elle n'est pas dans l'image.
                    Color.sheetRule
                        .frame(height: 1)
                        .padding(.horizontal, Spacing.l)
                        .padding(.bottom, 80)
                }
            }
            .frame(height: 300)
            .clipShape(.rect(cornerRadius: Radius.field))
            .overlay { RoundedRectangle(cornerRadius: Radius.field).stroke(Color.edge).allowsHitTesting(false) }
    }

    private func save() {
        guard let png = drawing.signaturePNG(scale: displayScale) else { return }
        onSave(png)
        AccessibilityNotification.Announcement(String(localized: "Signature enregistrée")).post()
        dismiss()
    }
}

#Preview {
    SignatureView { _ in }
}

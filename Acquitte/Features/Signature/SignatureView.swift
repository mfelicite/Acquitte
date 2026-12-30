import AcquitteDesign
import PencilKit
import SwiftUI

/// Dessiner sa signature, une fois. Le tracé en cours est le seul état de l'écran.
struct SignatureView: View {
    let onSave: (Data) throws -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale
    @State private var drawing = PKDrawing()
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.m) {
                    Text("Signez une fois du doigt. Votre signature sera posée sur chaque document.")
                        .foregroundStyle(Color.graphite)
                    SignaturePad(drawing: $drawing, height: 300)
                }
                .padding(Spacing.m)
            }
            .background(Color.paper)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ActionBar {
                    Button("Enregistrer", action: save)
                        .buttonStyle(FilledButtonStyle())
                        .disabled(drawing.strokes.isEmpty)
                }
            }
            .navigationTitle("Signature")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }.barGlass()
                }
            }
        }
        // Un trait vers le bas ne doit pas fermer la feuille.
        .interactiveDismissDisabled()
        .saveFailureAlert(isPresented: $saveFailed)
    }

    private func save() {
        guard let png = drawing.signaturePNG(scale: displayScale) else { return }
        do {
            try onSave(png)
            AccessibilityNotification.Announcement(String(localized: "Signature enregistrée")).post()
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

/// La feuille blanche où signer, et de quoi recommencer.
struct SignaturePad: View {
    @Binding var drawing: PKDrawing
    let height: CGFloat

    var body: some View {
        let isEmpty = drawing.strokes.isEmpty
        VStack(alignment: .leading, spacing: Spacing.xs) {
            SignatureCanvas(drawing: $drawing)
                .background {
                    Color.sheet.overlay(alignment: .bottom) {
                        // La ligne où signer. Elle n'est pas dans l'image.
                        VStack(spacing: Spacing.s) {
                            Color.sheetRule.frame(height: 1)
                            Text("Signez au-dessus de la ligne")
                                .font(.footnote)
                                .foregroundStyle(Color.sheetSoft)
                                .opacity(isEmpty ? 1 : 0)
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, Spacing.l)
                        .padding(.bottom, Spacing.l)
                    }
                }
                .frame(height: height)
                .clipShape(.rect(cornerRadius: Radius.field))
                .overlay { RoundedRectangle(cornerRadius: Radius.field).stroke(Color.edge).allowsHitTesting(false) }
            Button { drawing = PKDrawing() } label: {
                Label("Recommencer", systemImage: "arrow.uturn.backward")
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .foregroundStyle(isEmpty ? Color.graphiteSoft : Color.ink)
            .disabled(isEmpty)
        }
    }
}

#Preview {
    SignatureView { _ in }
}

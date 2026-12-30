import AcquitteDesign
import SwiftUI

/// Le bas d'un écran : un filet, puis les boutons, toujours visibles.
struct ActionBar<Content: View>: View {
    var hasRule = true
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: Spacing.xs) { content }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
            .background(Color.paper)
            .overlay(alignment: .top) { if hasRule { Color.rule.frame(height: 1) } }
            // Au-delà, les boutons cacheraient l'écran.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// Envoyer, imprimer, partager. Sans l'accord du locataire, l'impression passe devant et l'e-mail attend.
struct DeliveryBar: View {
    var note: Text?
    var isResend = false
    /// `nil` tant que le document ne peut pas être créé.
    let document: OutgoingDocument?
    let model: DeliveryModel

    var body: some View {
        ActionBar {
            note?
                .font(.footnote)
                .foregroundStyle(Color.graphiteSoft)
                .multilineTextAlignment(.center)
            if document?.recipient != nil {
                emailButton
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.xs) { secondaryButtons }
                    VStack(spacing: Spacing.xs) { secondaryButtons }
                }
            } else {
                printButton.buttonStyle(FilledButtonStyle())
                emailButton.disabled(true)
            }
        }
        .disabled(document == nil || model.isPrinting)
    }

    private var emailButton: some View {
        Button(isResend ? "Renvoyer par e-mail" : "Envoyer par e-mail", systemImage: "envelope") {
            if let document { model.sendByEmail(document) }
        }
        .buttonStyle(FilledButtonStyle())
    }

    private var printButton: some View {
        Button("Imprimer", systemImage: "printer") {
            if let document { Task { await model.print(document) } }
        }
    }

    @ViewBuilder private var secondaryButtons: some View {
        printButton.buttonStyle(SoftButtonStyle())
        Button("Partager", systemImage: "square.and.arrow.up") {
            if let document { model.share(document) }
        }
        .buttonStyle(SoftButtonStyle())
    }
}

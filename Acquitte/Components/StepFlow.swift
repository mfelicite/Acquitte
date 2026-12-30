import AcquitteDesign
import SwiftUI

/// Une question par écran. Seule la question glisse : la progression et le bouton restent en place,
/// pour avancer sans déplacer le pouce.
struct StepFlow<Leading: View, Trailing: View, Content: View>: View {
    let step: Int
    let count: Int
    let title: LocalizedStringKey
    var isSoft = false
    let isReady: Bool
    let onNext: () -> Void
    /// À gauche : « Annuler » ou le retour.
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing
    @ViewBuilder let content: (Int) -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// La question à l'écran. Elle suit `step` un rendu plus tard : celle qui part connaît alors le sens du mouvement.
    @State private var shown: Int?
    @State private var movedForward = true
    @AccessibilityFocusState private var isDotsFocused: Bool

    var body: some View {
        let current = shown ?? step
        let isForward = step == current ? movedForward : step > current
        NavigationStack {
            ZStack {
                content(current)
                    .id(current)
                    .transition(reduceMotion ? .identity : .asymmetric(
                        insertion: .move(edge: isForward ? .trailing : .leading), removal: .move(edge: isForward ? .leading : .trailing)
                    ))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.paper)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ActionBar(hasRule: false) {
                    Group {
                        if isSoft {
                            Button(title, action: onNext).buttonStyle(SoftButtonStyle())
                        } else {
                            Button(title, action: onNext).buttonStyle(FilledButtonStyle())
                        }
                    }
                    .disabled(!isReady)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { leading }
                ToolbarItem(placement: .principal) {
                    StepDots(step: step, count: count)
                        .accessibilityLabel("Étape \(step + 1) sur \(count)")
                        .accessibilityFocused($isDotsFocused)
                }
                ToolbarItem(placement: .primaryAction) { trailing }
            }
        }
        .onAppear { shown = step }
        .onChange(of: step) { old, new in
            movedForward = new > old
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.48)) { shown = new }
            // VoiceOver repart de la progression, puis lit la nouvelle question.
            isDotsFocused = true
        }
    }
}

/// Le retour à la question précédente.
struct BackButton: View {
    let action: () -> Void

    var body: some View {
        Button("Retour", systemImage: "chevron.backward", action: action)
            .labelStyle(.iconOnly)
            .barGlass()
    }
}

/// Une question : son titre, pourquoi elle compte, puis les réponses.
struct StepForm<Content: View>: View {
    let title: LocalizedStringKey
    let reason: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        Form {
            Section {} header: {
                // En tête et non en ligne : une ligne serait coupée par l'arrondi du groupe.
                StepTitle(title: title, reason: reason)
                    .font(.body)
                    .textCase(nil)
                    .listRowInsets(EdgeInsets())
            }
            content
        }
        .acquitteForm()
        .listSectionSpacing(Spacing.l)
        .contentMargins(.top, Spacing.xs, for: .scrollContent)
        .scrollDismissesKeyboard(.interactively)
    }
}

struct StepTitle: View {
    let title: LocalizedStringKey
    let reason: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(.title.bold())
                .foregroundStyle(Color.graphite)
                .accessibilityAddTraits(.isHeader)
            Text(reason).foregroundStyle(Color.graphiteSoft)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

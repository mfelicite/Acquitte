import AcquitteCore
import AcquitteDesign
import PencilKit
import SwiftUI

/// La première ouverture. Une question par écran, et rien d'autre : ni notifications, ni achat.
struct OnboardingView: View {
    @Bindable var model: OnboardingModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @Environment(\.locale) private var locale
    @FocusState private var focus: LandlordProblem?
    @State private var drawing = PKDrawing()

    var body: some View {
        ZStack {
            if let step = model.step {
                questions(step).transition(reduceMotion ? .opacity : .move(edge: .trailing))
            } else {
                WelcomeView(onStart: model.next).transition(reduceMotion ? .opacity : .move(edge: .leading))
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.48), value: model.step == nil)
        .background(Color.paper)
        .saveFailureAlert(isPresented: $model.saveFailed)
    }

    private func questions(_ step: OnboardingModel.Step) -> some View {
        StepFlow(
            step: step.rawValue, count: OnboardingModel.Step.allCases.count,
            title: step == .signature ? "Terminer" : "Continuer",
            isSoft: step == .trial && !model.hasTried,
            isReady: step == .signature ? !drawing.strokes.isEmpty : model.isReady,
            onNext: step == .signature ? { model.finish(signature: drawing.signaturePNG(scale: displayScale)) } : model.next
        ) {
            BackButton(action: model.back)
        } trailing: {
            if step == .signature {
                Button("Plus tard") { model.finish(signature: nil) }.barGlass()
            }
        } content: { index in
            switch OnboardingModel.Step(rawValue: index) {
            case .trial: trial
            case .name: name
            case .address: address
            case .signature: signature
            case nil: EmptyView()
            }
        }
    }

    private var trial: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                StepTitle(
                    title: "Le loyer arrive ? Appuyez.",
                    reason: model.hasTried ? "La quittance est prête à envoyer. C’est tout." : "Essayez sur cet exemple."
                )
                RentCardView(
                    card: model.example, month: model.month.title(locale: locale), delay: .zero, paidNote: Text("Quittance prête"),
                    onReceive: model.tryReceiving, onOpen: { _ in }
                )
            }
            .padding(Spacing.m)
        }
    }

    private var name: some View {
        StepForm(title: "À quel nom louez-vous ?", reason: "Ce nom figurera sur chaque quittance.") {
            Section {
                LandlordKindChoice(kind: $model.identity.kind)
            }
            Section {
                LandlordNameRow(identity: $model.identity)
                    .submitLabel(.next)
                    .onSubmit(model.next)
            }
        }
    }

    private var address: some View {
        StepForm(title: "Quelle est votre adresse ?", reason: "Elle figurera sous votre nom.") {
            Section {
                TextRow(title: "Adresse", text: $model.identity.address.street, prompt: Text("Numéro et rue"))
                    .textContentType(.streetAddressLine1)
                    .focused($focus, equals: .missingStreet)
                    .submitLabel(.next)
                    .onSubmit { focus = .missingCity }
                TextRow(title: "Ville", text: $model.identity.address.city, prompt: Text("Code postal et ville"))
                    .focused($focus, equals: .missingCity)
                    .submitLabel(.next)
                    .onSubmit(model.next)
            }
            .autocorrectionDisabled()
        }
    }

    private var signature: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                StepTitle(title: "Signez une fois, du doigt.", reason: "Votre signature sera posée sur chaque document.")
                SignaturePad(drawing: $drawing, height: 240)
            }
            .padding(Spacing.m)
        }
    }
}

/// Le bleu de l'icône, sa feuille et ses deux copies, la promesse et un seul bouton.
private struct WelcomeView: View {
    let onStart: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = 40

    var body: some View {
        GeometryReader { proxy in
            // Le dessin est entouré de vide : il déborde, et rapetisse sur les petits écrans.
            let text: CGFloat = dynamicTypeSize.isAccessibilitySize ? 440 : 300
            let art = min(proxy.size.width * 1.2, max(proxy.size.height - text, 160) * 1.25)
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    CopiesArt()
                        .frame(width: art, height: art)
                        .frame(width: proxy.size.width, height: art * 0.78)
                        .padding(.horizontal, -Spacing.l)
                    Spacer(minLength: 0)
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        Text("Loyer reçu, quittance envoyée.")
                            .font(.system(size: titleSize, weight: .heavy))
                            .minimumScaleFactor(0.5)
                            .accessibilityAddTraits(.isHeader)
                        Text("Un appui quand le loyer arrive. La quittance de votre locataire est prête.")
                    }
                    .foregroundStyle(Color.sheet)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, Spacing.l)
                .padding(.bottom, Spacing.l)
                .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button("Commencer", action: onStart)
                .buttonStyle(FilledButtonStyle(.sheet, label: .cobalt))
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, Spacing.s)
                .background(Color.cobalt)
        }
        .background(Color.cobalt)
    }
}

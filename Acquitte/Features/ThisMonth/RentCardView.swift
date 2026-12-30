import AcquitteCore
import AcquitteDesign
import SwiftUI

/// La carte d'un loyer : la souche, les perforations, puis ce qu'il y a à faire.
/// Quand le loyer est payé, ses copies rose et jaune glissent de derrière elle.
struct RentCardView: View {
    let card: ThisMonthViewModel.RentCard
    let month: String
    /// Le temps que la feuille se referme, pour que le geste se voie.
    let delay: Duration
    /// Ce que dit une carte payée sans document.
    let paidNote: Text?
    let onReceive: () -> Void
    let onOpen: (IssuedReceipt) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var amountSize = 40
    /// Ce que montre la carte. Il suit `card` une fois la feuille refermée, pour que le geste se voie.
    @State private var shown: ThisMonthViewModel.RentCard.Status
    @State private var celebrations = 0

    init(
        card: ThisMonthViewModel.RentCard, month: String, delay: Duration = .milliseconds(400), paidNote: Text? = nil,
        onReceive: @escaping () -> Void, onOpen: @escaping (IssuedReceipt) -> Void
    ) {
        self.delay = delay
        self.paidNote = paidNote
        self.card = card
        self.month = month
        self.onReceive = onReceive
        self.onOpen = onOpen
        _shown = State(initialValue: card.status)
    }

    var body: some View {
        VStack(spacing: 0) {
            stub
            if shown != .nothingDue {
                Perforation()
                action.padding(Spacing.m)
            }
        }
        .foregroundStyle(Color.graphite)
        .rentCard(isFanned: isPaid)
        .sensoryFeedback(.success, trigger: celebrations)
        .task(id: card.status) { await follow() }
    }

    private var isPaid: Bool { if case .paid = shown { true } else { false } }

    private func follow() async {
        guard shown != card.status else { return }
        let wasPaid = isPaid
        try? await Task.sleep(for: delay)
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.25)) { shown = card.status }
        if isPaid && !wasPaid {
            celebrations += 1
            #if DEBUG
            DemoMode.current?.rentReceived()
            #endif
        }
    }

    // MARK: La souche

    private var stub: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.s) {
                    name.lineLimit(1)
                    Spacer(minLength: 0)
                    statusLabel
                }
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    name
                    statusLabel
                }
            }
            Text(verbatim: card.tenants).font(.subheadline).foregroundStyle(Color.graphiteSoft)
            if let amount = bigAmount {
                Text(verbatim: amount)
                    .font(.system(size: amountSize, weight: .semibold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                    .padding(.top, Spacing.m)
            }
            caption.font(.subheadline).foregroundStyle(Color.graphiteSoft)
            details
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
        .accessibilityElement(children: .combine)
    }

    private var name: some View {
        Text(verbatim: card.name).font(.headline)
    }

    private var bigAmount: String? {
        if case .partial(let remaining, _, _) = shown { remaining } else { card.amount }
    }

    private var caption: Text {
        if case .partial = shown { Text("Reste dû pour \(month.lowercased())") } else { Text(verbatim: month) }
    }

    @ViewBuilder private var statusLabel: some View {
        switch shown {
        case .nothingDue: Text("Aucun loyer ce mois-ci").font(.subheadline)
        case .pending: status(Text("En attente"), icon: "circle", color: .edge)
        case .partial: status(Text("Reçu en partie"), icon: "circle.lefthalf.filled", color: .graphite)
        case .paid: status(Text("Reçu").fontWeight(.semibold), icon: "checkmark.circle.fill", color: .graphite)
        }
    }

    private func status(_ text: Text, icon: String, color: Color) -> some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: icon).foregroundStyle(color).contentTransition(.symbolEffect(.replace)).accessibilityHidden(true)
            text
        }
        .font(.subheadline)
        .fixedSize()
    }

    @ViewBuilder private var details: some View {
        switch shown {
        case .partial(_, let received, let fraction):
            Capsule()
                .fill(Color.well)
                .frame(height: 8)
                .overlay {
                    GeometryReader { proxy in
                        Capsule().fill(Color.graphite).frame(width: proxy.size.width * fraction)
                    }
                }
                .padding(.top, Spacing.xs)
                .accessibilityHidden(true)
            Text("\(received) reçus sur \(card.amount ?? "")").font(.subheadline).monospacedDigit()
        case .paid(let advance?, _):
            Text("\(advance) reçus en trop, gardés en avance").font(.subheadline).padding(.top, Spacing.xs)
        case .paid, .pending, .nothingDue:
            EmptyView()
        }
    }

    // MARK: L'action

    @ViewBuilder private var action: some View {
        switch shown {
        case .pending:
            Button("Loyer reçu", action: onReceive).buttonStyle(FilledButtonStyle())
        case .partial:
            Button("Ajouter un versement", action: onReceive).buttonStyle(FilledButtonStyle())
        case .paid(_, let receipt?):
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.s) {
                    Text(verbatim: receipt.cardLine).font(.subheadline)
                    Spacer(minLength: 0)
                    openButton(receipt)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: receipt.cardLine).font(.subheadline)
                    openButton(receipt)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .paid:
            paidNote?.font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
        case .nothingDue:
            EmptyView()
        }
    }

    private func openButton(_ receipt: IssuedReceipt) -> some View {
        Button { onOpen(receipt) } label: {
            Text("Ouvrir").font(.headline).frame(minWidth: 44, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.ink)
        .accessibilityLabel("Ouvrir le document")
    }
}

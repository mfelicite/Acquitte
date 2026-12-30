import AcquitteData
import AcquitteDesign
import SwiftUI

/// L'accueil : une carte par logement, ou l'invitation à ajouter le premier.
struct ThisMonthView: View {
    @Bindable var model: ThisMonthViewModel

    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let cards = model.cards
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                header
                if cards.isEmpty {
                    invitation
                } else {
                    ForEach(cards) { card in
                        RentCardView(card: card, month: model.title(locale: locale))
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.xs)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
            .animation(.smooth(duration: 0.42), value: cards)
        }
        // Le contenu qui défile ne passe pas sous l'heure.
        .safeAreaInset(edge: .top, spacing: 0) { Color.paper.frame(height: 0) }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !cards.isEmpty { addButton }
        }
        .background(Color.paper)
        .sheet(item: $model.homeForm) { HomeFormView(model: $0) }
        .sheet(item: $model.settings) { SettingsView(model: $0) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.refresh() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            HStack(spacing: Spacing.s) {
                Text("Ce mois-ci")
                    .font(.largeTitle.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Color.graphite)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button("Réglages", systemImage: "slider.horizontal.3") { model.openSettings() }
                    .buttonStyle(RoundButtonStyle())
            }
            Text(model.title(locale: locale))
                .foregroundStyle(Color.graphiteSoft)
        }
    }

    private var invitation: some View {
        BrightPanel(.brightYellow) {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text("Ajoutez votre logement une fois. Ensuite, chaque quittance prend dix secondes.")
                    .font(.title2.bold())
                Button("Ajouter mon logement", systemImage: "plus") { model.addHome() }
                    .buttonStyle(FilledButtonStyle(.cobalt))
            }
        }
    }

    private var addButton: some View {
        Button("Ajouter un logement", systemImage: "plus") { model.addHome() }
            .buttonStyle(RoundButtonStyle(diameter: 62))
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal, Spacing.m)
            .padding(.top, Spacing.l)
            .padding(.bottom, Spacing.xs)
            .background {
                LinearGradient(colors: [.paper.opacity(0), .paper], startPoint: .top, endPoint: .center)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
    }
}

/// La souche d'un loyer : le logement, le locataire et la somme attendue.
private struct RentCardView: View {
    let card: ThisMonthViewModel.RentCard
    let month: String

    @ScaledMetric(relativeTo: .largeTitle) private var amountSize = 40

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.s) {
                    name.lineLimit(1)
                    Spacer(minLength: 0)
                    status
                }
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    name
                    status
                }
            }
            Text(verbatim: card.tenants)
                .font(.subheadline)
                .foregroundStyle(Color.graphiteSoft)
            if let amount = card.amount {
                Text(verbatim: amount)
                    .font(.system(size: amountSize, weight: .semibold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(.top, Spacing.m)
            }
            Text(verbatim: month)
                .font(.subheadline)
                .foregroundStyle(Color.graphiteSoft)
        }
        .foregroundStyle(Color.graphite)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
        .background(Color.card, in: .rect(cornerRadius: Radius.card))
        .overlay { RoundedRectangle(cornerRadius: Radius.card).stroke(Color.rule) }
        .accessibilityElement(children: .combine)
    }

    private var name: some View {
        Text(verbatim: card.name).font(.headline)
    }

    @ViewBuilder private var status: some View {
        if card.amount == nil {
            Text("Aucun loyer ce mois-ci").font(.subheadline)
        } else {
            HStack(spacing: Spacing.xs) {
                Circle().stroke(Color.edge, lineWidth: 2).frame(width: 14, height: 14)
                Text("En attente").font(.subheadline)
            }
        }
    }
}

#Preview {
    if let store = try? RentalStore(.memory) {
        ThisMonthView(model: ThisMonthViewModel(store: store))
    }
}

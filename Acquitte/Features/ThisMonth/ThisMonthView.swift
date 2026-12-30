import AcquitteDesign
import SwiftUI

/// L'accueil : une carte par logement, ou l'invitation à ajouter le premier.
struct ThisMonthView: View {
    @Bindable var model: ThisMonthViewModel
    let onSettings: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let cards = model.cards
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                ScreenHeader(title: "Ce mois-ci", subtitle: subtitle, onSettings: onSettings)
                if cards.isEmpty {
                    invitation
                } else {
                    ForEach(cards) { card in
                        RentCardView(card: card, month: model.title(locale: locale)) {
                            model.receiveRent(card.id)
                        } onOpen: {
                            model.open($0)
                        }
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.xs)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
            .animation(.smooth(duration: 0.42), value: cards.map(\.id))
        }
        // Le contenu qui défile ne passe pas sous l'heure.
        .safeAreaInset(edge: .top, spacing: 0) { Color.paper.frame(height: 0) }
        .background(Color.paper)
        .sheet(item: $model.homeForm) { HomeFormView(model: $0) }
        .sheet(item: $model.issue) { IssueView(model: $0) }
        .sheet(item: $model.document) { DocumentView(model: $0) }
    }

    /// « Janvier 2027 », puis « 1 loyer sur 2 reçu » dès le premier.
    private var subtitle: Text {
        let month = model.title(locale: locale)
        let progress = model.progress
        return switch progress.paid {
        case 0: Text(verbatim: month)
        case 1: Text("\(month), 1 loyer sur \(progress.due) reçu")
        default: Text("\(month), \(progress.paid) loyers sur \(progress.due) reçus")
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
}

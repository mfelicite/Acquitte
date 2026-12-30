import AcquitteCore
import AcquitteDesign
import SwiftUI

/// L'accueil : une carte par logement, ou l'invitation à ajouter le premier.
struct ThisMonthView: View {
    @Bindable var model: ThisMonthViewModel
    let onSettings: () -> Void
    let onHomeFormClosed: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let cards = model.cards
        let lateRents = model.lateRents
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
                    if !lateRents.isEmpty { late(lateRents) }
                }
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.xs)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
            .animation(.smooth(duration: 0.42), value: cards.map(\.id))
            .animation(.smooth(duration: 0.42), value: lateRents.map(\.id))
        }
        .hidesContentUnderClock()
        .background(Color.paper)
        // Un loyer en retard payé quitte la liste.
        .sensoryFeedback(.success, trigger: lateRents.count) { old, new in new < old }
        .sheet(item: $model.newHome, onDismiss: onHomeFormClosed) { NewHomeView(model: $0) }
        .sheet(isPresented: $model.isSigning, onDismiss: model.signatureClosed) { SignatureView(onSave: model.saveSignature) }
        .sheet(item: $model.issue) { IssueView(model: $0) }
        .sheet(item: $model.document) { DocumentView(model: $0) }
        .sheet(item: $model.offer, onDismiss: model.offerClosed) { OfferView(model: $0) }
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

    private func late(_ rents: [ThisMonthViewModel.LateRent]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Mois précédents")
                .font(.headline)
                .foregroundStyle(Color.graphite)
                .padding(.horizontal, Spacing.m)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(rents) { rent in
                    if rent.id != rents.first?.id { Divider().overlay(Color.rule).padding(.leading, Spacing.m) }
                    LateRentRow(rent: rent, month: model.title(of: rent.id.period, locale: locale)) {
                        model.receiveRent(rent.id.homeID, for: rent.id.period)
                    }
                }
            }
            .groupSurface()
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

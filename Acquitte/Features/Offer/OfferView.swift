import AcquitteCore
import AcquitteDesign
import StoreKit
import SwiftUI

/// L'écran d'achat : par an ou une fois. Ou ce qui a déjà été acheté.
struct OfferView: View {
    @Bindable var model: OfferViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var isManaging = false
    @State private var isReadingPrivacy = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    if let plan = model.plan { bought(plan) } else { proposal }
                }
                .padding(.horizontal, Spacing.m)
                .padding(.vertical, Spacing.xs)
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
            .background(Color.paper)
            .navigationTitle("Acquitté")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { model.plan == nil ? Text("Plus tard") : Text("Fermer") }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if model.plan == nil { footer }
            }
            .navigationDestination(isPresented: $isReadingPrivacy) { PrivacyView() }
        }
        .task { await model.load() }
        .manageSubscriptionsSheet(isPresented: $isManaging)
        .alert(alertTitle, isPresented: Binding { model.message != nil } set: { if !$0 { model.message = nil } }) {
            Button("OK", role: .cancel) {}
        } message: {
            alertMessage
        }
    }

    // MARK: Avant l'achat

    @ViewBuilder private var proposal: some View {
        BrightPanel(.brightPink) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                headline.font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text("Continuez avec des documents et des logements illimités, et le récapitulatif annuel.")
            }
        }
        switch model.offers {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, minHeight: 120)
        case .unavailable:
            VStack(spacing: Spacing.s) {
                Text("Les prix ne s’affichent pas. Vérifiez votre connexion, puis réessayez.")
                    .foregroundStyle(Color.graphite)
                Button("Réessayer") { Task { await model.load() } }.buttonStyle(SoftButtonStyle())
            }
        case .ready(let offers):
            VStack(spacing: Spacing.s) {
                ForEach(offers) { offer in
                    PlanCard(offer: offer, isSelected: offer.plan == model.selection) { model.selection = offer.plan }
                }
            }
        }
        Text("L’abonnement dure un an et se renouvelle automatiquement, sauf résiliation dans les réglages de votre compte Apple. Votre historique reste lisible sans payer.")
            .font(.footnote)
            .foregroundStyle(Color.graphiteSoft)
        // En très grands caractères, le bouton d'achat reste seul en bas : les prix gardent leur place.
        if typeSize.isAccessibilitySize {
            VStack(spacing: 0) { otherActions }.multilineTextAlignment(.center)
        }
    }

    private var headline: Text {
        switch model.freeDocumentsLeft {
        case 0: Text("Vos \(FreeAllowance.documents) documents gratuits sont utilisés")
        case 1: Text("Il vous reste 1 document gratuit")
        default: Text("Il vous reste \(model.freeDocumentsLeft) documents gratuits")
        }
    }

    private var footer: some View {
        ActionBar {
            Button { Task { await model.buy() } } label: {
                switch model.selectedOffer {
                case let offer? where offer.plan == .yearly: Text("S’abonner pour \(offer.price) par an")
                case let offer?: Text("Acheter pour \(offer.price)")
                case nil: Text("Acheter")
                }
            }
            .buttonStyle(FilledButtonStyle())
            .disabled(model.selectedOffer == nil || model.isWorking)
            if !typeSize.isAccessibilitySize { otherActions }
        }
    }

    @ViewBuilder private var otherActions: some View {
        Button { Task { await model.restore() } } label: {
            Text("Restaurer mes achats").font(.headline).frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.ink)
        .disabled(model.isWorking)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.l) { links }
            VStack(spacing: 0) { links }
        }
        .font(.footnote)
        .buttonStyle(.plain)
        .foregroundStyle(Color.ink)
    }

    @ViewBuilder private var links: some View {
        if let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
            Link(destination: terms) { Text("Conditions d’utilisation").frame(minHeight: 44).contentShape(.rect) }
        }
        Button { isReadingPrivacy = true } label: { Text("Confidentialité").frame(minHeight: 44).contentShape(.rect) }
    }

    // MARK: Après l'achat

    @ViewBuilder private func bought(_ plan: Plan) -> some View {
        BrightPanel(.brightPink) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                switch plan {
                case .yearly: Text("Votre abonnement est actif").font(.title2.bold())
                case .lifetime: Text("Acquitté est à vous").font(.title2.bold())
                }
                Text("Vos documents et vos logements sont illimités, et le récapitulatif annuel est inclus.")
            }
        }
        if plan == .yearly {
            Button("Gérer mon abonnement") { isManaging = true }.buttonStyle(SoftButtonStyle())
        }
    }

    // MARK: Messages

    private var alertTitle: Text {
        switch model.message {
        case .pending: Text("Votre achat attend une autorisation")
        case .purchaseFailed: Text("L’achat n’a pas abouti")
        case .nothingToRestore: Text("Aucun achat à restaurer")
        case .restoreFailed: Text("La restauration n’a pas abouti")
        case nil: Text(verbatim: "")
        }
    }

    private var alertMessage: Text {
        switch model.message {
        case .pending: Text("Il se débloquera tout seul dès qu’elle sera donnée.")
        case .purchaseFailed, .restoreFailed: Text("Vérifiez votre connexion, puis réessayez.")
        case .nothingToRestore: Text("Ce compte Apple n’a pas d’achat Acquitté en cours.")
        case nil: Text(verbatim: "")
        }
    }
}

/// Une offre à choisir.
private struct PlanCard: View {
    let offer: Offer
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .top, spacing: Spacing.s) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.action : Color.edge)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    title.font(.headline).foregroundStyle(Color.graphite)
                    detail.font(.subheadline).foregroundStyle(Color.graphiteSoft)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(Spacing.m)
            .background(Color.card, in: .rect(cornerRadius: Radius.card))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card)
                    .strokeBorder(isSelected ? Color.action : Color.edge, lineWidth: isSelected ? 2 : 1)
            }
            .contentShape(.rect(cornerRadius: Radius.card))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var title: Text {
        switch offer.plan {
        case .yearly: Text("\(offer.price) par an")
        case .lifetime: Text("\(offer.price) une fois")
        }
    }

    private var detail: Text {
        switch offer.plan {
        case .yearly: Text("Renouvelé chaque année, résiliable à tout moment.")
        case .lifetime: Text("À vous pour toujours, sans abonnement.")
        }
    }
}

/// Ce que l'app fait des données : rien d'autre que les garder sur l'iPhone et dans l'iCloud de la personne.
struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Vos données restent chez vous").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text("Acquitté n’a ni serveur, ni compte, ni outil de suivi. Vos logements, vos locataires, vos documents et votre signature sont enregistrés sur cet iPhone.")
                Text("Si iCloud est activé pour Acquitté, une copie est gardée dans votre espace iCloud privé, pour vos autres iPhone. Nous n’y avons pas accès.")
                Text("Un document ne quitte l’iPhone que lorsque vous l’envoyez, l’imprimez ou le partagez.")
                Text("Les achats passent par l’App Store. Acquitté sait seulement si un achat est en cours.")
            }
            .foregroundStyle(Color.graphite)
            .padding(Spacing.m)
            .frame(maxWidth: 600, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color.paper)
        .navigationTitle("Confidentialité")
        .navigationBarTitleDisplayMode(.inline)
    }
}

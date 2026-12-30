import AcquitteDesign
import SwiftUI

/// L'accueil : une carte par logement, ou l'invitation à ajouter le premier.
struct ThisMonthView: View {
    let model: ThisMonthViewModel

    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Text(model.title(locale: locale))
                        .font(.body)
                        .foregroundStyle(Color.graphiteSoft)
                    BrightPanel(.brightYellow) {
                        Text("Ajoutez votre logement une fois. Ensuite, chaque quittance prend dix secondes.")
                            .font(.title2.bold())
                    }
                }
                .padding(.horizontal, Spacing.m)
                .padding(.bottom, Spacing.l)
            }
            .background(Color.paper)
            .navigationTitle("Ce mois-ci")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.refresh() }
        }
    }
}

#Preview {
    ThisMonthView(model: ThisMonthViewModel())
}

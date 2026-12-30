import AcquitteDesign
import SwiftUI

@main
struct AcquitteApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .tint(.ink)
        }
    }
}

private struct RootView: View {
    let model: AppModel

    var body: some View {
        switch model.state {
        case .opening:
            Color.paper
                .ignoresSafeArea()
                .onAppear { model.open() }
        case .ready(let thisMonth):
            ThisMonthView(model: thisMonth)
        case .failed:
            ContentUnavailableView {
                Label("Vos données ne s’ouvrent pas", systemImage: "lock.iphone")
            } description: {
                Text("Elles sont toujours sur votre iPhone. Déverrouillez-le, puis réessayez.")
            } actions: {
                Button("Réessayer") { model.open() }
                    .buttonStyle(FilledButtonStyle())
            }
            .background(Color.paper)
        }
    }
}

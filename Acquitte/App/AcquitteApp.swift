import AcquitteDesign
import SwiftUI

@main
struct AcquitteApp: App {
    /// Reçoit les réponses aux rappels, même quand elles lancent l'app.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = Self.makeModel()

    private static func makeModel() -> AppModel {
        #if DEBUG
        if let demo = DemoMode.current { return demo.makeAppModel() }
        #endif
        return AppModel()
    }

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
        content
            .onAppear {
                model.curtain.start()
                #if DEBUG
                DemoMode.current?.showStopwatch()
                #endif
            }
            .task { await model.entitlements.start() }
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .opening:
            Color.paper
                .ignoresSafeArea()
                .onAppear { model.open() }
        case .ready(let main):
            MainView(model: main)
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

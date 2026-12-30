import AcquitteDesign
import SwiftUI

@main
struct AcquitteApp: App {
    /// Reçoit les réponses aux rappels, même quand elles lancent l'app.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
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

    @Environment(\.scenePhase) private var scenePhase
    @State private var lockWindow = LockWindow()

    var body: some View {
        content
            .task { await model.entitlements.start() }
            .onChange(of: model.lock.isLocked, initial: true) { _, isLocked in
                if isLocked { lockWindow.show(model.lock) } else { lockWindow.hide() }
            }
            .onChange(of: scenePhase, initial: true) { _, phase in
                switch phase {
                case .background: model.lock.lock()
                case .active: Task { await model.lock.appear() }
                default: break
                }
            }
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

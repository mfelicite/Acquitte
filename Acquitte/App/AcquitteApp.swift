import AcquitteData
import AcquitteDesign
import SwiftUI

@main
struct AcquitteApp: App {
    /// Reçoit les réponses aux rappels, même quand elles lancent l'app.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = Self.makeModel()

    private static func makeModel() -> AppModel {
        #if DEBUG
        if let model = DemoMode.makeAppModel() { return model }
        SyncLog.start()
        if ProcessInfo.processInfo.arguments.contains("-cloudkit-schema") {
            do {
                try CloudKitSchema.initialize()
                print("Schéma CloudKit de développement créé.")
            } catch {
                print("Schéma CloudKit non créé : \(error)")
            }
        }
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
        ZStack { content }
            .animation(.smooth(duration: 0.48), value: model.isWelcoming)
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
        case .welcoming(let onboarding):
            OnboardingView(model: onboarding)
                .onChange(of: onboarding.isAlreadyKnown) { onboarding.skip() }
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

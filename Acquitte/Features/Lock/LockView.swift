import AcquitteDesign
import SwiftUI
import UIKit

/// Ce que l'on voit quand l'app est verrouillée. Dans le sélecteur d'apps, le cadenas seul.
struct LockView: View {
    let lock: AppLock
    let onUnlocked: () -> Void

    var body: some View {
        VStack(spacing: Spacing.m) {
            Spacer()
            Image(systemName: "lock.fill")
                .font(.largeTitle)
                .foregroundStyle(Color.ink)
                .accessibilityHidden(true)
            if lock.isLocked {
                Text("Acquitté est verrouillé").font(.title2.bold()).foregroundStyle(Color.graphite)
                if let problem = lock.problem { FormProblem(problem.text) }
            }
            Spacer()
            if lock.isLocked { button }
        }
        .multilineTextAlignment(.center)
        .padding(Spacing.l)
        .frame(maxWidth: 600)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.paper)
        .onChange(of: lock.isLocked) { _, isLocked in
            if !isLocked { onUnlocked() }
        }
    }

    private var button: some View {
        Button { Task { await lock.unlock() } } label: {
            switch lock.method {
            case .faceID: Text("Ouvrir avec Face ID")
            case .touchID: Text("Ouvrir avec Touch ID")
            case .passcode: Text("Ouvrir avec le code")
            }
        }
        .buttonStyle(FilledButtonStyle())
        .disabled(lock.isAuthenticating)
    }
}

extension AppLock.Problem {
    var text: Text {
        switch self {
        case .failed: Text("La vérification n’a pas abouti. Réessayez.")
        case .noPasscode: Text("Définissez d’abord un code dans les réglages de votre iPhone.")
        }
    }
}

/// Couvre l'app dès qu'elle n'est plus active, et la verrouille dès qu'elle quitte l'écran.
/// La fenêtre passe au-dessus de tout, feuilles ouvertes comprises.
/// Les annonces d'UIKit arrivent avant qu'iOS ne prenne l'image du sélecteur d'apps, contrairement à `scenePhase`.
final class LockCurtain {
    private let lock: AppLock
    private var window: UIWindow?
    private var observers: [any NSObjectProtocol] = []

    init(lock: AppLock) {
        self.lock = lock
    }

    /// À l'ouverture de l'app.
    func start() {
        guard observers.isEmpty else { return }
        observe(UIScene.willDeactivateNotification) { curtain in
            // Face ID aussi rend l'app inactive : il se présente devant l'écran qui l'a demandé.
            if !curtain.lock.isAuthenticating { curtain.update(isActive: false) }
        }
        observe(UIScene.didEnterBackgroundNotification) { curtain in
            curtain.lock.lock()
            curtain.update(isActive: false)
        }
        observe(UIScene.didActivateNotification) { curtain in
            curtain.update()
            curtain.prompt()
        }
        update()
        if UIApplication.shared.applicationState == .active { prompt() }
    }

    private func observe(_ name: Notification.Name, _ action: @escaping @MainActor (LockCurtain) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                if let self { action(self) }
            }
        })
    }

    private func prompt() {
        Task { await lock.appear() }
    }

    private func update(isActive: Bool = true) {
        if !lock.isLocked && (isActive || !lock.isEnabled) {
            window?.isHidden = true
            window = nil
        } else if window == nil, let scene = UIApplication.shared.connectedScenes.lazy.compactMap({ $0 as? UIWindowScene }).first {
            let window = UIWindow(windowScene: scene)
            window.windowLevel = .alert + 1
            window.rootViewController = UIHostingController(rootView: LockView(lock: lock) { [weak self] in self?.update() }.tint(.ink))
            // Prend aussi la main sur le clavier.
            window.makeKeyAndVisible()
            self.window = window
        }
    }
}

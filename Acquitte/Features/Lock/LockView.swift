import AcquitteDesign
import SwiftUI
import UIKit

/// Ce que l'on voit quand l'app est verrouillée.
struct LockView: View {
    let lock: AppLock

    var body: some View {
        VStack(spacing: Spacing.m) {
            Spacer()
            Image(systemName: "lock.fill")
                .font(.largeTitle)
                .foregroundStyle(Color.ink)
                .accessibilityHidden(true)
            Text("Acquitte est verrouillé").font(.title2.bold()).foregroundStyle(Color.graphite)
            if let problem = lock.problem { FormProblem(problem.text) }
            Spacer()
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
        .multilineTextAlignment(.center)
        .padding(Spacing.l)
        .frame(maxWidth: 600)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.paper)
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

/// Une fenêtre au-dessus de tout, feuilles ouvertes comprises.
final class LockWindow {
    private var window: UIWindow?

    func show(_ lock: AppLock) {
        guard window == nil, let scene = UIApplication.shared.connectedScenes.lazy.compactMap({ $0 as? UIWindowScene }).first else { return }
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert + 1
        window.rootViewController = UIHostingController(rootView: LockView(lock: lock).tint(.ink))
        // Prend aussi la main sur le clavier.
        window.makeKeyAndVisible()
        self.window = window
    }

    func hide() {
        window?.isHidden = true
        window = nil
    }
}

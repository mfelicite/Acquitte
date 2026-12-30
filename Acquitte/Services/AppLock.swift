import Foundation
import LocalAuthentication
import Observation

/// Ce que l'app demande à Face ID. Remplacé par des réponses choisies dans les tests.
struct AuthenticationServices {
    enum Method {
        case faceID
        case touchID
        case passcode
    }

    enum Outcome {
        case success
        case cancelled
        case failed
        /// L'iPhone n'a pas de code.
        case unavailable
    }

    var method: () -> Method
    var authenticate: (_ reason: String) async -> Outcome

    static let system = AuthenticationServices(
        method: {
            let context = LAContext()
            guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return .passcode }
            return switch context.biometryType {
            case .faceID: .faceID
            case .touchID: .touchID
            default: .passcode
            }
        },
        authenticate: { reason in
            do {
                // Avec le code de l'iPhone en secours.
                return try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) ? .success : .failed
            } catch let error as LAError {
                return switch error.code {
                case .userCancel, .appCancel, .systemCancel: .cancelled
                case .passcodeNotSet: .unavailable
                default: .failed
                }
            } catch {
                return .failed
            }
        }
    )
}

/// Le verrouillage de l'app, propre à l'appareil et éteint par défaut.
@Observable
final class AppLock {
    enum Problem {
        case failed
        case noPasscode
    }

    private static let enabledKey = "lockEnabled"

    private(set) var isEnabled: Bool
    /// Rien de l'app ne se voit tant que c'est vrai.
    private(set) var isLocked: Bool
    var problem: Problem?
    private(set) var isAuthenticating = false

    @ObservationIgnored private var shouldPrompt: Bool
    @ObservationIgnored private let system: AuthenticationServices
    @ObservationIgnored private let defaults: UserDefaults

    init(system: AuthenticationServices = .system, defaults: UserDefaults = .standard) {
        self.system = system
        self.defaults = defaults
        let enabled = defaults.bool(forKey: Self.enabledKey)
        isEnabled = enabled
        isLocked = enabled
        shouldPrompt = enabled
    }

    var method: AuthenticationServices.Method { system.method() }

    /// L'app quitte l'écran.
    func lock() {
        guard isEnabled else { return }
        isLocked = true
        shouldPrompt = true
    }

    /// L'app revient à l'écran : Face ID se présente une fois. Ensuite, c'est le bouton qui le demande.
    func appear() async {
        guard shouldPrompt else { return }
        shouldPrompt = false
        await unlock()
    }

    func unlock() async {
        guard isLocked, !isAuthenticating else { return }
        if await authenticate(String(localized: "Ouvrir Acquitte")) { isLocked = false }
    }

    /// Allumer ou éteindre le verrouillage demande de prouver que c'est bien vous.
    func setEnabled(_ enabled: Bool) async {
        guard enabled != isEnabled, !isAuthenticating else { return }
        let reason = enabled ? String(localized: "Verrouiller Acquitte") : String(localized: "Ne plus verrouiller Acquitte")
        guard await authenticate(reason) else { return }
        isEnabled = enabled
        defaults.set(enabled, forKey: Self.enabledKey)
    }

    private func authenticate(_ reason: String) async -> Bool {
        problem = nil
        isAuthenticating = true
        defer { isAuthenticating = false }
        switch await system.authenticate(reason) {
        case .success: return true
        case .cancelled: return false
        case .failed: problem = .failed
        case .unavailable: problem = .noPasscode
        }
        return false
    }
}

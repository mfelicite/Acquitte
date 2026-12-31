#if DEBUG
import AcquitteCore
import AcquitteData
import SwiftUI
import UIKit

/// Le mode tournage (argument `-demo`, jamais dans l'app publiée) : deux logements fictifs en mémoire
/// et un chronomètre. Il part à l'ouverture et s'arrête quand les copies glissent.
/// Les vraies données, les rappels et le verrouillage de l'iPhone ne sont pas touchés.
@Observable
final class DemoMode {
    /// `nil` hors tournage.
    static let current = ProcessInfo.processInfo.arguments.contains("-demo") ? DemoMode() : nil

    let startedAt = Date.now
    private(set) var stoppedAt: Date?
    @ObservationIgnored private var window: UIWindow?

    /// Le premier loyer est reçu.
    func rentReceived() {
        if stoppedAt == nil { stoppedAt = .now }
    }

    /// L'app en mémoire : pleine pour le tournage, vide (argument `-empty`) pour le test du parcours complet.
    static func makeAppModel() -> AppModel? {
        if ProcessInfo.processInfo.arguments.contains("-captures") { return StoreCaptures.makeAppModel() }
        let isEmpty = ProcessInfo.processInfo.arguments.contains("-empty")
        guard current != nil || isEmpty else { return nil }
        let defaults = UserDefaults(suiteName: "demo") ?? .standard
        defaults.removePersistentDomain(forName: "demo")
        return AppModel(
            lock: AppLock(defaults: defaults), reminders: Reminders(system: .silent, defaults: defaults),
            widget: WidgetUpdates { _ in }, makeStore: { isEmpty ? try RentalStore(.memory) : try makeStore() }
        )
    }

    /// Le chronomètre, au-dessus des feuilles et sans gêner les gestes.
    func showStopwatch() {
        guard window == nil, let scene = UIApplication.shared.connectedScenes.lazy.compactMap({ $0 as? UIWindowScene }).first else { return }
        let window = UIWindow(windowScene: scene)
        let host = StopwatchController(rootView: Stopwatch(demo: self))
        host.view.backgroundColor = .clear
        window.rootViewController = host
        window.windowLevel = .alert + 2
        window.isUserInteractionEnabled = false
        window.isHidden = false
        self.window = window
    }

    static func makeStore(addedOn added: Date = .now) throws -> RentalStore {
        let store = try RentalStore(.memory)
        let today = CivilDate(added, calendar: Calendar(identifier: .gregorian))
        let landlord = LandlordIdentity(
            name: "Claire Vasseur", kind: .person, address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon")
        )
        try store.saveLandlord(landlord, newSignature: signature())
        try add("Studio des Lilas", "12 rue des Lilas", "69007 Lyon", ["Hugo Lemaire"], "hugo@example.com", rent: 650, charges: 70)
        try add("Appartement Moulin", "41 rue de Marseille", "69007 Lyon", ["Awa Diallo", "Thomas Nguyen"], "awa@example.com", rent: 890, charges: 90)
        return store

        func add(
            _ label: String, _ street: String, _ city: String, _ tenants: [String], _ email: String, rent: Decimal, charges: Decimal
        ) throws {
            let terms = LeaseTerms(rent: rent, charges: charges, chargesKind: .provision, dueDay: 5, start: today.period.firstDay)
            try store.saveHome(
                id: nil, label: label, address: PostalAddress(street: street, city: city),
                lease: LeaseDetails(tenantNames: tenants, email: email, emailConsentOn: today, terms: terms), now: added
            )
        }
    }

    /// Une signature inventée.
    private static func signature() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 260, height: 104)).pngData { _ in
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 18, y: 66))
            path.addCurve(to: CGPoint(x: 62, y: 18), controlPoint1: CGPoint(x: 30, y: 92), controlPoint2: CGPoint(x: 74, y: 44))
            path.addCurve(to: CGPoint(x: 46, y: 88), controlPoint1: CGPoint(x: 52, y: 4), controlPoint2: CGPoint(x: 34, y: 62))
            path.addCurve(to: CGPoint(x: 96, y: 56), controlPoint1: CGPoint(x: 58, y: 108), controlPoint2: CGPoint(x: 84, y: 54))
            path.addCurve(to: CGPoint(x: 146, y: 54), controlPoint1: CGPoint(x: 106, y: 82), controlPoint2: CGPoint(x: 130, y: 40))
            path.addCurve(to: CGPoint(x: 244, y: 44), controlPoint1: CGPoint(x: 170, y: 82), controlPoint2: CGPoint(x: 220, y: 40))
            path.lineWidth = 3.2
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            UIColor(red: 0.12, green: 0.13, blue: 0.84, alpha: 1).setStroke()
            path.stroke()
        }
    }
}

/// Cache l'heure et la batterie pendant le tournage.
private final class StopwatchController: UIHostingController<Stopwatch> {
    override var prefersStatusBarHidden: Bool { true }
}

/// « 7,4 s », à la place de l'heure.
private struct Stopwatch: View {
    let demo: DemoMode

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.05, paused: demo.stoppedAt != nil)) { timeline in
            let seconds = (demo.stoppedAt ?? timeline.date).timeIntervalSince(demo.startedAt)
            HStack(spacing: 6) {
                Image(systemName: demo.stoppedAt == nil ? "stopwatch" : "checkmark")
                Text(verbatim: "\(max(seconds, 0).formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "fr_FR")))) s")
                    .monospacedDigit()
            }
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.black, in: .capsule)
        }
        .padding(.leading, 16)
        .padding(.top, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .dynamicTypeSize(.large)
    }
}
#endif

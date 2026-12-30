import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// La première ouverture : l'accueil, un essai, puis le nom, l'adresse et la signature du bailleur.
/// Tout s'enregistre à la fin.
@Observable
final class OnboardingModel {
    enum Step: Int, CaseIterable {
        case trial, name, address, signature
    }

    /// `nil` sur l'écran bleu d'accueil.
    private(set) var step: Step?
    private(set) var hasTried = false
    var identity = LandlordIdentity(name: "", kind: .person, address: PostalAddress(street: "", city: ""))
    var saveFailed = false

    let month: Period
    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let onFinished: () -> Void

    init(store: RentalStore, today: CivilDate, onFinished: @escaping () -> Void) {
        self.store = store
        self.onFinished = onFinished
        month = today.period
    }

    /// La carte d'exemple, présentée comme telle. Elle n'est jamais enregistrée.
    var example: ThisMonthViewModel.RentCard {
        ThisMonthViewModel.RentCard(
            id: UUID(uuid: UUID_NULL), name: "Studio des Lilas", tenants: "Hugo Lemaire", amount: FrenchText.shortEuros(720),
            status: hasTried ? .paid(advance: nil, document: nil) : .pending
        )
    }

    /// Les réponses obligatoires de l'étape sont là. La signature a son propre contrôle, dans la vue.
    var isReady: Bool {
        switch step {
        case .name: !identity.problems.contains(.missingName)
        case .address: identity.problems.isDisjoint(with: [.missingStreet, .missingCity])
        case nil, .trial, .signature: true
        }
    }

    func tryReceiving() {
        hasTried = true
    }

    func next() {
        guard isReady else { return }
        guard let step else {
            self.step = .trial
            return
        }
        if let following = Step(rawValue: step.rawValue + 1) { self.step = following }
    }

    func back() {
        step = step.flatMap { Step(rawValue: $0.rawValue - 1) }
    }

    /// Sur un second iPhone, le bailleur arrive d'iCloud pendant l'accueil : plus rien à demander.
    var isAlreadyKnown: Bool { store.landlord != nil }

    func skip() { onFinished() }

    /// Sans signature, elle sera demandée avant le premier document.
    func finish(signature: Data?) {
        guard !isAlreadyKnown else { return skip() }
        do {
            try store.saveLandlord(identity, newSignature: signature)
            onFinished()
        } catch {
            saveFailed = true
        }
    }
}

private extension Array where Element == LandlordProblem {
    func isDisjoint(with others: Set<LandlordProblem>) -> Bool { others.isDisjoint(with: self) }
}

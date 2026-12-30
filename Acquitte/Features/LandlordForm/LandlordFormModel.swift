import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de l'écran « Vous » : le bailleur et sa signature.
@Observable
final class LandlordFormModel: Identifiable {
    enum Problem: Hashable {
        case identity(LandlordProblem)
        case missingSignature
    }

    var identity: LandlordIdentity
    /// Image PNG transparente du tracé.
    var signature: Data?
    var saveFailed = false
    private var hasTriedToSave = false

    @ObservationIgnored private let initialIdentity: LandlordIdentity
    @ObservationIgnored private let initialSignature: Data?
    @ObservationIgnored private let store: RentalStore

    init(store: RentalStore) {
        self.store = store
        let identity = store.landlord?.identity
            ?? LandlordIdentity(name: "", kind: .person, address: PostalAddress(street: "", city: ""))
        self.identity = identity
        initialIdentity = identity
        signature = store.landlord?.signature
        initialSignature = store.landlord?.signature
    }

    var hasChanges: Bool { identity != initialIdentity || signature != initialSignature }

    /// Les problèmes à montrer : aucun avant la première tentative, puis ceux qui restent.
    var problems: [Problem] { hasTriedToSave ? allProblems : [] }

    private var allProblems: [Problem] {
        identity.problems.map(Problem.identity) + (signature == nil ? [.missingSignature] : [])
    }

    /// `true` si tout est enregistré.
    func save() -> Bool {
        hasTriedToSave = true
        guard allProblems.isEmpty else { return false }
        do {
            try store.saveLandlord(identity, newSignature: signature == initialSignature ? nil : signature)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}

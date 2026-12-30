import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de l'écran « Vous » : le bailleur et sa signature.
@Observable
final class LandlordFormModel: Identifiable {
    var identity: LandlordIdentity
    /// Image PNG transparente du tracé. `nil` si elle a été remise à plus tard : elle est demandée avant le premier document.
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
    var problems: [LandlordProblem] { hasTriedToSave ? identity.problems : [] }

    /// `true` si tout est enregistré.
    func save() -> Bool {
        hasTriedToSave = true
        guard identity.problems.isEmpty else { return false }
        do {
            try store.saveLandlord(identity, newSignature: signature == initialSignature ? nil : signature)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}

import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'accord du locataire pour l'e-mail : sa date et son adresse.
@Observable
final class ConsentModel: Identifiable {
    var input: ConsentInput
    var saveFailed = false
    private(set) var showsProblem = false

    let tenants: String
    let isPlural: Bool
    let today: CivilDate

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let homeID: UUID

    init(store: RentalStore, home: Home, today: CivilDate) {
        self.store = store
        self.today = today
        homeID = home.id
        tenants = FrenchText.list(home.lease.tenantNames)
        isPlural = home.lease.tenantNames.count > 1
        input = ConsentInput(date: home.lease.emailConsentOn ?? today, email: home.lease.email ?? "")
    }

    var isEmailInvalid: Bool { showsProblem && input.validEmail == nil }

    /// `true` si l'accord est enregistré.
    func save() -> Bool {
        showsProblem = true
        guard let email = input.validEmail else { return false }
        do {
            try store.saveEmailConsent(homeID: homeID, email: email, on: input.date)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}

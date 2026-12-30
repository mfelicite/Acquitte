import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de « Corriger » : les versements du mois, et le nouveau document qui annule l'ancien.
@Observable
final class CorrectionViewModel: Identifiable {
    /// D'où viennent les noms, les adresses et le loyer du nouveau document.
    enum Basis: Hashable {
        case original
        case current
    }

    var input: CorrectionInput { didSet { rebuild() } }
    var basis = Basis.original { didSet { rebuild() } }
    var saveFailed = false
    private(set) var draft: Result<DocumentDraft, DraftProblem> = .failure(.missingAmount)

    let original: IssuedReceipt
    let today: CivilDate
    let newNumber: String
    /// Ce qui est enregistré aujourd'hui, si cela diffère du document.
    @ObservationIgnored private let currentRequest: ReceiptRequest?

    @ObservationIgnored private let store: RentalStore
    @ObservationIgnored private let initialInput: CorrectionInput
    @ObservationIgnored private let onCreated: (IssuedReceipt.ID) -> Void

    init(store: RentalStore, home: Home, original: IssuedReceipt, today: CivilDate, onCreated: @escaping (IssuedReceipt.ID) -> Void) {
        self.store = store
        self.original = original
        self.today = today
        self.onCreated = onCreated
        newNumber = store.nextNumber(for: original.period)
        let input = CorrectionInput(payments: original.request.payments)
        self.input = input
        initialInput = input

        var current = original.request
        if let landlord = store.landlord { current.landlord = landlord.identity }
        current.tenantNames = home.lease.tenantNames
        current.propertyAddress = home.address
        current.chargesKind = home.lease.terms.chargesKind
        current.due = RentCalculator.amountDue(for: original.period, terms: home.lease.terms) ?? current.due
        currentRequest = current == original.request ? nil : current
        rebuild()
    }

    /// Le logement, le bailleur ou le loyer ont changé depuis : on choisit lesquels reprendre.
    var canChooseBasis: Bool { currentRequest != nil }
    var hasChanges: Bool { input != initialInput || basis != .original }

    var total: Decimal? { input.payments.map { $0.reduce(0) { $0 + $1.amount } } }

    /// Ce qui dépasse le loyer, gardé en avance.
    var advance: String? {
        guard let total, let due = try? draft.get().request.due.total, total > due else { return nil }
        return FrenchText.shortEuros(total - due)
    }

    var problem: DraftProblem? {
        if input.payments == nil { return .unreadableAmount }
        if case .failure(let problem) = draft { return problem }
        return nil
    }

    var newKind: DocumentKind? { try? draft.get().content.kind }
    /// Un numéro en double suffit : le même document, avec un nouveau numéro.
    var canCreate: Bool { (hasChanges || store.documents.hasDuplicateNumber(original)) && problem == nil }

    func formatAmounts() {
        for index in input.days.indices {
            if let amount = Money.parse(input.days[index].tenantText) { input.days[index].tenantText = HomeInput.fieldText(amount) }
            if let amount = Money.parse(input.days[index].housingAidText) { input.days[index].housingAidText = HomeInput.fieldText(amount) }
        }
    }

    func create() {
        guard canCreate, case .success(let draft) = draft else { return }
        do {
            onCreated(try store.issue(homeID: original.homeID, request: draft.request, content: draft.content, pdf: draft.pdf, delivery: nil))
        } catch {
            saveFailed = true
        }
    }

    private func rebuild() {
        guard let payments = input.payments else {
            draft = .failure(.unreadableAmount)
            return
        }
        var request = basis == .current ? currentRequest ?? original.request : original.request
        request.number = newNumber
        request.issuedOn = today
        request.payments = payments
        request.replaces = ReplacedDocument(number: original.number, kind: original.kind)
        draft = store.draft(request)
    }
}

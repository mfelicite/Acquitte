import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'ajout d'un logement, une question par écran. La saisie est celle de `HomeFormModel` ;
/// seuls l'ordre des questions et la remise des quittances sont propres à ce parcours.
@Observable
final class NewHomeModel: Identifiable {
    enum Step: Int, CaseIterable {
        case home, tenant, rent, delivery, check
    }

    enum Delivery: Hashable {
        case email, paper
    }

    /// Ce que l'on relit avant d'ajouter. Chaque ligne ramène à sa question.
    struct Answer: Identifiable, Equatable {
        let id: Step
        let title: String
        let detail: String
    }

    private(set) var step = Step.home
    /// On est revenu d'une ligne de la vérification : « Continuer » y retourne.
    private(set) var isCorrecting = false
    var delivery = Delivery.email
    let form: HomeFormModel

    init(store: RentalStore, today: CivilDate) {
        form = HomeFormModel(store: store, today: today)
    }

    var hasChanges: Bool { form.hasChanges || delivery != .email }

    /// Les réponses obligatoires de l'étape sont là, et se lisent.
    var isReady: Bool { isComplete(step) }

    private func isComplete(_ step: Step) -> Bool {
        let input = form.input
        return switch step {
        case .home: input.problems.isDisjoint(with: [.missingLabel, .missingStreet, .missingCity])
        case .tenant: input.problems.isDisjoint(with: [.missingTenant])
        case .rent: input.problems.isDisjoint(with: [.invalidRent, .invalidCharges])
        case .delivery:
            delivery == .paper || (input.hasEmail && input.emailConsentOn != nil && input.problems.isDisjoint(with: [.invalidEmail]))
        case .check: Step.allCases.dropLast().allSatisfy(isComplete)
        }
    }

    /// Un montant ou une adresse e-mail qui ne se lit pas. Un champ vide n'est pas un problème : le bouton attend.
    func problem(_ problem: HomeProblem) -> HomeProblem? {
        let input = form.input
        let isEmpty = switch problem {
        case .invalidRent: input.rentText.isEmpty
        case .invalidCharges: input.chargesText.isEmpty
        default: false
        }
        return !isEmpty && input.problems.contains(problem) ? problem : nil
    }

    func next() {
        guard isReady, step != .check else { return }
        form.formatAmounts()
        step = isCorrecting ? .check : Step(rawValue: step.rawValue + 1) ?? .check
        isCorrecting = false
    }

    func back() {
        if isCorrecting, isReady {
            next()
        } else {
            isCorrecting = false
            step = Step(rawValue: step.rawValue - 1) ?? .home
        }
    }

    func correct(_ answer: Step) {
        isCorrecting = true
        step = answer
    }

    /// `true` si le logement est ajouté.
    func add() -> Bool {
        guard isReady else { return false }
        if delivery == .paper {
            form.input.email = ""
            form.input.emailConsentOn = nil
        }
        return form.save()
    }

    // MARK: La vérification

    var answers: [Answer] {
        let input = form.input
        guard let rent = Money.parse(input.rentText), let total = form.monthlyTotal else { return [] }
        let charges = input.chargesText.isEmpty ? 0 : Money.parse(input.chargesText) ?? 0
        let day = FrenchText.dayNumber(input.dueDay)
        let start = FrenchText.date(input.start)
        let tenants = input.cleanedTenantNames
        let amounts = switch (charges, input.chargesKind) {
        case (0, _): String(localized: "Sans charges, le \(day)")
        case (_, .provision): String(localized: "\(FrenchText.euros(rent)) et \(FrenchText.euros(charges)) de charges, le \(day)")
        case (_, .flatRate): String(localized: "\(FrenchText.euros(rent)) et \(FrenchText.euros(charges)) de forfait, le \(day)")
        }
        return [
            Answer(id: .home, title: input.label, detail: "\(input.address.street), \(input.address.city)"),
            Answer(
                id: .tenant, title: FrenchText.list(tenants),
                detail: tenants.count > 1 ? String(localized: "Locataires depuis le \(start)") : String(localized: "Locataire depuis le \(start)")
            ),
            Answer(id: .rent, title: String(localized: "\(total) par mois"), detail: amounts),
            delivery == .email
                ? Answer(id: .delivery, title: String(localized: "Quittances par e-mail"), detail: input.email)
                : Answer(id: .delivery, title: String(localized: "Quittances imprimées"), detail: String(localized: "Sans envoi par e-mail"))
        ]
    }
}

private extension Array where Element == HomeProblem {
    func isDisjoint(with others: Set<HomeProblem>) -> Bool { others.isDisjoint(with: self) }
}

import Foundation

/// Ce qu'il faut corriger avant d'enregistrer un logement et son bail.
public enum HomeProblem: Hashable, Sendable, CaseIterable {
    case missingLabel
    case missingStreet
    case missingCity
    case missingTenant
    case invalidEmail
    /// L'accord pour l'e-mail suppose une adresse e-mail.
    case consentWithoutEmail
    case invalidRent
    case invalidCharges
    case endBeforeStart
}

/// Un logement et son bail tels qu'ils sont saisis, avant enregistrement.
/// Les montants sont le texte du champ : rien n'est perdu ni arrondi en silence.
public struct HomeInput: Hashable, Sendable {
    public var label = ""
    public var address = PostalAddress(street: "", city: "")
    public var tenantNames = [""]
    public var email = ""
    public var emailConsentOn: CivilDate?
    public var rentText = ""
    public var chargesText = ""
    public var chargesKind = ChargesKind.provision
    public var dueDay = 5
    public var start: CivilDate
    public var end: CivilDate?

    /// Un logement vide. Le locataire est le plus souvent déjà là : l'entrée est proposée
    /// au 1er du mois, pour que ce mois soit dû en entier.
    public init(today: CivilDate) {
        start = today.period.firstDay
    }

    public init(home: Home) {
        label = home.label
        address = home.address
        tenantNames = home.lease.tenantNames.isEmpty ? [""] : home.lease.tenantNames
        email = home.lease.email ?? ""
        emailConsentOn = home.lease.emailConsentOn
        rentText = Self.fieldText(home.lease.terms.rent)
        chargesText = Self.fieldText(home.lease.terms.charges)
        chargesKind = home.lease.terms.chargesKind
        dueDay = home.lease.terms.dueDay
        start = home.lease.terms.start
        end = home.lease.terms.end
    }

    /// « 650,00 » : un montant prêt à être modifié dans un champ.
    public static func fieldText(_ amount: Decimal) -> String {
        String(FrenchText.euros(amount).dropLast(2))
    }

    private var rent: Decimal? { Money.parse(rentText) }
    /// Sans rien de saisi, il n'y a pas de charges.
    private var charges: Decimal? { chargesText.trimmed.isEmpty ? 0 : Money.parse(chargesText) }

    /// Loyer et charges, dès que les deux se lisent.
    public var monthlyTotal: Decimal? {
        guard let rent, let charges else { return nil }
        return rent + charges
    }

    /// Les problèmes, dans l'ordre du formulaire. Vide si tout est bon.
    public var problems: [HomeProblem] {
        let email = email.trimmed
        return HomeProblem.allCases.filter { problem in
            switch problem {
            case .missingLabel: label.trimmed.isEmpty
            case .missingStreet: address.street.trimmed.isEmpty
            case .missingCity: address.cityName.isEmpty
            case .missingTenant: cleanedTenantNames.isEmpty
            case .invalidEmail: !email.isEmpty && !Self.looksLikeEmail(email)
            case .consentWithoutEmail: email.isEmpty && emailConsentOn != nil
            case .invalidRent: (rent ?? 0) <= 0
            case .invalidCharges: charges == nil
            case .endBeforeStart: end.map { $0 < start } ?? false
            }
        }
    }

    /// Le bail à enregistrer, ou `nil` s'il reste un problème.
    public var lease: LeaseDetails? {
        guard problems.isEmpty, let rent, let charges else { return nil }
        return LeaseDetails(
            tenantNames: cleanedTenantNames,
            email: email.trimmed.isEmpty ? nil : email.trimmed,
            emailConsentOn: emailConsentOn,
            terms: LeaseTerms(rent: rent, charges: charges, chargesKind: chargesKind, dueDay: dueDay, start: start, end: end)
        )
    }

    /// Les locataires nommés, sans les champs laissés vides.
    public var cleanedTenantNames: [String] {
        tenantNames.map(\.trimmed).filter { !$0.isEmpty }
    }

    public var hasEmail: Bool { !email.trimmed.isEmpty }

    /// Contrôle volontairement simple : le vrai contrôle est fait par Mail à l'envoi.
    static func looksLikeEmail(_ value: String) -> Bool {
        value.wholeMatch(of: #/[^@\s]+@[^@\s]+\.[^@\s.]+/#) != nil
    }
}

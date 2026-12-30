import Foundation

/// Un bail enregistré : les locataires et ce qu'ils doivent.
public struct LeaseDetails: Hashable, Sendable {
    public var tenantNames: [String]
    public var email: String?
    /// Date de l'accord exprès du locataire pour l'envoi par e-mail.
    public var emailConsentOn: CivilDate?
    public var terms: LeaseTerms

    public init(tenantNames: [String], email: String?, emailConsentOn: CivilDate?, terms: LeaseTerms) {
        self.tenantNames = tenantNames
        self.email = email
        self.emailConsentOn = emailConsentOn
        self.terms = terms
    }
}

/// Un logement enregistré, avec son bail le plus récent.
public struct Home: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var label: String
    public var address: PostalAddress
    public var lease: LeaseDetails

    public init(id: UUID, label: String, address: PostalAddress, lease: LeaseDetails) {
        self.id = id
        self.label = label
        self.address = address
        self.lease = lease
    }
}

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
    /// Le mois où le logement a été ajouté. L'app ne sait pas si les mois d'avant ont été payés.
    public var trackedSince: Period?

    public init(id: UUID, label: String, address: PostalAddress, lease: LeaseDetails, trackedSince: Period? = nil) {
        self.id = id
        self.label = label
        self.address = address
        self.lease = lease
        self.trackedSince = trackedSince
    }

    public var delivery: DeliveryOptions {
        DeliveryOptions(tenantEmail: lease.email, emailConsentOn: lease.emailConsentOn)
    }
}

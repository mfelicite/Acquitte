/// Whether a document may be emailed. The tenant's express agreement is required by law.
public enum EmailPermission: Hashable, Sendable {
    case allowed(address: String)
    case missingAddress
    case missingConsent

    public init(address: String?, consentOn: CivilDate?, today: CivilDate) {
        guard let consentOn, consentOn <= today else {
            self = .missingConsent
            return
        }
        guard let address = address?.trimmed, !address.isEmpty else {
            self = .missingAddress
            return
        }
        self = .allowed(address: address)
    }
}

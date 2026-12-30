import Foundation

/// Les deux seuls documents que l'app produit.
public enum DocumentKind: String, Codable, Sendable, CaseIterable {
    /// Quittance de loyer : atteste un paiement complet.
    case rentReceipt
    /// Reçu de paiement partiel : jamais une quittance.
    case partialPaymentReceipt
}

public enum DocumentRules {
    /// Le document qu'autorisent les versements reçus, ou `nil` si rien n'a été reçu.
    /// Une quittance n'est possible que si le total dû est atteint.
    public static func kindToIssue(for settlement: PeriodSettlement) -> DocumentKind? {
        switch settlement.status {
        case .pending: nil
        case .partial: .partialPaymentReceipt
        case .paid: .rentReceipt
        }
    }

    /// Prochain numéro pour la période : `2027-01-001`, `2027-01-002`…
    /// Le compteur est commun à tous les logements et à tous les types de document.
    /// Les numéros existants peuvent porter un suffixe de doublon (`2027-01-002-b`).
    public static func nextNumber(for period: Period, existingNumbers: [String]) -> String {
        let prefix = String(format: "%04d-%02d-", period.year, period.month)
        let highest = existingNumbers
            .filter { $0.hasPrefix(prefix) }
            .compactMap { Int($0.dropFirst(prefix.count).prefix(3)) }
            .max() ?? 0
        return prefix + String(format: "%03d", highest + 1)
    }
}

/// Comment remettre un document au locataire.
public struct DeliveryOptions: Hashable, Sendable {
    /// L'e-mail n'est permis qu'avec une adresse et la date de l'accord exprès du locataire.
    public let canEmail: Bool
    /// L'impression et le partage restent toujours possibles.
    public let canPrint: Bool
    public let canShare: Bool

    public init(tenantEmail: String?, emailConsentOn: CivilDate?) {
        let hasEmail = !(tenantEmail ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        canEmail = hasEmail && emailConsentOn != nil
        canPrint = true
        canShare = true
    }
}

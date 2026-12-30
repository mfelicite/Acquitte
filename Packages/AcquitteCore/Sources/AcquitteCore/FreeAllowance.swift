import Foundation

/// Ce que l'app permet sans achat : les 3 premiers documents, complets.
public enum FreeAllowance {
    public static let documents = 3

    /// Les documents gratuits qui restent. Une correction ne compte pas : corriger une erreur ne se paie pas.
    public static func remaining(after issued: [IssuedReceipt]) -> Int {
        max(documents - issued.count { $0.request.replaces == nil }, 0)
    }
}

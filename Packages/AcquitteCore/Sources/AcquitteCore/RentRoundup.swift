import Foundation

/// Où en sont les loyers d'un mois : ce que montre le widget. Aucun nom, aucun montant.
public struct RentRoundup: Codable, Hashable, Sendable {
    public let period: Period
    /// Loyers dus ce mois-là.
    public let due: Int
    /// Parmi eux, ceux reçus en entier.
    public let paid: Int

    public init(period: Period, due: Int, paid: Int) {
        self.period = period
        self.due = due
        self.paid = min(paid, due)
    }

    public var isComplete: Bool { due > 0 && paid == due }

    /// « 1 loyer sur 2 », « 2 loyers sur 2 »
    public var headline: String { "\(paid) \(paid > 1 ? "loyers" : "loyer") sur \(due)" }

    /// « reçu en janvier », « reçus en janvier »
    public var detail: String { "\(paid > 1 ? "reçus" : "reçu") en \(FrenchText.month(period))" }
}

/// Le point des mois à venir, écrit par l'app dans le conteneur partagé et lu par le widget.
/// Le widget change donc de mois même si l'app n'est pas ouverte.
public struct SharedRoundups: Codable, Hashable, Sendable {
    public static let appGroup = "group.fr.acquitte"

    public let months: [RentRoundup]

    public init(months: [RentRoundup]) {
        self.months = months
    }

    public subscript(period: Period) -> RentRoundup? { months.first { $0.period == period } }

    public static var sharedFile: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?.appending(path: "roundups.json")
    }

    /// `nil` tant que l'app n'a rien écrit.
    public static func read(from file: URL) -> SharedRoundups? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(SharedRoundups.self, from: data)
    }

    /// Écrit le fichier s'il a changé. `true` si le widget doit se mettre à jour.
    public func write(to file: URL) throws -> Bool {
        if Self.read(from: file) == self { return false }
        // Lisible après le premier déverrouillage : le widget se redessine aussi iPhone verrouillé.
        try JSONEncoder().encode(self).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return true
    }
}

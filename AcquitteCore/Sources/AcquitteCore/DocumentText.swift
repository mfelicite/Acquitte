import Foundation

/// The French sentences printed on a document. They do not follow the app's language.
extension RentDocument {
    public var title: String {
        switch kind {
        case .rentReceipt: "Quittance de loyer"
        case .partialReceipt: "Reçu de paiement partiel"
        }
    }

    /// « du 1er au 31 janvier 2027 »
    public var periodText: String {
        firstDay == lastDay
            ? "le \(firstDay.frenchText)"
            : "du \(firstDay.frenchDay) au \(lastDay.frenchText)"
    }

    /// « Fait à Lyon, le 5 janvier 2027 »
    public var signatureLine: String {
        "Fait à \(landlord.city), le \(issuedOn.frenchText)"
    }

    /// Printed on every quittance, never on a partial receipt.
    public var cancelsPartialReceiptsText: String? {
        kind == .rentReceipt
            ? "Cette quittance annule les reçus partiels remis pour la même période."
            : nil
    }

    /// « Annule et remplace la quittance 2027-01-001 »
    public var replacesText: String? {
        guard let replaces else { return nil }
        return switch replaces.kind {
        case .rentReceipt: "Annule et remplace la quittance \(replaces.number)"
        case .partialReceipt: "Annule et remplace le reçu \(replaces.number)"
        }
    }
}

extension CivilDate {
    /// « 1er janvier 2027 »
    public var frenchText: String {
        let months = [
            "janvier", "février", "mars", "avril", "mai", "juin", "juillet",
            "août", "septembre", "octobre", "novembre", "décembre",
        ]
        return "\(frenchDay) \(months[month - 1]) \(year)"
    }

    var frenchDay: String { day == 1 ? "1er" : String(day) }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

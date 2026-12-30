import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Les mots de l'interface autour d'un document, accordés : une quittance, un reçu.
extension IssuedReceipt {
    /// « envoyée le 5 mars », « imprimé le 5 mars », « créée le 5 mars »
    private func deliveryPhrase(on day: String) -> String {
        let isFeminine = kind == .rentReceipt
        return switch delivery?.method {
        case .emailed: isFeminine ? String(localized: "envoyée le \(day)") : String(localized: "envoyé le \(day)")
        case .drafted: isFeminine ? String(localized: "mise en brouillon le \(day)") : String(localized: "mis en brouillon le \(day)")
        case .printed: isFeminine ? String(localized: "imprimée le \(day)") : String(localized: "imprimé le \(day)")
        case .shared: isFeminine ? String(localized: "partagée le \(day)") : String(localized: "partagé le \(day)")
        case nil: isFeminine ? String(localized: "créée le \(day)") : String(localized: "créé le \(day)")
        }
    }

    private var statusDay: CivilDate { delivery?.on ?? request.issuedOn }

    /// « Quittance »
    var shortName: String { kind == .rentReceipt ? String(localized: "Quittance") : String(localized: "Reçu partiel") }

    /// « Mars 2027 »
    var monthTitle: String {
        let month = FrenchText.period(period)
        return month.prefix(1).uppercased() + month.dropFirst()
    }

    /// « Quittance de mars »
    var listTitle: String { "\(shortName) \(FrenchText.ofMonth(period))" }

    /// « Quittance envoyée le 5 mars »
    var cardLine: String { "\(shortName) \(deliveryPhrase(on: FrenchText.dayAndMonth(statusDay)))" }

    /// « envoyée le 5 mars »
    var listStatus: String { deliveryPhrase(on: FrenchText.dayAndMonth(statusDay)) }

    /// « Envoyée le 6 janvier 2027 »
    var fullStatus: String {
        let phrase = deliveryPhrase(on: FrenchText.date(statusDay))
        return phrase.prefix(1).uppercased() + phrase.dropFirst()
    }
}

extension DraftProblem {
    /// Ce qu'il faut faire pour que le document puisse être créé.
    var text: Text {
        switch self {
        case .missingAmount: Text("Indiquez la somme reçue.")
        case .unreadableAmount: Text("Ce montant ne se lit pas. Écrivez par exemple 400,00.")
        case .missingLandlord: Text("Il manque votre nom ou votre signature. Complétez-les dans Réglages.")
        case .tooLong: Text("Les noms et les adresses ne tiennent pas sur une page. Raccourcissez-les dans Réglages.")
        case .other: Text("Le document n’a pas pu être préparé. Réessayez.")
        }
    }
}

extension ReceiptContent {
    /// Ce que VoiceOver lit à la place de l'image de la page.
    var spokenText: String {
        ([title, "N° \(number)", "Période \(periodText)", replacementText, attestation].compactMap(\.self)
            + amountLines.map { "\($0.label) : \($0.amount)" } + [paymentText]).joined(separator: ". ")
    }
}

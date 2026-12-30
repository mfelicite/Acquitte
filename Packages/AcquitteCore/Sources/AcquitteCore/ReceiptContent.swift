import Foundation

/// Tout ce qu'il faut pour rédiger un document.
public struct ReceiptRequest: Hashable, Sendable, Codable {
    public var number: String
    public var issuedOn: CivilDate
    public var landlord: LandlordIdentity
    public var tenantNames: [String]
    public var propertyAddress: PostalAddress
    public var chargesKind: ChargesKind
    public var due: AmountDue
    public var payments: [PaymentEntry]
    /// Document annulé et remplacé par celui-ci.
    public var replaces: ReplacedDocument?

    public init(
        number: String,
        issuedOn: CivilDate,
        landlord: LandlordIdentity,
        tenantNames: [String],
        propertyAddress: PostalAddress,
        chargesKind: ChargesKind,
        due: AmountDue,
        payments: [PaymentEntry],
        replaces: ReplacedDocument? = nil
    ) {
        self.number = number
        self.issuedOn = issuedOn
        self.landlord = landlord
        self.tenantNames = tenantNames
        self.propertyAddress = propertyAddress
        self.chargesKind = chargesKind
        self.due = due
        self.payments = payments
        self.replaces = replaces
    }
}

public struct ReplacedDocument: Codable, Hashable, Sendable {
    public var number: String
    public var kind: DocumentKind

    public init(number: String, kind: DocumentKind) {
        self.number = number
        self.kind = kind
    }
}

/// Une ligne de montant : « Loyer hors charges … 650,00 € ».
public struct AmountLine: Codable, Hashable, Sendable {
    public let label: String
    public let amount: String
    /// La ligne mise en valeur : le total payé, ou le reste dû.
    public let isEmphasized: Bool

    public init(label: String, amount: String, isEmphasized: Bool = false) {
        self.label = label
        self.amount = amount
        self.isEmphasized = isEmphasized
    }
}

/// Le texte complet d'un document, figé à l'émission. La mise en page ne fait que l'afficher.
public struct ReceiptContent: Codable, Hashable, Sendable {
    public let kind: DocumentKind
    public let title: String
    public let number: String
    /// « du 1er au 31 janvier 2027 »
    public let periodText: String
    /// « Annule et remplace la quittance 2027-01-001 »
    public let replacementText: String?
    public let landlordName: String
    public let landlordAddressLines: [String]
    public let tenantNames: [String]
    public let propertyAddressLines: [String]
    /// « Je soussigné(e), Claire Vasseur, déclare avoir reçu… », sur la quittance seulement.
    public let attestation: String?
    public let amountLines: [AmountLine]
    /// « Soit sept cent vingt euros. »
    public let amountInWords: String
    /// Date de chaque paiement, et part de l'aide au logement.
    public let paymentText: String
    /// « Fait à Lyon, le 5 janvier 2027 »
    public let placeAndDate: String
    /// Mention propre à la quittance.
    public let cancellationText: String?
}

public enum ReceiptError: Error, Equatable {
    /// Aucun versement : rien à attester.
    case nothingReceived
    case missingLandlordName
    case missingTenant
}

public enum ReceiptBuilder {
    /// Rédige le document qu'autorisent les versements : quittance si le total dû est atteint,
    /// reçu de paiement partiel sinon. L'appelant ne choisit pas : il est impossible d'obtenir
    /// une quittance pour un loyer incomplet.
    public static func content(for request: ReceiptRequest) throws(ReceiptError) -> ReceiptContent {
        let due = request.due
        let settlement = PaymentLedger.settle(due: due, payments: request.payments)
        guard let kind = DocumentRules.kindToIssue(for: settlement) else { throw .nothingReceived }
        let landlordName = request.landlord.displayName
        guard !landlordName.isEmpty else { throw .missingLandlordName }
        let tenants = request.tenantNames.map(\.trimmed).filter { !$0.isEmpty }
        guard !tenants.isEmpty else { throw .missingTenant }

        var lines = [
            AmountLine(label: "Loyer hors charges", amount: FrenchText.euros(due.rent)),
            AmountLine(
                label: request.chargesKind == .provision ? "Provision pour charges" : "Forfait de charges",
                amount: FrenchText.euros(due.charges)
            )
        ]
        let amountInWords: String
        switch kind {
        case .rentReceipt:
            lines.append(AmountLine(label: "Total payé", amount: FrenchText.euros(due.total), isEmphasized: true))
            amountInWords = "Soit \(AmountInWords.french(due.total))."
        case .partialPaymentReceipt:
            lines.append(AmountLine(label: "Total dû", amount: FrenchText.euros(due.total)))
            lines.append(AmountLine(label: "Somme reçue", amount: FrenchText.euros(settlement.received)))
            lines.append(AmountLine(label: "Reste dû", amount: FrenchText.euros(settlement.remaining), isEmphasized: true))
            amountInWords = "Somme reçue en lettres : \(AmountInWords.french(settlement.received))."
        }

        let place = request.landlord.address.cityName
        let date = FrenchText.date(request.issuedOn)
        return ReceiptContent(
            kind: kind,
            title: kind == .rentReceipt ? "Quittance de loyer" : "Reçu de paiement partiel",
            number: request.number,
            periodText: FrenchText.range(from: due.firstDay, to: due.lastDay),
            replacementText: request.replaces.map(replacementText),
            landlordName: landlordName,
            landlordAddressLines: request.landlord.address.lines,
            tenantNames: tenants,
            propertyAddressLines: request.propertyAddress.lines,
            attestation: kind == .rentReceipt
                ? attestation(landlord: request.landlord, name: landlordName, tenants: tenants, due: due)
                : nil,
            amountLines: lines,
            amountInWords: amountInWords,
            paymentText: paymentText(request.payments, tenantCount: tenants.count),
            placeAndDate: place.isEmpty ? "Fait le \(date)" : "Fait à \(place), le \(date)",
            cancellationText: kind == .rentReceipt
                ? "Cette quittance annule les reçus partiels remis pour la même période."
                : nil
        )
    }

    /// La phrase demandée par Matthieu en plus de la spécification (décision n° 30). Pour l'enlever,
    /// il suffit de laisser `attestation` à `nil`.
    ///
    /// « dus par » reste vrai quand une partie vient de l'aide au logement.
    private static func attestation(landlord: LandlordIdentity, name: String, tenants: [String], due: AmountDue) -> String {
        let isPlural = landlord.kind == .person && name.contains(" et ")
        let subject = switch (landlord.kind, isPlural) {
        case (.sci, _): "La \(name) déclare"
        case (.person, false): "Je soussigné(e), \(name), déclare"
        case (.person, true): "Nous soussigné(e)s, \(name), déclarons"
        }
        let object = due.charges > 0 ? "du loyer et des charges dus" : "du loyer dû"
        let period = FrenchText.range(from: due.firstDay, to: due.lastDay)
        return "\(subject) avoir reçu la somme de \(FrenchText.euros(due.total)) en paiement \(object) par "
            + "\(FrenchText.list(tenants)) pour la période \(period), et "
            + "\(tenants.count > 1 ? "leur" : "lui") en \(isPlural ? "donnons" : "donne") quittance."
    }

    private static func replacementText(_ replaced: ReplacedDocument) -> String {
        let name = replaced.kind == .rentReceipt ? "la quittance" : "le reçu de paiement partiel"
        return "Annule et remplace \(name) \(replaced.number)"
    }

    /// « Paiement reçu le 5 janvier 2027. »
    /// « Paiement reçu le 5 janvier 2027 : 500,00 € du locataire et 220,00 € versés directement par l’aide au logement. »
    /// « Paiements reçus : 400,00 € le 5 janvier 2027 et 320,00 € le 18 janvier 2027. »
    private static func paymentText(_ payments: [PaymentEntry], tenantCount: Int) -> String {
        let payments = payments.filter { Money.rounded($0.amount) != 0 }.sorted { $0.receivedOn < $1.receivedOn }
        guard let first = payments.first else { return "" }
        let hasHousingAid = payments.contains { $0.source == .housingAid }

        if payments.count == 1 {
            let date = "Paiement reçu le \(FrenchText.date(first.receivedOn))"
            return hasHousingAid ? "\(date), versé directement par l’aide au logement." : "\(date)."
        }

        func share(_ payment: PaymentEntry) -> String {
            let amount = FrenchText.euros(payment.amount)
            guard hasHousingAid else { return amount }
            return switch payment.source {
            case .tenant: "\(amount) \(tenantCount > 1 ? "des locataires" : "du locataire")"
            case .housingAid: "\(amount) versés directement par l’aide au logement"
            }
        }

        if payments.allSatisfy({ $0.receivedOn == first.receivedOn }) {
            return "Paiement reçu le \(FrenchText.date(first.receivedOn)) : \(FrenchText.list(payments.map(share)))."
        }
        let dated = payments.map { "\(share($0)) le \(FrenchText.date($0.receivedOn))" }
        return "Paiements reçus : \(FrenchText.list(dated))."
    }
}

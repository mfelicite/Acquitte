import Foundation

public enum DocumentKind: String, Codable, Sendable {
    /// Quittance: the month is paid in full.
    case rentReceipt
    /// Reçu de paiement partiel.
    case partialReceipt
}

public struct LandlordDetails: Hashable, Codable, Sendable {
    public let name: String
    public let address: String
    public let city: String

    public init(name: String, address: String, city: String) {
        self.name = name.trimmed
        self.address = address.trimmed
        self.city = city.trimmed
    }
}

public struct TenancyDetails: Hashable, Codable, Sendable {
    public let tenantNames: [String]
    public let propertyAddress: String

    public init(tenantNames: [String], propertyAddress: String) {
        self.tenantNames = tenantNames.map(\.trimmed).filter { !$0.isEmpty }
        self.propertyAddress = propertyAddress.trimmed
    }
}

/// Everything printed on an issued document, copied at the moment it is issued.
/// Later changes to the lease, the landlord or the payments cannot reach it.
public struct RentDocument: Hashable, Codable, Sendable {
    public struct Reference: Hashable, Codable, Sendable {
        public let kind: DocumentKind
        public let number: DocumentNumber
    }

    public enum IssueError: Error, Equatable {
        case nothingReceived
        case paymentInTheFuture
        case missingLandlordDetails
        case missingTenancyDetails
    }

    public let kind: DocumentKind
    public let number: DocumentNumber
    public let issuedOn: CivilDate
    public let landlord: LandlordDetails
    public let tenancy: TenancyDetails
    public let firstDay: CivilDate
    public let lastDay: CivilDate
    public let rent: Decimal
    public let charges: Decimal
    public let chargesKind: ChargesKind
    /// The amount the document attests: the full rent, or what a partial payment brought in.
    public let amountPaid: Decimal
    /// The part of `amountPaid` that housing aid paid directly to the landlord.
    public let housingAidPart: Decimal
    public let remaining: Decimal
    public let paidOn: CivilDate
    public let replaces: Reference?

    public var totalDue: Decimal { rent + charges }
    public var tenantPart: Decimal { amountPaid - housingAidPart }
    public var reference: Reference { Reference(kind: kind, number: number) }

    /// Issues the document the payments allow. The caller cannot choose the kind,
    /// so an incomplete rent can never produce a quittance.
    public static func issue(
        for settlement: Settlement,
        landlord: LandlordDetails,
        tenancy: TenancyDetails,
        existingNumbers: some Sequence<DocumentNumber>,
        replacing replaced: Reference? = nil,
        today: CivilDate
    ) throws(IssueError) -> RentDocument {
        guard settlement.status != .pending, let paidOn = settlement.lastPaymentOn else {
            throw .nothingReceived
        }
        guard paidOn <= today else { throw .paymentInTheFuture }
        guard !landlord.name.isEmpty, !landlord.address.isEmpty, !landlord.city.isEmpty else {
            throw .missingLandlordDetails
        }
        guard !tenancy.tenantNames.isEmpty, !tenancy.propertyAddress.isEmpty else {
            throw .missingTenancyDetails
        }

        let due = settlement.due
        // An overpayment stays off the document: a quittance attests the rent owed, no more.
        let amountPaid = min(settlement.received, due.total)
        return RentDocument(
            kind: settlement.status == .complete ? .rentReceipt : .partialReceipt,
            number: .next(for: due.period, after: existingNumbers),
            issuedOn: today,
            landlord: landlord,
            tenancy: tenancy,
            firstDay: due.firstDay,
            lastDay: due.lastDay,
            rent: due.rent,
            charges: due.charges,
            chargesKind: due.chargesKind,
            amountPaid: amountPaid,
            housingAidPart: min(settlement.receivedFromHousingAid, amountPaid),
            remaining: settlement.remaining,
            paidOn: paidOn,
            replaces: replaced
        )
    }
}

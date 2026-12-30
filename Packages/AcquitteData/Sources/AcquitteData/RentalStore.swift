import AcquitteCore
import Foundation
import Observation
import SwiftData

/// Le bailleur enregistré, avec sa signature s'il l'a dessinée.
public struct LandlordRecord: Hashable, Sendable {
    public let identity: LandlordIdentity
    /// Image PNG transparente, recadrée sur le tracé.
    public let signature: Data?
}

/// Ce qui fige un document : son contenu, et ce qui a servi à le rédiger.
struct DocumentSnapshot: Codable {
    let request: ReceiptRequest
    let content: ReceiptContent
}

public enum RentalStoreError: Error {
    case unknownHome
    case unknownDocument
    /// Un document porte déjà ce numéro.
    case numberTaken
}

/// Tout ce que l'app sait des logements et du bailleur. Les ViewModels lisent ses propriétés,
/// qui se mettent à jour après chaque enregistrement.
@MainActor
@Observable
public final class RentalStore {
    /// Les logements, dans l'ordre où ils ont été ajoutés.
    public private(set) var homes: [Home] = []
    public private(set) var landlord: LandlordRecord?
    /// Tous les documents émis, du plus récent au plus ancien.
    public private(set) var documents: [IssuedReceipt] = []
    /// Augmente à chaque enregistrement : un signal pour ce qui se recalcule, comme les rappels.
    public private(set) var revision = 0
    private var payments: [PaymentKey: [PaymentEntry]] = [:]

    private struct PaymentKey: Hashable {
        let homeID: UUID
        let period: Period
    }

    @ObservationIgnored private let context: ModelContext

    public init(_ location: StorageLocation) throws {
        context = ModelContext(try Persistence.makeContainer(location))
        context.autosaveEnabled = false
        try reload()
    }

    /// Ajoute un logement, ou modifie celui qui porte cet identifiant.
    public func saveHome(id: UUID?, label: String, address: PostalAddress, lease details: LeaseDetails, now: Date = .now) throws {
        try commit {
            let property = try id.flatMap(property) ?? Property(id: UUID(), createdAt: now)
            context.insert(property)
            property.label = label.trimmingCharacters(in: .whitespacesAndNewlines)
            property.street = address.cleaned.street
            property.city = address.cleaned.city

            let lease = property.latestLease ?? Lease()
            if lease.property == nil {
                context.insert(lease)
                lease.property = property
            }
            lease.details = details
        }
    }

    /// Enregistre le bailleur. Sans nouvelle signature, celle qui existe est gardée.
    public func saveLandlord(_ identity: LandlordIdentity, newSignature: Data? = nil) throws {
        try commit {
            let landlord = try currentLandlord() ?? Landlord()
            context.insert(landlord)
            landlord.name = identity.name.trimmingCharacters(in: .whitespacesAndNewlines)
            landlord.kindRaw = identity.kind.rawValue
            landlord.street = identity.address.cleaned.street
            landlord.city = identity.address.cleaned.city
            landlord.updatedAt = .now
            if let newSignature {
                if let old = try landlord.signatureBlobID.flatMap(blob) { context.delete(old) }
                let new = ProtectedBlob(id: UUID(), data: newSignature)
                context.insert(new)
                landlord.signatureBlobID = new.id
            }
        }
    }

    /// L'accord du locataire pour recevoir ses documents par e-mail.
    public func saveEmailConsent(homeID: UUID, email: String, on date: CivilDate) throws {
        try commit {
            guard let lease = try property(homeID)?.latestLease else { throw RentalStoreError.unknownHome }
            lease.email = email
            lease.emailConsentOnKey = date.key
        }
    }

    /// Enregistre un document et les versements qu'il atteste, ensemble ou pas du tout.
    /// `request.payments` contient tous les versements du mois : ils remplacent ceux qui étaient enregistrés.
    @discardableResult
    public func issue(
        homeID: UUID, request: ReceiptRequest, content: ReceiptContent, pdf: Data, delivery: DocumentDelivery?, now: Date = .now
    ) throws -> IssuedReceipt.ID {
        let id = UUID()
        let period = request.due.period
        try commit {
            guard let lease = try property(homeID)?.latestLease else { throw RentalStoreError.unknownHome }
            guard !documents.contains(where: { $0.number == content.number }) else { throw RentalStoreError.numberTaken }

            for old in lease.payments ?? [] where old.periodKey == period.key { context.delete(old) }
            for entry in request.payments {
                let payment = Payment(
                    periodKey: period.key, amountCents: Money.cents(entry.amount),
                    receivedOnKey: entry.receivedOn.key, sourceRaw: entry.source.rawValue
                )
                context.insert(payment)
                payment.lease = lease
            }

            let blob = ProtectedBlob(id: UUID(), data: pdf)
            context.insert(blob)
            let document = IssuedDocument(id: id, createdAt: now)
            context.insert(document)
            document.kindRaw = content.kind.rawValue
            document.number = content.number
            document.periodKey = period.key
            document.issuedOnKey = request.issuedOn.key
            document.replacesNumber = request.replaces?.number
            document.snapshot = try JSONEncoder().encode(DocumentSnapshot(request: request, content: content))
            document.pdfBlobID = blob.id
            document.delivery = delivery
            document.lease = lease
        }
        return id
    }

    /// Note une nouvelle remise. Le document lui-même ne change pas.
    public func recordDelivery(_ delivery: DocumentDelivery, documentID: IssuedReceipt.ID) throws {
        try commit {
            guard let document = try document(documentID) else { throw RentalStoreError.unknownDocument }
            document.delivery = delivery
        }
    }

    /// Le PDF tel qu'il a été émis.
    public func pdf(documentID: IssuedReceipt.ID) throws -> Data? {
        try document(documentID)?.pdfBlobID.flatMap(blob)?.data
    }

    /// Le loyer d'un logement pour un mois, ou `nil` si rien n'est dû.
    public func month(_ period: Period, home: Home) -> RentMonth? {
        RentMonth(
            period: period, terms: home.lease.terms,
            payments: payments[PaymentKey(homeID: home.id, period: period)] ?? [],
            document: documents.current(homeID: home.id, period: period)
        )
    }

    /// Combien de loyers sont dus pour ce mois, et combien sont reçus en entier.
    public func roundup(for period: Period) -> RentRoundup {
        let due = homes.compactMap { month(period, home: $0) }
        return RentRoundup(period: period, due: due.count, paid: due.filter(\.settlement.isFullyPaid).count)
    }

    // MARK: Lecture

    private func reload() throws {
        let properties = try context.fetch(FetchDescriptor<Property>(sortBy: [SortDescriptor(\.createdAt)]))
        homes = properties.compactMap { property in
            property.latestLease?.details.map {
                Home(
                    id: property.id,
                    label: property.label,
                    address: PostalAddress(street: property.street, city: property.city),
                    lease: $0,
                    trackedSince: CivilDate(property.createdAt, calendar: Calendar(identifier: .gregorian)).period
                )
            }
        }
        landlord = try currentLandlord().map { landlord in
            LandlordRecord(
                identity: LandlordIdentity(
                    name: landlord.name,
                    kind: LandlordKind(rawValue: landlord.kindRaw) ?? .person,
                    address: PostalAddress(street: landlord.street, city: landlord.city)
                ),
                signature: try landlord.signatureBlobID.flatMap(blob)?.data
            )
        }
        documents = try context.fetch(FetchDescriptor<IssuedDocument>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
            .compactMap(\.receipt)
        payments = try context.fetch(FetchDescriptor<Payment>()).reduce(into: [:]) { result, payment in
            guard let homeID = payment.lease?.property?.id, let period = Period(key: payment.periodKey), let entry = payment.entry else { return }
            result[PaymentKey(homeID: homeID, period: period), default: []].append(entry)
        }
    }

    /// Sans contrainte d'unicité, deux appareils peuvent créer chacun un bailleur :
    /// le plus récemment modifié l'emporte.
    private func currentLandlord() throws -> Landlord? {
        var descriptor = FetchDescriptor<Landlord>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func property(_ id: UUID) throws -> Property? {
        try context.fetch(FetchDescriptor<Property>(predicate: #Predicate { $0.id == id })).first
    }

    private func document(_ id: UUID) throws -> IssuedDocument? {
        try context.fetch(FetchDescriptor<IssuedDocument>(predicate: #Predicate { $0.id == id })).first
    }

    private func blob(_ id: UUID) throws -> ProtectedBlob? {
        try context.fetch(FetchDescriptor<ProtectedBlob>(predicate: #Predicate { $0.id == id })).first
    }

    /// Tout est écrit, ou rien.
    private func commit(_ changes: () throws -> Void) throws {
        do {
            try changes()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        try reload()
        revision += 1
    }
}

extension Property {
    /// Le bail le plus récent : celui que l'on affiche et que l'on modifie.
    var latestLease: Lease? {
        (leases ?? []).max { $0.startKey < $1.startKey }
    }
}

extension Lease {
    /// Conversion entre le stockage (centimes, clés entières) et les types d'`AcquitteCore`.
    /// `nil` si la date d'entrée est illisible.
    var details: LeaseDetails? {
        get {
            guard let start = CivilDate(key: startKey) else { return nil }
            return LeaseDetails(
                tenantNames: tenantNames,
                email: email,
                emailConsentOn: emailConsentOnKey.flatMap(CivilDate.init(key:)),
                terms: LeaseTerms(
                    rent: Money.fromCents(rentCents),
                    charges: Money.fromCents(chargesCents),
                    chargesKind: ChargesKind(rawValue: chargesKindRaw) ?? .provision,
                    dueDay: dueDay,
                    start: start,
                    end: endKey.flatMap(CivilDate.init(key:))
                )
            )
        }
        set {
            guard let newValue else { return }
            tenantNames = newValue.tenantNames
            email = newValue.email
            emailConsentOnKey = newValue.emailConsentOn?.key
            rentCents = Money.cents(newValue.terms.rent)
            chargesCents = Money.cents(newValue.terms.charges)
            chargesKindRaw = newValue.terms.chargesKind.rawValue
            dueDay = newValue.terms.dueDay
            startKey = newValue.terms.start.key
            endKey = newValue.terms.end?.key
        }
    }
}

extension Payment {
    /// `nil` si la date de réception est illisible.
    var entry: PaymentEntry? {
        CivilDate(key: receivedOnKey).map {
            PaymentEntry(amount: Money.fromCents(amountCents), receivedOn: $0, source: PaymentSource(rawValue: sourceRaw) ?? .tenant)
        }
    }
}

extension IssuedDocument {
    var delivery: DocumentDelivery? {
        get {
            guard let method = deliveryRaw.flatMap(DeliveryMethod.init), let day = deliveredOnKey.flatMap(CivilDate.init(key:)) else { return nil }
            return DocumentDelivery(method: method, on: day)
        }
        set {
            deliveryRaw = newValue?.method.rawValue
            deliveredOnKey = newValue?.on.key
        }
    }

    /// `nil` si l'instantané n'est pas lisible, ou si le bail a disparu.
    var receipt: IssuedReceipt? {
        guard let homeID = lease?.property?.id,
              let snapshot = snapshot.flatMap({ try? JSONDecoder().decode(DocumentSnapshot.self, from: $0) }) else { return nil }
        return IssuedReceipt(
            id: id, homeID: homeID, request: snapshot.request, content: snapshot.content, delivery: delivery, createdAt: createdAt
        )
    }
}

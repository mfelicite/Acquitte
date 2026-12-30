import AcquitteCore
import CoreData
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
/// qui se mettent à jour après chaque enregistrement, et quand iCloud apporte des changements.
@MainActor
@Observable
public final class RentalStore {
    /// Les logements, dans l'ordre où ils ont été ajoutés.
    public var homes: [Home] { contents.homes }
    public var landlord: LandlordRecord? { contents.landlord }
    /// Tous les documents émis, du plus récent au plus ancien.
    public var documents: [IssuedReceipt] { contents.documents }
    /// Augmente à chaque enregistrement et à chaque changement venu d'iCloud : un signal pour ce qui se recalcule, comme les rappels.
    public private(set) var revision = 0
    private var contents = Contents()

    /// Ce qui est lu en base, d'un seul tenant pour savoir si quelque chose a changé.
    private struct Contents: Equatable {
        var homes: [Home] = []
        var landlord: LandlordRecord?
        var documents: [IssuedReceipt] = []
        var payments: [PaymentKey: [PaymentEntry]] = [:]
        /// Les PDF et signatures présents : ils peuvent arriver d'iCloud après le document qui les cite.
        var blobs: Set<UUID> = []
    }

    private struct PaymentKey: Hashable {
        let homeID: UUID
        let period: Period
    }

    @ObservationIgnored private let container: ModelContainer
    @ObservationIgnored private var context: ModelContext
    /// Écrit une fois dans `init`, lu une fois dans `deinit`.
    @ObservationIgnored private nonisolated(unsafe) var remoteChanges: (any NSObjectProtocol)?
    @ObservationIgnored private var pendingRefresh: Task<Void, Never>?

    public init(_ location: StorageLocation) throws {
        container = try Persistence.makeContainer(location)
        context = Self.makeContext(container)
        // Avant la première lecture, pour ne manquer aucune annonce. Elles arrivent sur un fil quelconque.
        remoteChanges = NotificationCenter.default.addObserver(
            forName: .NSPersistentStoreRemoteChange, object: nil, queue: nil
        ) { [weak self] _ in
            Task { @MainActor in self?.refreshSoon() }
        }
        contents = try read()
    }

    deinit {
        if let remoteChanges { NotificationCenter.default.removeObserver(remoteChanges) }
    }

    private static func makeContext(_ container: ModelContainer) -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    /// Relit la base, qu'iCloud a pu modifier. Si elle est illisible (iPhone verrouillé),
    /// ce qui est affiché reste, et la prochaine lecture rattrapera.
    public func refresh() {
        // Un contexte neuf : l'ancien garderait les valeurs qu'il a déjà lues.
        context = Self.makeContext(container)
        guard let latest = try? read(), latest != contents else { return }
        contents = latest
        revision += 1
    }

    /// Les annonces arrivent par rafales : une seule relecture pour toutes.
    private func refreshSoon() {
        guard pendingRefresh == nil else { return }
        pendingRefresh = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            self?.pendingRefresh = nil
            self?.refresh()
        }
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
            let landlord = try landlords().first ?? Landlord()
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

    /// Le PDF tel qu'il a été émis. `nil` tant qu'il n'est pas arrivé d'iCloud.
    public func pdf(documentID: IssuedReceipt.ID) throws -> Data? {
        try document(documentID)?.pdfBlobID.flatMap(blob)?.data
    }

    /// Le loyer d'un logement pour un mois, ou `nil` si rien n'est dû.
    ///
    /// Les versements sont ceux qu'atteste le document en vigueur. Deux appareils hors ligne peuvent
    /// enregistrer chacun les leurs : les additionner compterait le même loyer deux fois.
    public func month(_ period: Period, home: Home) -> RentMonth? {
        let document = documents.current(homeID: home.id, period: period)
        return RentMonth(
            period: period, terms: home.lease.terms,
            payments: document?.request.payments ?? contents.payments[PaymentKey(homeID: home.id, period: period)] ?? [],
            document: document
        )
    }

    /// Combien de loyers sont dus pour ce mois, et combien sont reçus en entier.
    public func roundup(for period: Period) -> RentRoundup {
        let due = homes.compactMap { month(period, home: $0) }
        return RentRoundup(period: period, due: due.count, paid: due.filter(\.settlement.isFullyPaid).count)
    }

    // MARK: Lecture

    private func read() throws -> Contents {
        var contents = Contents()
        let properties = try context.fetch(FetchDescriptor<Property>(sortBy: [SortDescriptor(\.createdAt)]))
        contents.homes = properties.compactMap { property in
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
        let landlords = try landlords()
        contents.landlord = try landlords.first.map { landlord in
            LandlordRecord(
                identity: LandlordIdentity(
                    name: landlord.name,
                    kind: LandlordKind(rawValue: landlord.kindRaw) ?? .person,
                    address: PostalAddress(street: landlord.street, city: landlord.city)
                ),
                // Un second bailleur créé sans signature sur un autre iPhone ne fait pas perdre celle qui existe.
                signature: try landlords.lazy.compactMap(\.signatureBlobID).first.flatMap(blob)?.data
            )
        }
        contents.documents = try context.fetch(FetchDescriptor<IssuedDocument>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
            .compactMap(\.receipt)
        // Un ordre stable, pour que deux lectures identiques soient égales.
        let payments = try context.fetch(FetchDescriptor<Payment>(sortBy: [
            SortDescriptor(\.receivedOnKey), SortDescriptor(\.sourceRaw), SortDescriptor(\.amountCents)
        ]))
        contents.payments = payments.reduce(into: [:]) { result, payment in
            guard let homeID = payment.lease?.property?.id, let period = Period(key: payment.periodKey), let entry = payment.entry else { return }
            result[PaymentKey(homeID: homeID, period: period), default: []].append(entry)
        }
        contents.blobs = Set(try context.fetch(FetchDescriptor<ProtectedBlob>()).map(\.id))
        return contents
    }

    /// Sans contrainte d'unicité, deux appareils peuvent créer chacun un bailleur :
    /// le plus récemment modifié l'emporte.
    private func landlords() throws -> [Landlord] {
        try context.fetch(FetchDescriptor<Landlord>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))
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
        contents = try read()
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

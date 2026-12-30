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

/// Tout ce que l'app sait des logements et du bailleur. Les ViewModels lisent ses propriétés,
/// qui se mettent à jour après chaque enregistrement.
@MainActor
@Observable
public final class RentalStore {
    /// Les logements, dans l'ordre où ils ont été ajoutés.
    public private(set) var homes: [Home] = []
    public private(set) var landlord: LandlordRecord?

    @ObservationIgnored private let context: ModelContext

    public init(_ location: StorageLocation) throws {
        context = ModelContext(try Persistence.makeContainer(location))
        context.autosaveEnabled = false
        try reload()
    }

    /// Ajoute un logement, ou modifie celui qui porte cet identifiant.
    public func saveHome(id: UUID?, label: String, address: PostalAddress, lease details: LeaseDetails) throws {
        try commit {
            let property = try id.flatMap(property) ?? Property(id: UUID(), createdAt: .now)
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

    // MARK: Lecture

    private func reload() throws {
        let properties = try context.fetch(FetchDescriptor<Property>(sortBy: [SortDescriptor(\.createdAt)]))
        homes = properties.compactMap { property in
            property.latestLease?.details.map {
                Home(
                    id: property.id,
                    label: property.label,
                    address: PostalAddress(street: property.street, city: property.city),
                    lease: $0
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

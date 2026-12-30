import Foundation
import SwiftData

/// Version 1 du schéma, prête pour la base privée CloudKit.
///
/// Contraintes CloudKit respectées : chaque propriété a une valeur par défaut ou est optionnelle,
/// chaque relation est optionnelle, aucun `@Attribute(.unique)`.
/// Jours civils stockés en `Int` (`20270105`), périodes en `Int` (`202701`),
/// montants en centimes (`Int`). Les énumérations sont stockées par leur valeur brute.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        mainModels + protectedModels
    }

    /// Modèles du magasin principal (protection par défaut).
    static var mainModels: [any PersistentModel.Type] {
        [Landlord.self, Property.self, Lease.self, Payment.self, IssuedDocument.self]
    }

    /// Modèles du magasin protégé (`FileProtectionType.complete`) : signature et PDF.
    static var protectedModels: [any PersistentModel.Type] {
        [ProtectedBlob.self]
    }

    /// Le bailleur : une personne ou une SCI. Un seul par compte iCloud.
    @Model
    final class Landlord {
        var name: String = ""
        /// `person` ou `sci`.
        var kindRaw: String = "person"
        var street: String = ""
        var city: String = ""
        /// Identifiant du `ProtectedBlob` qui contient l'image PNG de la signature.
        var signatureBlobID: UUID?
        var updatedAt: Date = Date.distantPast

        init() {}
    }

    /// Un logement loué.
    @Model
    final class Property {
        var id: UUID = UUID()
        var label: String = ""
        var street: String = ""
        var city: String = ""
        var createdAt: Date = Date.distantPast

        @Relationship(deleteRule: .cascade, inverse: \Lease.property)
        var leases: [Lease]? = []

        init(id: UUID, createdAt: Date) {
            self.id = id
            self.createdAt = createdAt
        }
    }

    /// Un bail : les locataires et les conditions financières, pour une durée donnée.
    @Model
    final class Lease {
        var tenantNames: [String] = []
        var email: String?
        /// Date (jour civil) de l'accord exprès du locataire pour l'envoi par e-mail.
        var emailConsentOnKey: Int?
        var rentCents: Int = 0
        var chargesCents: Int = 0
        /// `provision` ou `flatRate`.
        var chargesKindRaw: String = "provision"
        var dueDay: Int = 1
        var startKey: Int = 0
        var endKey: Int?

        var property: Property?

        @Relationship(deleteRule: .cascade, inverse: \Payment.lease)
        var payments: [Payment]? = []

        /// Les documents émis ne sont jamais supprimés avec le bail : ils restent dans l'historique.
        @Relationship(deleteRule: .nullify, inverse: \IssuedDocument.lease)
        var documents: [IssuedDocument]? = []

        init() {}
    }

    /// Un versement reçu pour une période.
    @Model
    final class Payment {
        var periodKey: Int = 0
        var amountCents: Int = 0
        var receivedOnKey: Int = 0
        /// `tenant` ou `housingAid`.
        var sourceRaw: String = "tenant"

        var lease: Lease?

        init(periodKey: Int, amountCents: Int, receivedOnKey: Int, sourceRaw: String) {
            self.periodKey = periodKey
            self.amountCents = amountCents
            self.receivedOnKey = receivedOnKey
            self.sourceRaw = sourceRaw
        }
    }

    /// Un document émis. Il ne change plus jamais : une correction crée un nouveau document.
    @Model
    final class IssuedDocument {
        var id: UUID = UUID()
        var createdAt: Date = Date.distantPast
        /// `rentReceipt` ou `partialPaymentReceipt`.
        var kindRaw: String = "rentReceipt"
        var number: String = ""
        var periodKey: Int = 0
        var issuedOnKey: Int = 0
        /// Identifiant du `ProtectedBlob` qui contient le PDF.
        var pdfBlobID: UUID?
        /// La dernière remise : `emailed`, `drafted`, `printed` ou `shared`, et son jour civil.
        var deliveryRaw: String?
        var deliveredOnKey: Int?
        /// Numéro du document annulé et remplacé par celui-ci.
        var replacesNumber: String?
        /// Instantané JSON (`DocumentSnapshot`), figé à l'émission.
        var snapshot: Data?

        var lease: Lease?

        init(id: UUID, createdAt: Date) {
            self.id = id
            self.createdAt = createdAt
        }
    }

    /// Données sensibles (signature, PDF), rangées dans le magasin protégé.
    /// Reliées aux autres modèles par `id`, car SwiftData ne relie pas deux magasins.
    @Model
    final class ProtectedBlob {
        var id: UUID = UUID()
        @Attribute(.externalStorage)
        var data: Data?

        init(id: UUID, data: Data) {
            self.id = id
            self.data = data
        }
    }
}

typealias Landlord = SchemaV1.Landlord
typealias Property = SchemaV1.Property
typealias Lease = SchemaV1.Lease
typealias Payment = SchemaV1.Payment
typealias IssuedDocument = SchemaV1.IssuedDocument
typealias ProtectedBlob = SchemaV1.ProtectedBlob

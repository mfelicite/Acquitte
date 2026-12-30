import AcquitteCore
import Foundation
import SwiftData
import Testing
@testable import AcquitteData

@MainActor
@Suite("Enregistrement des logements et du bailleur")
struct RentalStoreTests {
    private let address = PostalAddress(street: " 12 rue des Lilas ", city: "69007 Lyon")

    private func lease(rent: Decimal = 650, tenant: String = "Hugo Lemaire") throws -> LeaseDetails {
        LeaseDetails(
            tenantNames: [tenant, "Awa Diallo"],
            email: "hugo.lemaire@example.fr",
            emailConsentOn: CivilDate(year: 2025, month: 9, day: 1),
            terms: LeaseTerms(
                rent: rent, charges: Decimal(string: "70.55")!, chargesKind: .flatRate, dueDay: 31,
                start: try #require(CivilDate(year: 2025, month: 9, day: 1)),
                end: CivilDate(year: 2027, month: 6, day: 15)
            )
        )
    }

    private func claire(_ name: String = "Claire Vasseur") -> LandlordIdentity {
        LandlordIdentity(name: name, kind: .person, address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon"))
    }

    @Test("Tout est relu à l'identique après avoir fermé l'app")
    func persists() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let signature = Data([1, 2, 3])
        do {
            let store = try RentalStore(.directory(folder))
            #expect(store.homes.isEmpty)
            #expect(store.landlord == nil)
            try store.saveHome(id: nil, label: " Studio des Lilas ", address: address, lease: lease())
            try store.saveLandlord(claire(), newSignature: signature)
        }
        let store = try RentalStore(.directory(folder))
        let home = try #require(store.homes.first)
        #expect(store.homes.count == 1)
        #expect(home.label == "Studio des Lilas")
        #expect(home.address == PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon"))
        #expect(try home.lease == lease())
        #expect(store.landlord == LandlordRecord(identity: claire(), signature: signature))
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "Protected/Protected.store").path()))
    }

    @Test("Modifier un logement ne le double pas, et garde l'ordre d'ajout")
    func edits() throws {
        let store = try RentalStore(.memory)
        try store.saveHome(id: nil, label: "Studio", address: address, lease: lease())
        try store.saveHome(id: nil, label: "Moulin", address: address, lease: lease(rent: 860))
        let studio = try #require(store.homes.first)
        try store.saveHome(id: studio.id, label: "Studio des Lilas", address: address, lease: lease(rent: 700))
        #expect(store.homes.map(\.label) == ["Studio des Lilas", "Moulin"])
        #expect(store.homes.map(\.lease.terms.rent) == [700, 860])
        #expect(store.homes.first?.id == studio.id)
    }

    @Test("Un seul bailleur ; sa signature reste quand on change seulement son adresse")
    func landlord() throws {
        let store = try RentalStore(.memory)
        try store.saveLandlord(claire(), newSignature: Data([1]))
        try store.saveLandlord(claire("Claire Martin"))
        #expect(store.landlord == LandlordRecord(identity: claire("Claire Martin"), signature: Data([1])))
        try store.saveLandlord(claire(), newSignature: Data([2]))
        #expect(store.landlord?.signature == Data([2]))
    }

    @Test("Schéma compatible avec CloudKit : tout est optionnel ou a une valeur par défaut, rien d'unique")
    func cloudKitCompatible() {
        for entity in Schema(versionedSchema: SchemaV1.self).entities {
            #expect(entity.uniquenessConstraints.isEmpty)
            for attribute in entity.attributes {
                #expect(attribute.isOptional || attribute.defaultValue != nil, "\(entity.name).\(attribute.name)")
            }
            for relationship in entity.relationships {
                #expect(relationship.isOptional, "\(entity.name).\(relationship.name)")
            }
        }
    }
}

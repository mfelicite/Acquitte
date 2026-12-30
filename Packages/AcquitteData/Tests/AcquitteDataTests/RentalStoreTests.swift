import AcquitteCore
import CoreData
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

    // MARK: Documents

    private func day(_ month: Int, _ day: Int) -> CivilDate { CivilDate(year: 2027, month: month, day: day)! }

    private func request(_ store: RentalStore, _ number: String, _ payments: [(Decimal, CivilDate)], replaces: ReplacedDocument? = nil) throws -> (ReceiptRequest, ReceiptContent) {
        let home = try #require(store.homes.first)
        let request = ReceiptRequest(
            number: number, issuedOn: try #require(payments.last).1, landlord: claire(), tenantNames: home.lease.tenantNames,
            propertyAddress: home.address, chargesKind: .flatRate,
            due: try #require(store.month(day(1, 1).period, home: home)).due,
            payments: payments.map { PaymentEntry(amount: $0.0, receivedOn: $0.1, source: .tenant) }, replaces: replaces
        )
        return (request, try ReceiptBuilder.content(for: request))
    }

    @Test("Un document, ses versements et son PDF sont relus à l'identique après fermeture")
    func documentsPersist() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let expected: [IssuedReceipt]
        do {
            let store = try RentalStore(.directory(folder))
            try store.saveHome(id: nil, label: "Studio", address: address, lease: lease())
            let (partial, partialContent) = try request(store, "2027-01-001", [(400, day(1, 5))])
            try store.issue(homeID: store.homes[0].id, request: partial, content: partialContent, pdf: Data([1]), delivery: DocumentDelivery(method: .printed, on: day(1, 5)))
            #expect(store.month(day(1, 1).period, home: store.homes[0])?.settlement.status == .partial)
            let (full, fullContent) = try request(store, "2027-01-002", [(400, day(1, 5)), (Decimal(string: "320.55")!, day(1, 12))])
            try store.issue(homeID: store.homes[0].id, request: full, content: fullContent, pdf: Data([2]), delivery: nil)
            expected = store.documents
        }
        let store = try RentalStore(.directory(folder))
        #expect(store.documents == expected)
        #expect(store.documents.map(\.number) == ["2027-01-002", "2027-01-001"])
        #expect(try store.documents.map { try store.pdf(documentID: $0.id) } == [Data([2]), Data([1])])
        let month = try #require(store.month(day(1, 1).period, home: store.homes[0]))
        #expect(month.settlement.status == .paid)
        #expect(month.payments.map(\.receivedOn) == [day(1, 5), day(1, 12)])
        #expect(month.document?.number == "2027-01-002")

        try store.recordDelivery(DocumentDelivery(method: .emailed, on: day(1, 13)), documentID: store.documents[0].id)
        #expect(store.documents[0].delivery == DocumentDelivery(method: .emailed, on: day(1, 13)))
        #expect(store.documents[0].content == expected[0].content)
    }

    @Test("Un numéro déjà pris est refusé, sans toucher aux versements")
    func numberTaken() throws {
        let store = try RentalStore(.memory)
        try store.saveHome(id: nil, label: "Studio", address: address, lease: lease())
        let id = store.homes[0].id
        let (first, content) = try request(store, "2027-01-001", [(400, day(1, 5))])
        try store.issue(homeID: id, request: first, content: content, pdf: Data([1]), delivery: nil)
        let (second, other) = try request(store, "2027-01-001", [(500, day(1, 5))])
        #expect(throws: RentalStoreError.numberTaken) {
            try store.issue(homeID: id, request: second, content: other, pdf: Data([1]), delivery: nil)
        }
        #expect(store.documents.count == 1)
        #expect(store.month(day(1, 1).period, home: store.homes[0])?.settlement.received == 400)
    }

    @Test("Changer le loyer ne change aucun document émis, ni le mois qu'il atteste")
    func rentChange() throws {
        let store = try RentalStore(.memory)
        try store.saveHome(id: nil, label: "Studio", address: address, lease: lease())
        let (full, content) = try request(store, "2027-01-001", [(Decimal(string: "720.55")!, day(1, 5))])
        try store.issue(homeID: store.homes[0].id, request: full, content: content, pdf: Data([1]), delivery: nil)
        try store.saveHome(id: store.homes[0].id, label: "Studio", address: address, lease: lease(rent: 800))
        #expect(store.documents[0].content == content)
        #expect(store.month(day(1, 1).period, home: store.homes[0])?.settlement.status == .paid)
        #expect(store.month(day(2, 1).period, home: store.homes[0])?.due.rent == 800)
    }

    @Test("L'accord pour l'e-mail s'enregistre sans toucher au reste du bail")
    func consent() throws {
        let store = try RentalStore(.memory)
        try store.saveHome(id: nil, label: "Studio", address: address, lease: lease())
        try store.saveEmailConsent(homeID: store.homes[0].id, email: "nouveau@example.fr", on: day(1, 5))
        var expected = try lease()
        expected.email = "nouveau@example.fr"
        expected.emailConsentOn = day(1, 5)
        #expect(store.homes[0].lease == expected)
        #expect(store.homes[0].delivery.canEmail)
    }

    // MARK: iCloud, simulé par deux magasins ouverts sur les mêmes fichiers

    private func onTwoPhones(_ body: (_ first: RentalStore, _ second: RentalStore) async throws -> Void) async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        try await body(try RentalStore(.directory(folder)), try RentalStore(.directory(folder)))
    }

    @Test("À l'annonce du système, un changement venu d'ailleurs s'affiche tout seul, signature comprise")
    func remoteChange() async throws {
        try await onTwoPhones { first, second in
            try first.saveLandlord(claire(), newSignature: Data([1]))
            try first.saveHome(id: nil, label: "Studio", address: address, lease: lease())
            #expect(second.homes.isEmpty)
            // Avec CloudKit, c'est Core Data qui poste cette annonce, plusieurs fois de suite.
            for _ in 0..<5 { NotificationCenter.default.post(name: .NSPersistentStoreRemoteChange, object: nil) }
            for _ in 0..<100 where second.homes.isEmpty || second.landlord?.signature == nil {
                try await Task.sleep(for: .milliseconds(50))
            }
            #expect(second.homes == first.homes)
            #expect(second.landlord == first.landlord)
            #expect(second.revision == 1)
        }
    }

    @Test("Relire sans changement ne signale rien ; une valeur modifiée ailleurs remplace l'ancienne")
    func refresh() async throws {
        try await onTwoPhones { first, second in
            try first.saveHome(id: nil, label: "Studio", address: address, lease: lease())
            second.refresh()
            let revision = second.revision
            second.refresh()
            #expect(second.revision == revision)
            try first.saveHome(id: first.homes[0].id, label: "Studio", address: address, lease: lease(rent: 700))
            second.refresh()
            #expect(second.homes[0].lease.terms.rent == 700)
            #expect(second.revision == revision + 1)
        }
    }

    @Test("Le même mois encaissé sur deux iPhone hors ligne : deux documents, un seul loyer compté")
    func issuedTwice() async throws {
        try await onTwoPhones { first, second in
            try first.saveHome(id: nil, label: "Studio", address: address, lease: lease())
            second.refresh()
            let paid = [(Decimal(string: "720.55")!, day(1, 5))]
            let (request, content) = try request(first, "2027-01-001", paid)
            try first.issue(homeID: first.homes[0].id, request: request, content: content, pdf: Data([1]), delivery: nil)
            // Le second n'a encore rien reçu : il attribue le même numéro.
            try second.issue(homeID: second.homes[0].id, request: request, content: content, pdf: Data([2]), delivery: nil)
            first.refresh()
            #expect(first.documents.count == 2)
            #expect(first.documents.allSatisfy(first.documents.hasDuplicateNumber))
            #expect(first.month(day(1, 1).period, home: first.homes[0])?.settlement.received == Decimal(string: "720.55"))
        }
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

    @Test("Deux bailleurs : le plus récent l'emporte, sans perdre la signature ; un PDF en retard finit par arriver")
    func mergedRecords() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try RentalStore(.directory(folder))
        try store.saveLandlord(claire(), newSignature: Data([1]))
        try store.saveHome(id: nil, label: "Studio", address: address, lease: lease())
        let (request, content) = try request(store, "2027-01-001", [(400, day(1, 5))])
        let id = try store.issue(homeID: store.homes[0].id, request: request, content: content, pdf: Data([7]), delivery: nil)

        // Ce que fait iCloud : un second bailleur, et un PDF qui n'est pas encore là.
        let cloud = ModelContext(try Persistence.makeContainer(.directory(folder)))
        let other = Landlord()
        other.name = "Claire Martin"
        other.updatedAt = .now.addingTimeInterval(60)
        cloud.insert(other)
        let blobID = try #require(try cloud.fetch(FetchDescriptor<IssuedDocument>()).first?.pdfBlobID)
        for blob in try cloud.fetch(FetchDescriptor<ProtectedBlob>()) where blob.id == blobID { cloud.delete(blob) }
        try cloud.save()
        store.refresh()
        #expect(store.landlord?.identity.name == "Claire Martin")
        #expect(store.landlord?.signature == Data([1]))
        #expect(try store.pdf(documentID: id) == nil)

        let revision = store.revision
        cloud.insert(ProtectedBlob(id: blobID, data: Data([7])))
        try cloud.save()
        store.refresh()
        #expect(store.revision == revision + 1)
        #expect(try store.pdf(documentID: id) == Data([7]))
    }
}

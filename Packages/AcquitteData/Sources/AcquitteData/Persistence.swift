import Foundation
import SwiftData

/// Où vivent les données.
public enum StorageLocation: Sendable {
    /// Sur l'appareil.
    case device
    /// En mémoire : aperçus et tests.
    case memory
    /// Dans un dossier donné : tests de relecture.
    case directory(URL)
}

/// Construit le conteneur SwiftData, à deux magasins.
///
/// - `Main.store` : bailleur, logements, baux, versements, documents. Protection par défaut d'iOS,
///   pour que les rappels marchent appareil verrouillé.
/// - `Protected/Protected.store` : signature et PDF, dans un dossier en `FileProtectionType.complete`,
///   dont les fichiers héritent.
///
/// La synchronisation iCloud s'activera ici, avec la capacité du projet.
///
/// Tant que l'app n'est pas publiée, la version 1 du schéma peut encore gagner des champs : SwiftData
/// met alors la base à jour tout seul. Après la publication, chaque changement passera par un
/// `SchemaV2` et un plan de migration.
enum Persistence {
    static func makeContainer(_ location: StorageLocation) throws -> ModelContainer {
        let mainSchema = Schema(SchemaV1.mainModels)
        let protectedSchema = Schema(SchemaV1.protectedModels)
        let configurations: [ModelConfiguration]
        switch location {
        case .memory:
            configurations = [
                ModelConfiguration("Main", schema: mainSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none),
                ModelConfiguration("Protected", schema: protectedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            ]
        case .device:
            configurations = try onDisk(in: .applicationSupportDirectory.appending(path: "Stores", directoryHint: .isDirectory))
        case .directory(let url):
            configurations = try onDisk(in: url)
        }
        return try ModelContainer(
            for: Schema(versionedSchema: SchemaV1.self),
            configurations: configurations
        )

        func onDisk(in root: URL) throws -> [ModelConfiguration] {
            let protected = root.appending(path: "Protected", directoryHint: .isDirectory)
            let attributes: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.complete]
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: protected, withIntermediateDirectories: true)
            try FileManager.default.setAttributes(attributes, ofItemAtPath: protected.path(percentEncoded: false))
            return [
                ModelConfiguration("Main", schema: mainSchema, url: root.appending(path: "Main.store"), cloudKitDatabase: .none),
                ModelConfiguration("Protected", schema: protectedSchema, url: protected.appending(path: "Protected.store"), cloudKitDatabase: .none)
            ]
        }
    }
}

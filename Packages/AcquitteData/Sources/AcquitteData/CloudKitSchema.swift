#if DEBUG
import CoreData
import SwiftData

/// Crée le schéma complet dans l'environnement de développement de CloudKit (argument
/// `-cloudkit-schema`, jamais dans l'app publiée), selon la méthode d'Apple pour SwiftData.
/// Il faut un compte iCloud. Le passage en production se fait ensuite à la main, dans la console CloudKit.
public enum CloudKitSchema {
    public static func initialize() throws {
        try initialize(SchemaV1.mainModels, in: CloudContainer.main)
        try initialize(SchemaV1.protectedModels, in: CloudContainer.protected)
    }

    /// Avec une base temporaire : les vraies données ne sont pas ouvertes.
    private static func initialize(_ models: [any PersistentModel.Type], in containerID: String) throws {
        guard let model = NSManagedObjectModel.makeManagedObjectModel(for: models) else { return }
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try autoreleasepool {
            let description = NSPersistentStoreDescription(url: folder.appending(path: "Schema.store"))
            description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(containerIdentifier: containerID)
            description.shouldAddStoreAsynchronously = false
            let container = NSPersistentCloudKitContainer(name: "Schema", managedObjectModel: model)
            container.persistentStoreDescriptions = [description]
            var failure: (any Error)?
            container.loadPersistentStores { _, error in failure = error }
            if let failure { throw failure }
            defer {
                for store in container.persistentStoreCoordinator.persistentStores {
                    try? container.persistentStoreCoordinator.remove(store)
                }
            }
            try container.initializeCloudKitSchema()
        }
    }
}
#endif

// swift-tools-version: 6.0
import PackageDescription

/// Règles métier d'Acquitte : dates civiles, calculs, montants en lettres, contenu des documents.
/// Ce package n'importe ni SwiftUI ni la couche de données. La date du jour et le calendrier
/// lui sont toujours passés en paramètre.
let package = Package(
    name: "AcquitteCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "AcquitteCore", targets: ["AcquitteCore"])
    ],
    targets: [
        .target(name: "AcquitteCore"),
        .testTarget(name: "AcquitteCoreTests", dependencies: ["AcquitteCore"])
    ]
)

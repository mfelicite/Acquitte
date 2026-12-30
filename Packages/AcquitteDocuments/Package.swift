// swift-tools-version: 6.0
import PackageDescription

/// Les documents remis au locataire : leur mise en page et leur PDF.
/// Le texte vient tout fait d'`AcquitteCore` ; ce package ne fait que l'afficher.
let package = Package(
    name: "AcquitteDocuments",
    defaultLocalization: "fr",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "AcquitteDocuments", targets: ["AcquitteDocuments"])
    ],
    dependencies: [
        .package(path: "../AcquitteCore"),
        .package(path: "../AcquitteDesign")
    ],
    targets: [
        .target(name: "AcquitteDocuments", dependencies: ["AcquitteCore", "AcquitteDesign"]),
        .testTarget(name: "AcquitteDocumentsTests", dependencies: ["AcquitteDocuments"])
    ]
)

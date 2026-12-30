// swift-tools-version: 6.0
import PackageDescription

/// Les données d'Acquitte : schéma SwiftData, stockage protégé, et le magasin que lisent les écrans.
/// Les modèles SwiftData ne sortent pas du package : l'app ne voit que les types d'`AcquitteCore`.
let package = Package(
    name: "AcquitteData",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "AcquitteData", targets: ["AcquitteData"])
    ],
    dependencies: [
        .package(path: "../AcquitteCore")
    ],
    targets: [
        .target(name: "AcquitteData", dependencies: ["AcquitteCore"]),
        .testTarget(name: "AcquitteDataTests", dependencies: ["AcquitteData"])
    ]
)

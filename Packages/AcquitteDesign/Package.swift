// swift-tools-version: 6.0
import PackageDescription

/// Le design system d'Acquitte : couleurs, espacements, styles de texte et composants partagés.
/// Ce package ne connaît ni les règles métier ni les données.
let package = Package(
    name: "AcquitteDesign",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "AcquitteDesign", targets: ["AcquitteDesign"])
    ],
    targets: [
        .target(name: "AcquitteDesign"),
        .testTarget(name: "AcquitteDesignTests", dependencies: ["AcquitteDesign"])
    ]
)

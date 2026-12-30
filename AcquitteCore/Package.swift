// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AcquitteCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "AcquitteCore", targets: ["AcquitteCore"]),
    ],
    targets: [
        .target(name: "AcquitteCore"),
        .testTarget(name: "AcquitteCoreTests", dependencies: ["AcquitteCore"]),
    ]
)

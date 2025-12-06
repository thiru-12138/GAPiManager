// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "GAPiManager",
    platforms: [
        .iOS(.v15),
        .macOS(.v15),
        .tvOS(.v15),
        .watchOS(.v8)
    ],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "GAPiManager",
            targets: ["GAPiManager"]),
    ],
    dependencies: [
        // Add your SPM dependency here
        .package(url: "https://github.com/thiru-12138/GSSLPinning.git", from: "1.0.0")
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "GAPiManager",
            dependencies: [.product(name: "GSSLPinning", package: "GSSLPinning")]
        ),
        .testTarget(
            name: "GAPiManagerTests",
            dependencies: ["GAPiManager"]
        ),
    ]
)

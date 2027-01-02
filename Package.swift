// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "synchronizer",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Synchronizer", targets: ["Synchronizer"]),
        .library(name: "Synchronizer Test Support", targets: ["Synchronizer Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/finite", branch: "main"),
        .package(url: "https://github.com/rule-codes/kernel", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Synchronizer",
            dependencies: [
                .product(name: "Finite", package: "finite"),
                .product(name: "Kernel", package: "kernel"),
            ]
        ),
        .target(
            name: "Synchronizer Test Support",
            dependencies: [
                .target(name: "Synchronizer"),
                .product(name: "Kernel Thread", package: "kernel"),
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Synchronizer Tests",
            dependencies: [
                .target(name: "Synchronizer"),
                .target(name: "Synchronizer Test Support"),
                .product(name: "Kernel Thread", package: "kernel"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}

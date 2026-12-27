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
        .library(name: "Synchronizer", targets: ["Synchronizer"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/finite", branch: "main"),
        .package(url: "https://github.com/rule-codes/kernel", branch: "main"),
    ],
    targets: [
        .target(
            name: "Synchronizer",
            dependencies: [
                .product(name: "Finite", package: "finite"),
                .product(name: "Kernel", package: "kernel"),
            ]
        ),
        .testTarget(
            name: "Synchronizer Tests",
            dependencies: [
                .target(name: "Synchronizer"),
                .product(name: "Kernel Thread", package: "kernel"),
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

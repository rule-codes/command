// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "command",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Command", targets: ["Command"]),
        .library(name: "Command Test Support", targets: ["Command Test Support"]),
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/argument",
            branch: "main",
            traits: ["Diagnostic", "Tagged", "Finite", "Text", "Index"]
        ),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(url: "https://github.com/rule-codes/text", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/ieee-1003", branch: "main"),
        .package(url: "https://github.com/rule-codes/serializer", branch: "main"),
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
    ],
    targets: [
        .target(
            name: "Command",
            dependencies: [
                .product(name: "Argument", package: "argument"),
                .product(name: "Index", package: "index"),
                .product(name: "Text", package: "text"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "IEEE_1003", package: "ieee-1003"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "Environment", package: "environment"),
                .product(name: "Process", package: "process"),
            ]
        ),
        .target(
            name: "Command Test Support",
            dependencies: [
                .target(name: "Command"),
                .product(name: "Argument Test Support", package: "argument"),
                .product(name: "IEEE_1003 Test Support", package: "ieee-1003"),
                .product(name: "Environment", package: "environment"),
            ],
            path: "Tests/Support",
            exclude: ["Runner Helper"]
        ),
        .executableTarget(
            name: "command-runner-helper",
            dependencies: [.target(name: "Command")],
            path: "Tests/Support/Runner Helper"
        ),
        .testTarget(
            name: "Command Tests",
            dependencies: [.target(name: "Command Test Support")]
        ),
        .testTarget(
            name: "Command Integration Tests",
            dependencies: [
                .target(name: "Command Test Support"),
                .target(name: "command-runner-helper"),
                .product(name: "Process", package: "process"),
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

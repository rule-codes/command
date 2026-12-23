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
        .library(name: "Command Interface", targets: ["Command Interface"]),
    ],
    traits: [
        .trait(
            name: "Interface",
            description: "Command Interface: the subcommands of a command from an interface of interface and an implementation of it"
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/argument",
            branch: "main",
            traits: ["Diagnostic", "Tagged", "Finite", "Text", "Index"]
        ),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(url: "https://github.com/rule-codes/text", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9945", branch: "main", traits: ["UtilitySyntax"]),
        .package(url: "https://github.com/rule-codes/serializer", branch: "main"),
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/finite", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main", traits: ["Macros", "Operation"]),
        .package(url: "https://github.com/rule-codes/iso-9899", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/operation", branch: "main"),
        .package(url: "https://github.com/rule-codes/kernel", branch: "main"),
    ],
    targets: [
        .target(
            name: "Command",
            dependencies: [
                .product(name: "Argument", package: "argument"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Index", package: "index"),
                .product(name: "Text", package: "text"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "ISO 9945 Utility Syntax", package: "iso-9945"),
                .product(name: "Serializer", package: "serializer"),
                .product(name: "Environment", package: "environment"),
                .product(name: "Process", package: "process"),
                .product(name: "ISO 9899", package: "iso-9899"),
            ]
        ),
        .target(
            name: "Command Interface",
            dependencies: [
                .target(name: "Command"),
                .product(name: "Argument", package: "argument", condition: .when(traits: ["Interface"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "JSON Operation", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Interface"])),
                .product(name: "Operation", package: "operation", condition: .when(traits: ["Interface"])),
                .product(name: "Process", package: "process", condition: .when(traits: ["Interface"])),
            ]
        ),
        .executableTarget(
            name: "command-runner-helper",
            dependencies: [.target(name: "Command")],
            path: "Tests/Support/Runner Helper"
        ),
        .testTarget(
            name: "Command Tests",
            dependencies: [
                .target(name: "Command"),
                .product(name: "Argument Test Support", package: "argument"),
            ]
        ),
        .testTarget(
            name: "Command Integration Tests",
            dependencies: [
                .target(name: "Command"),
                .product(name: "Argument Test Support", package: "argument"),
                .target(name: "command-runner-helper"),
                .product(name: "Process", package: "process"),
                .product(name: "Environment", package: "environment"),
                .product(name: "Finite", package: "finite"),
            ]
        ),
        .testTarget(
            name: "Command Interface Tests",
            dependencies: [
                .target(name: "Command"),
                .target(name: "Command Interface"),
                .product(name: "Environment", package: "environment", condition: .when(traits: ["Interface"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Interface"])),
                .product(name: "Kernel", package: "kernel", condition: .when(traits: ["Interface"])),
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

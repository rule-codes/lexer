// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "lexer",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "Lexer",
            targets: ["Lexer"]
        ),
        .library(
            name: "Lexer Test Support",
            targets: ["Lexer Test Support"]
        ),
    ],
    traits: [
        .trait(
            name: "Token",
            description: "Swift language token scanning"
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/token",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/ascii",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/byte",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/span",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/text",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/difference", branch: "main", traits: ["Tagged"]),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
    ],
    targets: [
        .target(
            name: "Lexer",
            dependencies: [
                .product(name: "Token", package: "token", condition: .when(traits: ["Token"])),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Span", package: "span"),
                .product(name: "Text", package: "text"),
                .product(name: "Difference", package: "difference"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Cardinal", package: "cardinal"),
            ]
        ),
        .target(
            name: "Lexer Test Support",
            dependencies: [
                .target(name: "Lexer"),
                .product(name: "Byte Test Support", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Text", package: "text"),
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Lexer Tests",
            dependencies: [
                .target(name: "Lexer"),
                .target(name: "Lexer Test Support"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Text", package: "text"),
                .product(name: "Token", package: "token", condition: .when(traits: ["Token"])),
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

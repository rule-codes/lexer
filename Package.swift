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
            name: "Lexer Standard Library Integration",
            targets: ["Lexer Standard Library Integration"]
        ),
    ],
    traits: [
        .trait(
            name: "LexerStandardLibraryIntegration",
            description: "Lexer Standard Library Integration and the dependencies only it needs"
        ),
        .trait(
            name: "Token",
            description: "Swift language token scanning"
        ),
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
            url: "https://github.com/rule-codes/cursor",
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
        .package(
            url: "https://github.com/rule-codes/affine",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/difference", branch: "main", traits: ["Tagged"]),
        .package(url: "https://github.com/rule-codes/memory", branch: "main", traits: ["Cursor"]),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
    ],
    targets: [
        .target(
            name: "Lexer",
            dependencies: [
                .product(name: "Token", package: "token"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Span", package: "span"),
                .product(name: "Text", package: "text"),
                .product(name: "Affine", package: "affine"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Difference", package: "difference"),
                .product(name: "Ordinal", package: "ordinal"),
            ]
        ),
        .target(
            name: "Lexer Standard Library Integration",
            dependencies: [
                .target(name: "Lexer"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Text", package: "text"),
            ]
        ),
        .testTarget(
            name: "Lexer Tests",
            dependencies: [
                .target(name: "Lexer"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Text", package: "text"),
                .product(name: "Token", package: "token"),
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

// swift-tools-version: 6.4
import PackageDescription

let typeCheckBudgetMS = Context.environment["AEMI_TYPECHECK_BUDGET_MS"].flatMap { Int($0) } ?? 100
let testTypeCheckBudgetMS = max(300, typeCheckBudgetMS)
let timingFlags: [SwiftSetting] = [
    .unsafeFlags([
        "-Xfrontend", "-warn-long-function-bodies=\(typeCheckBudgetMS)",
        "-Xfrontend", "-warn-long-expression-type-checking=\(typeCheckBudgetMS)"
    ])
]

let testTimingFlags: [SwiftSetting] = [
    .unsafeFlags([
        "-Xfrontend", "-warn-long-function-bodies=\(testTypeCheckBudgetMS)",
        "-Xfrontend", "-warn-long-expression-type-checking=\(testTypeCheckBudgetMS)",
        "-enable-actor-data-race-checks"
    ])
]

let strictSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .treatAllWarnings(as: .error),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault")
]

let kernelSettings: [SwiftSetting] = strictSettings + timingFlags + [.strictMemorySafety()]
let testSettings: [SwiftSetting] = strictSettings + testTimingFlags

let package = Package(
    name: "AemiSeatbelt",
    platforms: [.macOS(.v15), .iOS(.v18), .tvOS(.v18), .watchOS(.v11), .visionOS(.v2)],
    products: [
        .library(name: "AemiSeatbelt", targets: ["AemiSeatbelt"]),
        .executable(name: "sbpl-lex", targets: ["sbpl-lex"]),
        .executable(name: "sbpl-convert", targets: ["sbpl-convert"])
    ],
    dependencies: [
        .package(url: "https://github.com/g-cqd/Aemi.git", from: "0.1.14"),
        .package(url: "https://github.com/g-cqd/AemiJSON.git", from: "0.2.12"),
        .package(url: "https://github.com/g-cqd/AemiLisp.git", from: "0.2.1"),
        .package(url: "https://github.com/g-cqd/AemiRegex.git", from: "0.1.3"),
        .package(url: "https://github.com/g-cqd/Contracts.git", from: "0.2.8")
    ],
    targets: [
        .target(
            name: "AemiSeatbelt",
            dependencies: [
                .product(name: "AemiLisp", package: "AemiLisp"),
                .product(name: "AemiKernel", package: "Aemi"),
                .product(name: "AemiText", package: "Aemi"),
                .product(name: "AemiInterner", package: "Aemi"),
                .product(name: "AemiJSON", package: "AemiJSON"),
                .product(name: "AemiRegex", package: "AemiRegex"),
                .product(name: "Contracts", package: "Contracts")
            ],
            swiftSettings: kernelSettings
        ),
        .executableTarget(
            name: "sbpl-lex",
            dependencies: [
                "AemiSeatbelt",
                .product(name: "AemiLisp", package: "AemiLisp"),
                .product(name: "AemiText", package: "Aemi")
            ],
            swiftSettings: kernelSettings
        ),
        .executableTarget(
            name: "sbpl-convert",
            dependencies: [
                "AemiSeatbelt",
                .product(name: "AemiLisp", package: "AemiLisp")
            ],
            swiftSettings: kernelSettings
        ),
        .testTarget(
            name: "AemiSeatbeltTests",
            dependencies: [
                "AemiSeatbelt",
                .product(name: "AemiLisp", package: "AemiLisp"),
                .product(name: "AemiJSON", package: "AemiJSON")
            ],
            resources: [.copy("Fixtures")],
            swiftSettings: testSettings
        )
    ]
)

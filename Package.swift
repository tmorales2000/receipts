// swift-tools-version: 6.2
// Receipts — local-first research agent. See docs/agent-spec.md.
//
// Dependencies are added in the phase that first needs them (agent-spec.md §14):
//   Phase 4: mlx-swift-lm (MLXProvider)
//   Phase 7: hummingbird (receiptsd HTTP), swift-sdk (MCP)
// Phase 1 keeps the graph minimal so `swift build` and `swift test` work from day one.

import PackageDescription

let package = Package(
    name: "Receipts",
    platforms: [
        .macOS("27.0"),
        .iOS("27.0"),
    ],
    products: [
        .library(name: "ReceiptsKit", targets: ["ReceiptsCore", "ReceiptsData", "ReceiptsModels"]),
        .executable(name: "receipts", targets: ["receipts"]),
        .executable(name: "receiptsd", targets: ["receiptsd"]),
        .executable(name: "ReceiptsBench", targets: ["ReceiptsBench"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0"),
    ],
    targets: [
        // Library
        .target(name: "ReceiptsCore"),
        .target(name: "ReceiptsData", dependencies: ["ReceiptsCore"]),
        .target(name: "ReceiptsModels", dependencies: ["ReceiptsCore"]),

        // Executables
        .executableTarget(
            name: "receipts",
            dependencies: [
                "ReceiptsCore", "ReceiptsData", "ReceiptsModels",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .executableTarget(
            name: "receiptsd",
            dependencies: [
                "ReceiptsCore", "ReceiptsData", "ReceiptsModels",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .executableTarget(
            name: "ReceiptsBench",
            dependencies: [
                "ReceiptsCore", "ReceiptsData", "ReceiptsModels",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            path: "Bench/Sources/ReceiptsBench"
        ),

        // Tests (Swift Testing)
        .testTarget(name: "ReceiptsCoreTests", dependencies: ["ReceiptsCore"]),
        .testTarget(name: "ReceiptsDataTests", dependencies: ["ReceiptsData"]),
        .testTarget(name: "ReceiptsModelsTests", dependencies: ["ReceiptsModels"]),
    ]
)

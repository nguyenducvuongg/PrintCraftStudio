// swift-tools-version: 6.0
import PackageDescription

let swift6Settings: [SwiftSetting] = [
    .swiftLanguageMode(.v6)
]

let package = Package(
    name: "PrintCraftStudio",
    defaultLocalization: "vi",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "PrintCraftCore", targets: ["PrintCraftCore"]),
        .library(name: "PrintCraftShop", targets: ["PrintCraftShop"]),
        .library(name: "PrintCraft2DEngine", targets: ["PrintCraft2DEngine"]),
        .library(name: "PrintCraftAI", targets: ["PrintCraftAI"]),
        .library(name: "PrintCraft3DBridge", targets: ["PrintCraft3DBridge"]),
        .executable(name: "PrintCraftApp", targets: ["PrintCraftApp"])
    ],
    dependencies: [
        // shortcut: mlx-swift Metal shaders require xcodebuild; Task 12 uses SeedVR2InferenceBackend protocol
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.0.0")
    ],
    targets: [
        .target(
            name: "PrintCraftCore",
            swiftSettings: swift6Settings
        ),
        .target(
            name: "PrintCraftShop",
            dependencies: [
                "PrintCraftCore",
                .product(name: "GRDB", package: "GRDB.swift")
            ],
            swiftSettings: swift6Settings
        ),
        .target(
            name: "PrintCraft2DEngine",
            dependencies: ["PrintCraftCore"],
            resources: [.copy("Resources/SeasonalFrames")],
            swiftSettings: swift6Settings
        ),
        .target(
            name: "PrintCraftAI",
            dependencies: ["PrintCraftCore"],
            swiftSettings: swift6Settings
        ),
        .target(
            name: "PrintCraft3DBridge",
            dependencies: ["PrintCraftCore"],
            swiftSettings: swift6Settings
        ),
        .executableTarget(
            name: "PrintCraftApp",
            dependencies: [
                "PrintCraftCore",
                "PrintCraftShop",
                "PrintCraft2DEngine",
                "PrintCraftAI",
                "PrintCraft3DBridge"
            ],
            resources: [.process("Resources")],
            swiftSettings: swift6Settings
        ),
        .testTarget(
            name: "PrintCraftCoreTests",
            dependencies: ["PrintCraftCore"],
            swiftSettings: swift6Settings
        ),
        .testTarget(
            name: "PrintCraftShopTests",
            dependencies: ["PrintCraftShop", "PrintCraftCore"],
            swiftSettings: swift6Settings
        ),
        .testTarget(
            name: "PrintCraft2DEngineTests",
            dependencies: ["PrintCraft2DEngine", "PrintCraftCore"],
            swiftSettings: swift6Settings
        ),
        .testTarget(
            name: "PrintCraftAITests",
            dependencies: ["PrintCraftAI", "PrintCraftCore"],
            swiftSettings: swift6Settings
        ),
        .testTarget(
            name: "PrintCraft3DBridgeTests",
            dependencies: ["PrintCraft3DBridge", "PrintCraftCore"],
            swiftSettings: swift6Settings
        )
    ],
    swiftLanguageModes: [.v6]
)

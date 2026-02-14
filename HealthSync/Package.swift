// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "HealthSync",
    platforms: [
        .iOS(.v17) // HealthKit modern features often require recent iOS versions
    ],
    products: [
        .executable(
            name: "HealthSync",
            targets: ["HealthSync"]
        ),
        .library(
            name: "HealthSyncCore",
            targets: ["HealthSyncCore"]
        )
    ],
    targets: [
        // Executable Target: App
        // Note: Ensure an entry point (file with @main) exists in the App directory.
        .executableTarget(
            name: "HealthSync",
            dependencies: [
                "HealthSyncConfig",
                "HealthSyncCore",
                "HealthSyncModels",
                "HealthSyncUtilities"
            ],
            path: "App"
        ),

        // Core Logic
        .target(
            name: "HealthSyncCore",
            dependencies: [
                "HealthSyncConfig",
                "HealthSyncModels",
                "HealthSyncUtilities"
            ],
            path: "Core"
        ),

        // Configuration & Constants
        .target(
            name: "HealthSyncConfig",
            dependencies: [],
            path: "Config"
        ),

        // Data Models
        .target(
            name: "HealthSyncModels",
            dependencies: ["HealthSyncConfig"],
            path: "Models"
        ),

        // Utilities & Helpers
        .target(
            name: "HealthSyncUtilities",
            dependencies: [],
            path: "Utilities"
        ),

        // Widget Extension
        // Note: Widgets are typically separate targets in Xcode. 
        // In a pure Swift package, this is defined as a library or executable depending on usage.
        .target(
            name: "HealthSyncWidget",
            dependencies: ["HealthSyncCore", "HealthSyncConfig"],
            path: "Widget"
        )
    ]
)

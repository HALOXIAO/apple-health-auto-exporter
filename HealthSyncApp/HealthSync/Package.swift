// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "HealthSync",
    platforms: [
        .iOS(.v17),
        .macOS(.v14) // For development/testing on macOS
    ],
    products: [
        // Views library for iOS App UI
        .library(
            name: "HealthSyncViews",
            targets: ["HealthSyncViews"]
        ),
        // Library for iOS App integration
        .library(
            name: "HealthSyncKit",
            targets: [
                "HealthSyncViews",
                "HealthSyncCore",
                "HealthSyncConfig",
                "HealthSyncModels",
                "HealthSyncUtilities"
            ]
        ),
        // Individual libraries for granular imports
        .library(
            name: "HealthSyncCore",
            targets: ["HealthSyncCore"]
        ),
        .library(
            name: "HealthSyncConfig",
            targets: ["HealthSyncConfig"]
        ),
        .library(
            name: "HealthSyncModels",
            targets: ["HealthSyncModels"]
        ),
        .library(
            name: "HealthSyncUtilities",
            targets: ["HealthSyncUtilities"]
        )
    ],
    targets: [
        // App Views (SwiftUI Views for iOS integration)
        .target(
            name: "HealthSyncViews",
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
        ),

        // MARK: - Test Targets

        // Unit Tests
        .testTarget(
            name: "HealthSyncTests",
            dependencies: [
                "HealthSyncCore",
                "HealthSyncConfig",
                "HealthSyncModels",
                "HealthSyncUtilities"
            ],
            path: "Tests/HealthSyncTests"
        )
    ]
)

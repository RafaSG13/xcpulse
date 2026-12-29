// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "xcpulse",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "xcpulse", targets: ["xcpulse"]),
        .executable(name: "XcpulseBar", targets: ["XcpulseBar"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.8.2")
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .executableTarget(
            name: "xcpulse",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                "PulseAnalysis",
                "PulseFormat",
                "PulseSim",
                "PulseStore",
                "PulseSystem",
                "PulseXcode",
            ],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
        .executableTarget(
            name: "XcpulseBar",
            dependencies: [
                "PulseAnalysis",
                "PulseFormat",
                "PulseModel",
                "PulseSim",
                "PulseStore",
                "PulseXcode",
            ],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
        .target(name: "PulseAnalysis", dependencies: ["PulseModel"]),
        .target(name: "PulseFormat", dependencies: ["PulseModel"]),
        .target(name: "PulseModel"),
        .target(name: "PulseSim", dependencies: ["PulseSystem"]),
        .testTarget(
            name: "PulseSimTests",
            dependencies: ["PulseSim", "PulseSystem"],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
        .target(name: "PulseStore", dependencies: ["PulseModel"]),
        .target(name: "PulseSystem"),
        .testTarget(
            name: "PulseSystemTests",
            dependencies: ["PulseSystem"],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
        .testTarget(
            name: "PulseModelTests",
            dependencies: ["PulseModel"],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
        .target(name: "PulseXcode", dependencies: ["PulseModel", "PulseSystem"]),
        .testTarget(
            name: "PulseXcodeTests",
            dependencies: ["PulseXcode", "PulseModel", "PulseSystem"],
            resources: [.copy("Fixtures")],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
        .testTarget(
            name: "PulseFormatTests",
            dependencies: ["PulseFormat", "PulseModel"],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
        .testTarget(
            name: "PulseAnalysisTests",
            dependencies: ["PulseAnalysis", "PulseModel"],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
        .testTarget(
            name: "PulseStoreTests",
            dependencies: ["PulseStore"],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")],
        ),
    ]
)

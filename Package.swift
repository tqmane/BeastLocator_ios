// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BeastLocator",
    defaultLocalization: "ja",
    platforms: [
        .iOS("16.4"),
    ],
    products: [
        .library(
            name: "BeastLocator",
            targets: ["BeastLocator"]
        ),
        .library(
            name: "BeastLocatorWidget",
            targets: ["BeastLocatorWidget"]
        ),
    ],
    targets: [
        .target(
            name: "BeastLocatorShared"
        ),
        .target(
            name: "BeastLocator",
            dependencies: ["BeastLocatorShared"],
            resources: [.process("Resources")]
        ),
        .target(
            name: "BeastLocatorWidget",
            dependencies: ["BeastLocatorShared"],
            resources: [.process("Resources")]
        ),
    ]
)

// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "SuperIAYarsy",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "SuperIAYarsy",
            targets: ["SuperIAYarsy"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-composable-architecture.git", from: "1.9.0"),
        .package(url: "https://github.com/pointfreeco/swift-clocks.git", from: "1.0.0"),
        .package(url: "https://github.com/pointfreeco/swift-concurrency-extras.git", from: "1.0.0"),
        .package(url: "https://github.com/apple/swift-collections.git", from: "1.0.0"),
        .package(url: "https://github.com/pointfreeco/swift-identified-collections.git", from: "1.0.0"),
        .package(url: "https://github.com/pointfreeco/swift-custom-dump.git", from: "1.0.0"),
        .package(url: "https://github.com/SwiftyBeaver/SwiftyBeaver.git", from: "2.0.0"),
        .package(url: "https://github.com/pointfreeco/swift-url-routing.git", from: "0.6.0"),
        .package(url: "https://github.com/superwall/Superwall-iOS.git", from: "4.0.0"),
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing.git", from: "1.15.0")
    ],
    targets: [
        .target(
            name: "SuperIAYarsy",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Clocks", package: "swift-clocks"),
                .product(name: "ConcurrencyExtras", package: "swift-concurrency-extras"),
                .product(name: "Collections", package: "swift-collections"),
                .product(name: "IdentifiedCollections", package: "swift-identified-collections"),
                .product(name: "CustomDump", package: "swift-custom-dump"),
                .product(name: "SwiftyBeaver", package: "SwiftyBeaver"),
                .product(name: "URLRouting", package: "swift-url-routing"),
                .product(name: "SuperwallKit", package: "Superwall-iOS")
            ]
        ),
        .testTarget(
            name: "SuperIAYarsyTests",
            dependencies: [
                "SuperIAYarsy",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing")
            ]
        )
    ]
)

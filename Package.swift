// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WhopTTP",
    platforms: [
        .iOS(.v18),
    ],
    products: [
        .library(
            name: "WhopTTP",
            targets: ["WhopTTPBootstrap"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/whopio/ttp-core-swift.git", .upToNextMajor(from: "1.3.1")),
        .package(url: "https://github.com/stripe/stripe-terminal-ios-spm.git", exact: "6.0.0"),
    ],
    targets: [
        .target(
            name: "WhopTTPBootstrap",
            dependencies: [
                "WhopTTPFramework",
                .product(name: "WhopTTPCore", package: "ttp-core-swift"),
                .product(name: "StripeTerminal", package: "stripe-terminal-ios-spm"),
            ],
            path: "Sources"
        ),
        .binaryTarget(
            name: "WhopTTPFramework",
            url: "https://github.com/whopio/ttp-swift/releases/download/1.3.1/WhopTTP.xcframework.zip",
            checksum: "305092b3bddc82203ce3b2f22659898aa4acc7e35066636d54d3e851176c7da9"
        ),
    ],
    swiftLanguageModes: [.v5]
)

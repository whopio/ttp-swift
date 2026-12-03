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
        .package(url: "https://github.com/whopio/ttp-core-swift.git", .upToNextMajor(from: "1.0.0")),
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
            url: "https://github.com/whopio/ttp-swift/releases/download/1.0.0/WhopTTP.xcframework.zip",
            checksum: "ecc4cf152b681e2b97a3b51a6bf2698df44cce9b474cc7cb031b05b410c96644"
        ),
    ],
    swiftLanguageModes: [.v5]
)

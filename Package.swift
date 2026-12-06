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
        .package(url: "https://github.com/whopio/ttp-core-swift.git", .upToNextMajor(from: "1.1.0")),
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
            url: "https://github.com/whopio/ttp-swift/releases/download/1.1.0/WhopTTP.xcframework.zip",
            checksum: "ff148a80ccae187d1f663b62d0a89392f3bf6844c37fc356a44bea2bb71b1684"
        ),
    ],
    swiftLanguageModes: [.v5]
)

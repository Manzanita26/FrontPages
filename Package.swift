// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "FrontPages",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "FrontPages", targets: ["FrontPages"]),
        .executable(name: "fp-cli", targets: ["fp-cli"]),
    ],
    targets: [
        .target(name: "FrontPagesCore"),
        .executableTarget(name: "FrontPages", dependencies: ["FrontPagesCore"]),
        .executableTarget(name: "fp-cli", dependencies: ["FrontPagesCore"]),
        // XCTest/Swift Testing need full Xcode; this plain executable runs with just the Command Line Tools.
        .executableTarget(name: "fp-selftest", dependencies: ["FrontPagesCore"]),
    ]
)

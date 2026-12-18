// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MarkwiseCore",
    platforms: [
        .macOS("27.0"),
        .iOS("27.0")
    ],
    products: [
        .library(name: "MarkwiseCore", targets: ["MarkwiseCore"])
    ],
    targets: [
        .target(name: "MarkwiseCore"),
        .testTarget(
            name: "MarkwiseCoreTests",
            dependencies: ["MarkwiseCore"]
        )
    ]
)

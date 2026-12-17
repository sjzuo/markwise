// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MarkwiseCore",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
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

// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MarkwiseMac",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "MarkwiseMac", targets: ["MarkwiseMac"])
    ],
    targets: [
        .executableTarget(
            name: "MarkwiseMac",
            path: "Sources",
            resources: [
                .copy("../Resources/editor-dist")
            ]
        )
    ]
)

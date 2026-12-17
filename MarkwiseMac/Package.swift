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
            path: ".",
            sources: ["Sources"],
            resources: [
                .copy("Resources/editor-dist")
            ]
        )
    ]
)

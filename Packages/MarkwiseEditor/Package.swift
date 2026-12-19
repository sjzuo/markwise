// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MarkwiseEditor",
    platforms: [
        .macOS("27.0"),
        .iOS("27.0")
    ],
    products: [
        .library(name: "MarkwiseEditor", targets: ["MarkwiseEditor"])
    ],
    dependencies: [
        .package(path: "../MarkwiseCore")
    ],
    targets: [
        .target(
            name: "MarkwiseEditor",
            dependencies: ["MarkwiseCore"],
            resources: [
                .copy("Resources/editor-dist")
            ],
            plugins: [
                .plugin(name: "ValidateEditorResourcesPlugin")
            ]
        ),
        .plugin(
            name: "ValidateEditorResourcesPlugin",
            capability: .buildTool(),
            path: "Plugins/ValidateEditorResourcesPlugin"
        ),
        .testTarget(
            name: "MarkwiseEditorTests",
            dependencies: ["MarkwiseEditor", "MarkwiseCore"]
        )
    ]
)

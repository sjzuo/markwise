import Foundation
import PackagePlugin

@main
struct ValidateEditorResourcesPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        let entryPoint = context.package.directoryURL
            .appending(path: "Sources/MarkwiseEditor/Resources/editor-dist/index.html")

        guard FileManager.default.fileExists(atPath: entryPoint.path),
              let attributes = try? FileManager.default.attributesOfItem(atPath: entryPoint.path),
              let fileSize = attributes[.size] as? NSNumber,
              fileSize.intValue > 0 else {
            Diagnostics.error(
                """
                MarkwiseEditor H5 resources are missing or empty:
                Sources/MarkwiseEditor/Resources/editor-dist/index.html

                From Packages/MarkwiseEditor run:
                npm ci && npm run build

                The Apple app build is stopped to prevent packaging an unusable editor.
                """
            )
            return []
        }

        return []
    }
}

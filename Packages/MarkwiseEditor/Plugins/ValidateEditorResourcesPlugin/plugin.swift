import Foundation
import PackagePlugin

@main
struct ValidateEditorResourcesPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        let entryPoint = context.package.directory
            .appending("Sources/MarkwiseEditor/Resources/editor-dist/index.html")

        guard FileManager.default.fileExists(atPath: entryPoint.string),
              let attributes = try? FileManager.default.attributesOfItem(atPath: entryPoint.string),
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

import Foundation
import PackagePlugin

@main
struct ValidateEditorResourcesPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        let resourcesDirectory = context.package.directory
            .appending("Sources/MarkwiseEditor/Resources/editor-dist")
        let entryPoint = resourcesDirectory.appending("index.html")
        let validationSource = context.pluginWorkDirectory
            .appending("EditorResourcesValidation.swift")

        // Validate while the plugin is planning the build, before SwiftPM
        // constructs the command graph. This preserves an actionable diagnostic
        // when index.html is absent instead of exposing only a generic
        // missing-input error from the build system.
        let attributes = try? FileManager.default.attributesOfItem(atPath: entryPoint.string)
        let fileSize = (attributes?[.size] as? NSNumber)?.intValue ?? 0
        guard fileSize > 0 else {
            throw MissingEditorResourcesError(path: entryPoint.string)
        }

        // A .swift build-command output is compiled as source instead of being
        // copied into the resource bundle. This comment-only file is an
        // incremental dependency stamp, not runtime code or an H5 resource.
        let validationScript = #"""
        if [ ! -s "$1" ]; then
            echo "MarkwiseEditor H5 resources are missing or empty:" >&2
            echo "$1" >&2
            echo "From Packages/MarkwiseEditor run: npm ci && npm run build" >&2
            exit 1
        fi

        echo '// MarkwiseEditor H5 resource validation passed.' > "$2"
        """#

        return [
            .buildCommand(
                displayName: "Validate MarkwiseEditor H5 resources",
                executable: Path("/bin/sh"),
                arguments: [
                    "-c",
                    validationScript,
                    "markwise-editor-resource-guard",
                    entryPoint.string,
                    validationSource.string
                ],
                inputFiles: [resourcesDirectory, entryPoint],
                outputFiles: [validationSource]
            )
        ]
    }
}

private struct MissingEditorResourcesError: Error, CustomStringConvertible {
    let path: String

    var description: String {
        """
        MarkwiseEditor H5 resources are missing or empty:
        \(path)
        From Packages/MarkwiseEditor run: npm ci && npm run build
        """
    }
}

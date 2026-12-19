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

        // Validate while the plugin is planning the build. This runs before
        // SwiftPM constructs the command graph, so a missing input can produce
        // our actionable diagnostic instead of SwiftPM's generic missing-input
        // error.
        let entryPointURL = URL(fileURLWithPath: entryPoint.string)
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: entryPoint.string)[.size]) as? NSNumber
        guard FileManager.default.fileExists(atPath: entryPoint.string),
              let fileSize,
              fileSize.intValue > 0 else {
            throw MissingEditorResourcesError(path: entryPoint.string)
        }

        // BuildCommand outputs with a .swift extension are compiled as source
        // files rather than copied into the resource bundle. The generated file
        // is intentionally comment-only: it is an incremental dependency stamp,
        // not runtime code or an H5 resource.
        let validationScript = #"""
        if [ ! -s "$1" ]; then
            echo "MarkwiseEditor H5 resources are missing or empty:" >&2
            echo "$1" >&2
            echo "From Packages/MarkwiseEditor run: npm ci && npm run build" >&2
            exit 1
        fi

        printf '%s\\n' '// MarkwiseEditor H5 resource validation passed.' > "$2"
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

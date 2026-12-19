import PackagePlugin

@main
struct ValidateEditorResourcesPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        let entryPoint = context.package.directory
            .appending("Sources/MarkwiseEditor/Resources/editor-dist/index.html")

        let validationScript = #"""
        if [ ! -s "$1" ]; then
            echo "MarkwiseEditor H5 resources are missing or empty:" >&2
            echo "$1" >&2
            echo "From Packages/MarkwiseEditor run: npm ci && npm run build" >&2
            exit 1
        fi
        """#

        // Deliberately declare no input or output files:
        // - SwiftPM must execute the check even when index.html is missing,
        //   so the actionable diagnostic comes from this script.
        // - No generated marker is needed; plugin outputs must not leak into
        //   the MarkwiseEditor resource bundle.
        return [
            .buildCommand(
                displayName: "Validate MarkwiseEditor H5 resources",
                executable: Path("/bin/sh"),
                arguments: [
                    "-c",
                    validationScript,
                    "markwise-editor-resource-guard",
                    entryPoint.string
                ],
                inputFiles: [],
                outputFiles: []
            )
        ]
    }
}

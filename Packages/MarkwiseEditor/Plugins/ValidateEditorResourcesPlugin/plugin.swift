import PackagePlugin

@main
struct ValidateEditorResourcesPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        let resourcesDirectory = context.package.directory
            .appending("Sources/MarkwiseEditor/Resources/editor-dist")
        let entryPoint = resourcesDirectory.appending("index.html")
        let validationMarker = context.pluginWorkDirectory
            .appending("editor-resources-valid")

        let validationScript = #"""
        if [ ! -s "$1" ]; then
            echo "MarkwiseEditor H5 resources are missing or empty:" >&2
            echo "$1" >&2
            echo "From Packages/MarkwiseEditor run: npm ci && npm run build" >&2
            exit 1
        fi

        : > "$2"
        """#

        // Track both the resource directory and entry point:
        // - directory changes detect adding/removing index.html;
        // - the file input detects content changes, including truncation;
        // - the stamp lives in the plugin work directory, never in editor-dist.
        return [
            .buildCommand(
                displayName: "Validate MarkwiseEditor H5 resources",
                executable: Path("/bin/sh"),
                arguments: [
                    "-c",
                    validationScript,
                    "markwise-editor-resource-guard",
                    entryPoint.string,
                    validationMarker.string
                ],
                inputFiles: [resourcesDirectory, entryPoint],
                outputFiles: [validationMarker]
            )
        ]
    }
}

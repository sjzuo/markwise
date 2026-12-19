import PackagePlugin

@main
struct ValidateEditorResourcesPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        let entryPoint = context.package.directory
            .appending("Sources/MarkwiseEditor/Resources/editor-dist/index.html")
        let validationMarker = context.pluginWorkDirectory
            .appending("ValidateEditorResources/editor-resources-valid")

        let validationScript = #"""
        if [ ! -s "$1" ]; then
            echo "MarkwiseEditor H5 resources are missing or empty:" >&2
            echo "$1" >&2
            echo "From Packages/MarkwiseEditor run: npm ci && npm run build" >&2
            exit 1
        fi

        mkdir -p "$(dirname "$2")"
        : > "$2"
        """#

        // A build command keeps its output in the plugin work directory. Unlike
        // prebuildCommand's outputFilesDirectory, this marker is not copied into
        // the target's resource bundle.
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
                inputFiles: [entryPoint],
                outputFiles: [validationMarker]
            )
        ]
    }
}

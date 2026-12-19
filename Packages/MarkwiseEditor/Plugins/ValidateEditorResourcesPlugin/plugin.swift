import PackagePlugin

@main
struct ValidateEditorResourcesPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        let resourceDirectory = context.package.directory
            .appending("Sources/MarkwiseEditor/Resources/editor-dist")
        let entryPoint = resourceDirectory.appending("index.html")
        let validationStamp = context.pluginWorkDirectory
            .appending("editor-resources-valid.stamp")

        let validationScript = #"""
        if [ ! -s "$1" ]; then
            echo "MarkwiseEditor H5 resources are missing or empty:" >&2
            echo "$1" >&2
            echo "From Packages/MarkwiseEditor run: npm ci && npm run build" >&2
            exit 1
        fi
        mkdir -p "$(dirname "$2")"
        touch "$2"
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
                    validationStamp.string
                ],
                // Directory input detects addition/removal; file input detects
                // content changes such as truncating index.html to zero bytes.
                inputFiles: [resourceDirectory, entryPoint],
                outputFiles: [validationStamp]
            )
        ]
    }
}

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

        mkdir -p "$2"
        printf 'validated\\n' > "$2/editor-resources-valid"
        """#

        // A prebuild command runs before build planning on every invocation.
        // Do not declare index.html as an input: SwiftPM would reject a missing
        // input before this script could print the actionable recovery message.
        return [
            .prebuildCommand(
                displayName: "Validate MarkwiseEditor H5 resources",
                executable: Path("/bin/sh"),
                arguments: [
                    "-c",
                    validationScript,
                    "markwise-editor-resource-guard",
                    entryPoint.string,
                    context.pluginWorkDirectory
                        .appending("ValidateEditorResources").string
                ],
                outputFilesDirectory: context.pluginWorkDirectory
                    .appending("ValidateEditorResources")
            )
        ]
    }
}

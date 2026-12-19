import PackagePlugin

@main
struct ValidateEditorResourcesPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        let entryPoint = context.package.directory
            .appending("Sources/MarkwiseEditor/Resources/editor-dist/index.html")

        // A prebuild command runs on every build, including incremental builds.
        // This is intentional: a previously successful build must not hide a
        // subsequently deleted or emptied H5 entry point behind the build cache.
        let validationScript = #"""
        if [ ! -s "$1" ]; then
            echo "MarkwiseEditor H5 resources are missing or empty:" >&2
            echo "$1" >&2
            echo "From Packages/MarkwiseEditor run: npm ci && npm run build" >&2
            exit 1
        fi
        """#

        return [
            .prebuildCommand(
                displayName: "Validate MarkwiseEditor H5 resources",
                executable: Path("/bin/sh"),
                arguments: [
                    "-c",
                    validationScript,
                    "markwise-editor-resource-guard",
                    entryPoint.string
                ],
                outputFilesDirectory: context.pluginWorkDirectory
                    .appending("ValidateEditorResources")
            )
        ]
    }
}

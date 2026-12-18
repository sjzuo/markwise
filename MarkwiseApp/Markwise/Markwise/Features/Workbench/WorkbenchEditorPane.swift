#if os(macOS)
import SwiftUI
import MarkwiseCore
import MarkwiseEditor

struct WorkbenchEditorPane: View {
    let document: MarkwiseDocument?
    let repository: any DocumentRepository
    let libraryName: String
    let locationName: String?
    let isInspectorVisible: Bool
    let onToggleNavigation: () -> Void
    let onToggleInspector: () -> Void
    let onCreateDocument: () -> Void
    let onDocumentUpdated: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    var body: some View {
        VStack(spacing: 0) {
            toolbar

            if let document {
                documentHeading(document)
                MarkwiseEditorView(document: document, repository: repository, onDocumentUpdated: onDocumentUpdated)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                WorkbenchEmptyDocumentView(onCreateDocument: onCreateDocument)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(palette.documentCanvas)
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            toolbarButton("sidebar.left", help: "显示或隐藏侧边栏", action: onToggleNavigation)

            HStack(spacing: 7) {
                Text(libraryName)
                if let locationName {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .medium))
                    Text(locationName)
                        .foregroundStyle(palette.primaryInk)
                }
            }
            .font(WorkbenchTypography.ui(12, weight: .medium))
            .foregroundStyle(palette.secondaryInk)
            .lineLimit(1)

            Spacer(minLength: 12)

            toolbarButton(
                "list.bullet",
                help: isInspectorVisible ? "隐藏检查器" : "显示检查器",
                action: onToggleInspector,
                isActive: isInspectorVisible
            )
        }
        .padding(.horizontal, 24)
        .frame(height: 48)
        .background(palette.documentCanvas)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.divider).frame(height: 1)
        }
    }

    private func documentHeading(_ document: MarkwiseDocument) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Color.clear.frame(width: 56)
            VStack(alignment: .leading, spacing: 8) {
                Text(document.title)
                    .font(WorkbenchTypography.display(36, weight: .semibold))
                    .tracking(-0.5)
                    .foregroundStyle(palette.primaryInk)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text("\(document.wordCount.formatted()) 字")
                    Text("·").foregroundStyle(palette.mutedInk)
                    Text("更新于 \(document.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                }
                .font(WorkbenchTypography.ui(12, weight: .medium))
                .foregroundStyle(palette.mutedInk)
                .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: 760, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal, 28)
        .padding(.top, 32)
        .padding(.bottom, 32)
        .background(palette.documentCanvas)
    }

    private func toolbarButton(
        _ symbol: String,
        help: String,
        action: @escaping () -> Void,
        isActive: Bool = false
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(isActive ? palette.primaryInk : palette.secondaryInk)
                .frame(width: 28, height: 28)
                .background(
                    isActive ? palette.selection : .clear,
                    in: RoundedRectangle(cornerRadius: 4)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
#endif

#if os(macOS)
import SwiftUI
import MarkwiseCore

struct FileTreeView: View {
    let snapshot: WorkbenchSnapshot
    let selectedDocumentID: DocumentID?
    let onSelectDocument: (MarkwiseDocument) -> Void
    let onCreateDocument: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(snapshot.activeLibrary.name)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.primaryInk)
                .lineLimit(1)
                .padding(.horizontal, 16)
                .padding(.top, 22)

            HStack(spacing: 8) {
                Button(action: onCreateDocument) {
                    Label("新建文稿", systemImage: "plus")
                        .labelStyle(.titleAndIcon)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(palette.secondaryInk)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    ForEach(snapshot.folders.sorted { $0.sortIndex < $1.sortIndex }, id: \.id) { folder in
                        HStack(spacing: 8) {
                            Image(systemName: "folder")
                                .foregroundStyle(palette.mutedInk)
                            Text(folder.name)
                                .lineLimit(1)
                                .foregroundStyle(palette.secondaryInk)
                            Spacer(minLength: 0)
                        }
                        .font(.system(size: 12))
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                    }

                    ForEach(snapshot.documents.sorted { $0.updatedAt > $1.updatedAt }, id: \.id) { document in
                        Button {
                            onSelectDocument(document)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "doc.text")
                                    .foregroundStyle(palette.mutedInk)
                                Text(document.title)
                                    .lineLimit(1)
                                    .foregroundStyle(palette.primaryInk)
                                Spacer(minLength: 0)
                            }
                            .font(.system(size: 12, weight: document.id == selectedDocumentID ? .medium : .regular))
                            .padding(.horizontal, 10)
                            .frame(height: 30)
                            .background(
                                document.id == selectedDocumentID ? palette.selection : .clear,
                                in: RoundedRectangle(cornerRadius: WorkbenchTheme.compactCornerRadius)
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 8)
                        .padding(.leading, document.folderID == nil ? 0 : 14)
                    }
                }
                .padding(.vertical, 4)
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Image(systemName: "trash")
                Text("最近删除")
                Spacer()
            }
            .font(.system(size: 12))
            .foregroundStyle(palette.secondaryInk)
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .background(palette.fileTree)
    }
}

#endif

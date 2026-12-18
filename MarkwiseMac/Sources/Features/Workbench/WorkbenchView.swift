import SwiftUI
import SwiftData
import MarkwiseCore

struct WorkbenchView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var model: WorkbenchViewModel

    init(container: ModelContainer) {
        _model = State(initialValue: WorkbenchViewModel(container: container))
    }

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    var body: some View {
        Group {
            switch model.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(palette.appBackground)
            case .empty:
                WorkbenchEmptyLibraryView()
                    .background(palette.appBackground)
            case .requiresFolderAccess(let library):
                FolderAccessRequiredView(library: library)
                    .background(palette.appBackground)
            case .localFolderStorageUnavailable(let library):
                WorkbenchUnavailableStorageView(library: library)
                    .background(palette.appBackground)
            case .failed(let message):
                WorkbenchFailureView(message: message) {
                    Task { await model.load() }
                }
                .background(palette.appBackground)
            case .ready:
                if let snapshot = model.snapshot {
                    readyWorkspace(snapshot)
                }
            }
        }
        .task {
            await model.load()
        }
        .frame(minWidth: 900, minHeight: 620)
    }

    private func readyWorkspace(_ snapshot: WorkbenchSnapshot) -> some View {
        HStack(spacing: 0) {
            LibrarySidebarView(
                libraries: snapshot.libraries,
                activeLibraryID: snapshot.activeLibrary.id,
                onSelect: { library in Task { await model.selectLibrary(library) } }
            )
            .frame(width: 184)

            Rectangle()
                .fill(palette.divider)
                .frame(width: 1)

            FileTreeView(
                snapshot: snapshot,
                selectedDocumentID: model.selectedDocument?.id,
                onSelectDocument: model.selectDocument,
                onCreateDocument: { Task { await model.createDocument() } }
            )
            .frame(width: 248)

            Rectangle()
                .fill(palette.divider)
                .frame(width: 1)

            Group {
                if let document = model.selectedDocument {
                    EditorHostView(document: document, repository: model.activeDocumentRepository)
                } else {
                    WorkbenchEmptyDocumentView(onCreateDocument: {
                        Task { await model.createDocument() }
                    })
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.documentCanvas)

            Rectangle()
                .fill(palette.divider)
                .frame(width: 1)

            InspectorView(document: model.selectedDocument)
                .frame(width: 248)
        }
        .background(palette.appBackground)
    }
}

private struct WorkbenchEmptyLibraryView: View {
    var body: some View {
        ContentUnavailableView(
            "还没有文库",
            systemImage: "books.vertical",
            description: Text("创建一个文库开始记录。支持本地文件夹或数据库存储。")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct WorkbenchEmptyDocumentView: View {
    let onCreateDocument: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(.secondary)
            Text("还没有文稿")
                .font(.system(size: 18, weight: .semibold))
            Text("点击下方按钮即可在当前库中创建文稿。")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Button("新建文稿", action: onCreateDocument)
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct FolderAccessRequiredView: View {
    let library: Library

    var body: some View {
        ContentUnavailableView(
            "无法访问本地文件夹",
            systemImage: "folder.badge.questionmark",
            description: Text("「\(library.name)」需要重新授权文件夹。原始 Markdown 文件不会被删除。")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct WorkbenchUnavailableStorageView: View {
    let library: Library

    var body: some View {
        ContentUnavailableView(
            "本地文库暂不可打开",
            systemImage: "folder",
            description: Text("「\(library.name)」的文件存储适配器尚未接入工作台，暂不会将它误读为数据库文库。")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct WorkbenchFailureView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("工作台加载失败", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("重试", action: onRetry)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

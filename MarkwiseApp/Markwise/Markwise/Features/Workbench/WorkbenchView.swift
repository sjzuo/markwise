#if os(macOS)
import SwiftUI
import SwiftData
import MarkwiseCore
import MarkwiseEditor

struct WorkbenchView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var model: WorkbenchViewModel
    @State private var isPresentingLibraryCreation = false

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
                WorkbenchEmptyLibraryView {
                    isPresentingLibraryCreation = true
                }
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
        .task { await model.load() }
        .frame(minWidth: 900, minHeight: 620)
        .sheet(isPresented: $isPresentingLibraryCreation) {
            LibraryCreationSheet { name, storageKind, directoryURL in
                try await model.createLibrary(
                    name: name,
                    storageKind: storageKind,
                    directoryURL: directoryURL
                )
            }
        }
    }

    private func readyWorkspace(_ snapshot: WorkbenchSnapshot) -> some View {
        HStack(spacing: 0) {
            LibrarySidebarView(
                libraries: snapshot.libraries,
                activeLibraryID: snapshot.activeLibrary.id,
                onSelect: { library in Task { await model.selectLibrary(library) } },
                onCreateLibrary: { isPresentingLibraryCreation = true },
                onRename: { library, name in
                    try await model.renameLibrary(library, to: name)
                }
            )
            .frame(width: 184)

            WorkbenchDivider(color: palette.divider)

            FileTreeView(
                snapshot: snapshot,
                selectedDocumentID: model.selectedDocument?.id,
                newlyCreatedDocumentID: model.newlyCreatedDocumentID,
                onSelectDocument: model.selectDocument,
                onCreateDocument: { folderID in
                    try await model.createDocument(in: folderID)
                },
                onCreateFolder: { parentID in
                    try await model.createFolder(in: parentID)
                },
                onRenameDocument: { document, title in
                    try await model.renameDocument(document, to: title)
                },
                onRenameFolder: { folder, name in
                    try await model.renameFolder(folder, to: name)
                }
            )
            .frame(width: 248)

            WorkbenchDivider(color: palette.divider)

            Group {
                if let document = model.selectedDocument {
                    MarkwiseEditorView(document: document, repository: model.activeDocumentRepository)
                } else {
                    WorkbenchEmptyDocumentView {
                        Task { _ = try? await model.createDocument() }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.documentCanvas)

            WorkbenchDivider(color: palette.divider)

            InspectorView(document: model.selectedDocument)
                .frame(width: 248)
        }
        .background(palette.appBackground)
    }
}

private struct WorkbenchDivider: View {
    let color: Color

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(width: 1)
    }
}
#endif

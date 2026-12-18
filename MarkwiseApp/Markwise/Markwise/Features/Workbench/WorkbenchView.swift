#if os(macOS)
import SwiftUI
import SwiftData
import MarkwiseCore

struct WorkbenchView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var model: WorkbenchViewModel
    init(container: ModelContainer) { _model = State(initialValue: WorkbenchViewModel(container: container)) }
    private var palette: WorkbenchTheme.Palette { WorkbenchTheme.palette(for: colorScheme) }
    var body: some View {
        Group {
            switch model.state {
            case .loading: ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity).background(palette.appBackground)
            case .empty: WorkbenchEmptyLibraryView().background(palette.appBackground)
            case .requiresFolderAccess(let library): FolderAccessRequiredView(library: library).background(palette.appBackground)
            case .localFolderStorageUnavailable(let library): WorkbenchUnavailableStorageView(library: library).background(palette.appBackground)
            case .failed(let message): WorkbenchFailureView(message: message) { Task { await model.load() } }.background(palette.appBackground)
            case .ready: if let snapshot = model.snapshot { readyWorkspace(snapshot) }
            }
        }.task { await model.load() }.frame(minWidth: 900, minHeight: 620)
    }
    private func readyWorkspace(_ snapshot: WorkbenchSnapshot) -> some View {
        HStack(spacing: 0) {
            LibrarySidebarView(libraries: snapshot.libraries, activeLibraryID: snapshot.activeLibrary.id, onSelect: { library in Task { await model.selectLibrary(library) } }).frame(width: 184)
            WorkbenchDivider(color: palette.divider)
            FileTreeView(snapshot: snapshot, selectedDocumentID: model.selectedDocument?.id, onSelectDocument: model.selectDocument, onCreateDocument: { Task { await model.createDocument() } }).frame(width: 248)
            WorkbenchDivider(color: palette.divider)
            Group {
                if let document = model.selectedDocument { EditorHostView(document: document, repository: model.activeDocumentRepository) }
                else { WorkbenchEmptyDocumentView { Task { await model.createDocument() } } }
            }.frame(maxWidth: .infinity, maxHeight: .infinity).background(palette.documentCanvas)
            WorkbenchDivider(color: palette.divider)
            InspectorView(document: model.selectedDocument).frame(width: 248)
        }.background(palette.appBackground)
    }
}
private struct WorkbenchDivider: View {
    let color: Color
    var body: some View { Rectangle().fill(color).frame(width: 1) }
}
#endif

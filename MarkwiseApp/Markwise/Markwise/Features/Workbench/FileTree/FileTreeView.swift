#if os(macOS)
import SwiftUI
import MarkwiseCore

struct FileTreeView: View {
    let snapshot: WorkbenchSnapshot
    let selectedDocumentID: DocumentID?
    let newlyCreatedDocumentID: DocumentID?
    let onSelectDocument: (MarkwiseDocument) -> Void
    let onCreateDocument: (FolderID?) async throws -> MarkwiseDocument
    let onCreateFolder: (FolderID?) async throws -> DocumentFolder
    let onRenameDocument: (MarkwiseDocument, String) async throws -> Void
    let onRenameFolder: (DocumentFolder, String) async throws -> Void

    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var isNameFieldFocused: Bool
    @State private var editingTarget: EditingTarget?
    @State private var draftName = ""
    @State private var isCommitting = false
    @State private var errorMessage: String?
    @State private var isShowingLibraryInfo = false
    @State private var expandedFolderIDs: Set<UUID> = []
    private let treeStateStore = WorkbenchTreeStateStore()

    private enum EditingTarget: Hashable {
        case document(DocumentID)
        case folder(FolderID)
    }

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                Text(snapshot.activeLibrary.name)
                    .font(WorkbenchTypography.ui(14, weight: .semibold))
                    .foregroundStyle(palette.primaryInk)
                    .lineLimit(1)
                Button {
                    isShowingLibraryInfo = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(WorkbenchTypography.ui(12))
                        .foregroundStyle(palette.mutedInk)
                }
                .buttonStyle(.plain)
                .help("目录与简介")
                Spacer(minLength: 0)
                Menu {
                    Button("新建文稿", systemImage: "doc.badge.plus") {
                        Task { await createDocument(in: nil) }
                    }
                    Button("新建文件夹", systemImage: "folder.badge.plus") {
                        Task { await createFolder(in: nil) }
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(WorkbenchTypography.ui(14, weight: .medium))
                        .foregroundStyle(palette.secondaryInk)
                        .frame(width: 26, height: 26)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .help("新建文稿或文件夹")
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 8)

            Button {
                isShowingLibraryInfo = true
            } label: {
                Label("目录与简介", systemImage: "text.alignleft")
                    .font(WorkbenchTypography.ui(12))
                    .foregroundStyle(palette.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 8)

            Rectangle()
                .fill(palette.divider)
                .frame(height: 1)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 8)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    ForEach(rootFolders, id: \.id) { folder in
                        folderBranch(folder)
                    }

                    ForEach(rootDocuments, id: \.id) { document in
                        documentRow(document)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(WorkbenchTypography.ui(12))
                            .foregroundStyle(.red)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                    }
                }
                .padding(.vertical, 4)
            }
            .onChange(of: isNameFieldFocused) { _, focused in
                if !focused && editingTarget != nil && !isCommitting {
                    commitEditing()
                }
            }
            .onChange(of: newlyCreatedDocumentID) { _, documentID in
                guard let documentID,
                      let document = snapshot.documents.first(where: { $0.id == documentID }) else { return }
                beginEditing(document)
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Image(systemName: "trash")
                Text("最近删除")
                Spacer()
            }
            .font(WorkbenchTypography.ui(12))
            .foregroundStyle(palette.secondaryInk)
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .background(palette.fileTree)
        .onAppear(perform: restoreTreeState)
        .onChange(of: snapshot.activeLibrary.id) { _, _ in restoreTreeState() }
        .alert("目录与简介", isPresented: $isShowingLibraryInfo) {
            Button("好", role: .cancel) {}
        } message: {
            Text("\(snapshot.activeLibrary.name) · \(snapshot.folders.count) 个文件夹 · \(snapshot.documents.count) 篇文稿")
        }
    }

    private var rootFolders: [DocumentFolder] {
        snapshot.folders.filter { $0.parentID == nil }.sorted { $0.sortIndex < $1.sortIndex }
    }

    private var rootDocuments: [MarkwiseDocument] {
        snapshot.documents.filter { $0.folderID == nil }.sorted { $0.updatedAt > $1.updatedAt }
    }

    private func folderBranch(_ folder: DocumentFolder) -> AnyView {
        AnyView(
            VStack(alignment: .leading, spacing: 2) {
                folderRow(folder)
                if expandedFolderIDs.contains(folder.id.rawValue) {
                    ForEach(childFolders(of: folder), id: \.id) { child in
                        folderBranch(child)
                    }
                    ForEach(childDocuments(of: folder), id: \.id) { document in
                        documentRow(document)
                    }
                }
            }
            .padding(.leading, folder.parentID == nil ? 0 : 14)
        )
    }

    private func childFolders(of folder: DocumentFolder) -> [DocumentFolder] {
        snapshot.folders.filter { $0.parentID == folder.id }.sorted { $0.sortIndex < $1.sortIndex }
    }

    private func childDocuments(of folder: DocumentFolder) -> [MarkwiseDocument] {
        snapshot.documents.filter { $0.folderID == folder.id }.sorted { $0.updatedAt > $1.updatedAt }
    }

    private func restoreTreeState() {
        expandedFolderIDs = treeStateStore.state(for: snapshot.activeLibrary.id).expandedFolderIDs
    }

    private func setExpanded(_ expanded: Bool, for folder: DocumentFolder) {
        if expanded {
            expandedFolderIDs.insert(folder.id.rawValue)
        } else {
            expandedFolderIDs.remove(folder.id.rawValue)
        }
        var state = treeStateStore.state(for: snapshot.activeLibrary.id)
        state.expandedFolderIDs = expandedFolderIDs
        treeStateStore.save(state, for: snapshot.activeLibrary.id)
    }

    @ViewBuilder
    private func folderRow(_ folder: DocumentFolder) -> some View {
        HStack(spacing: 8) {
            if editingTarget == .folder(folder.id) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(palette.mutedInk)
                    .frame(width: 16)
                Image(systemName: "folder")
                    .foregroundStyle(palette.primaryInk)
                nameEditor
            } else {
                Button {
                    setExpanded(!expandedFolderIDs.contains(folder.id.rawValue), for: folder)
                } label: {
                    Image(systemName: expandedFolderIDs.contains(folder.id.rawValue) ? "chevron.down" : "chevron.right")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(palette.mutedInk)
                        .frame(width: 16)
                }
                .buttonStyle(.plain)
                Image(systemName: "folder")
                    .foregroundStyle(palette.mutedInk)
                Text(folder.name)
                    .lineLimit(1)
                    .foregroundStyle(palette.secondaryInk)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { beginEditing(folder) }
            }
            Spacer(minLength: 0)
            if editingTarget != .folder(folder.id) {
                Menu {
                    Button("新建文稿", systemImage: "doc.badge.plus") {
                        Task { await createDocument(in: folder.id) }
                    }
                    Button("新建子文件夹", systemImage: "folder.badge.plus") {
                        Task { await createFolder(in: folder.id) }
                    }
                    Button("重命名", systemImage: "pencil") {
                        beginEditing(folder)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(WorkbenchTypography.ui(12, weight: .medium))
                        .foregroundStyle(palette.mutedInk)
                        .frame(width: 20, height: 22)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
            }
        }
        .font(WorkbenchTypography.ui(12))
        .padding(.horizontal, 10)
        .padding(.leading, 0)
        .frame(height: 30)
        .padding(.horizontal, 4)
        .background(
            editingTarget == .folder(folder.id)
                ? palette.selection.opacity(0.5)
                : .clear,
            in: RoundedRectangle(cornerRadius: WorkbenchTheme.compactCornerRadius)
        )
        .contentShape(Rectangle())
        .contextMenu {
            Button("新建文稿", systemImage: "doc.badge.plus") {
                Task { await createDocument(in: folder.id) }
            }
            Button("新建子文件夹", systemImage: "folder.badge.plus") {
                Task { await createFolder(in: folder.id) }
            }
            Button("重命名", systemImage: "pencil") {
                beginEditing(folder)
            }
        }
    }

    @ViewBuilder
    private func documentRow(_ document: MarkwiseDocument) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "doc.text")
                .foregroundStyle(palette.mutedInk)
            if editingTarget == .document(document.id) {
                nameEditor
            } else {
                Text(document.title)
                    .lineLimit(1)
                    .foregroundStyle(palette.primaryInk)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { beginEditing(document) }
            }
            Spacer(minLength: 0)
            if editingTarget != .document(document.id) {
                Menu {
                    Button("重命名", systemImage: "pencil") {
                        beginEditing(document)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(WorkbenchTypography.ui(12, weight: .medium))
                        .foregroundStyle(palette.mutedInk)
                        .frame(width: 20, height: 22)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
            }
        }
        .font(WorkbenchTypography.ui(12, weight: document.id == selectedDocumentID ? .medium : .regular))
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(
            document.id == selectedDocumentID ? palette.selection : .clear,
            in: RoundedRectangle(cornerRadius: WorkbenchTheme.compactCornerRadius)
        )
        .padding(.horizontal, 8)
        .padding(.leading, document.folderID == nil ? 0 : 14)
        .contentShape(Rectangle())
        .onTapGesture {
            // Selecting another document also moves focus away from the inline editor.
            // The focus-change handler commits the current name; do not swallow this click.
            onSelectDocument(document)
        }
        .contextMenu {
            Button("重命名", systemImage: "pencil") {
                beginEditing(document)
            }
        }
    }

    private var nameEditor: some View {
        TextField("名称", text: $draftName)
            .textFieldStyle(.plain)
            .font(WorkbenchTypography.ui(12))
            .foregroundStyle(palette.primaryInk)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                palette.fileTree,
                in: RoundedRectangle(cornerRadius: 3)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 3)
                    .stroke(palette.primaryInk.opacity(0.4), lineWidth: 1)
            }
            .focused($isNameFieldFocused)
            .onSubmit(commitEditing)
    }

    private func beginEditing(_ document: MarkwiseDocument) {
        editingTarget = .document(document.id)
        draftName = document.title
        errorMessage = nil
        isNameFieldFocused = true
    }

    private func beginEditing(_ folder: DocumentFolder) {
        editingTarget = .folder(folder.id)
        draftName = folder.name
        errorMessage = nil
        isNameFieldFocused = true
    }

    private func createDocument(in folderID: FolderID?) async {
        do {
            let document = try await onCreateDocument(folderID)
            if let folderID, let folder = snapshot.folders.first(where: { $0.id == folderID }) {
                setExpanded(true, for: folder)
            }
            beginEditing(document)
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    private func createFolder(in parentID: FolderID?) async {
        do {
            let folder = try await onCreateFolder(parentID)
            if let parentID, let parent = snapshot.folders.first(where: { $0.id == parentID }) {
                setExpanded(true, for: parent)
            }
            beginEditing(folder)
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    private func commitEditing() {
        guard let target = editingTarget, !isCommitting else { return }
        isCommitting = true
        let name = draftName
        Task {
            defer { isCommitting = false }
            do {
                switch target {
                case .document(let id):
                    guard let document = snapshot.documents.first(where: { $0.id == id }) else {
                        throw DocumentRepositoryError.notFound
                    }
                    _ = try DocumentNameValidator.normalized(name)
                    try await onRenameDocument(document, name)
                case .folder(let id):
                    guard let folder = snapshot.folders.first(where: { $0.id == id }) else {
                        throw DocumentRepositoryError.notFound
                    }
                    _ = try DocumentNameValidator.normalized(name)
                    try await onRenameFolder(folder, name)
                }
                editingTarget = nil
                errorMessage = nil
                isNameFieldFocused = false
            } catch {
                errorMessage = Self.message(for: error)
                isNameFieldFocused = true
            }
        }
    }

    private static func message(for error: Error) -> String {
        if let error = error as? DocumentNameValidationError {
            switch error {
            case .emptyName: return "名称不能为空。"
            case .invalidName: return "名称不能包含斜杠、冒号或控制字符。"
            }
        }
        if let error = error as? DocumentRepositoryError {
            switch error {
            case .duplicateName: return "同一位置已存在同名项目。"
            case .notFound: return "项目已不存在，请刷新后重试。"
            default: return "无法保存名称，请重试。"
            }
        }
        return error.localizedDescription
    }
}
#endif

#if os(macOS)
import SwiftUI
import MarkwiseCore

struct LibrarySidebarView: View {
    let libraries: [Library]
    let activeLibraryID: LibraryID
    let onSelect: (Library) -> Void
    let onCreateLibrary: () -> Void
    let onRename: (Library, String) async throws -> Void

    @Environment(\\.colorScheme) private var colorScheme
    @FocusState private var isNameFieldFocused: Bool
    @State private var editingLibraryID: LibraryID?
    @State private var draftName = ""
    @State private var isCommitting = false
    @State private var errorMessage: String?

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("文库")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.mutedInk)
                Spacer()
                Button(action: onCreateLibrary) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.secondaryInk)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("新建文库")
            }
            .padding(.horizontal, 16)
            .padding(.top, 22)
            .padding(.bottom, 12)

            VStack(spacing: 3) {
                ForEach(libraries) { library in
                    libraryRow(library)
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 10))
                    .foregroundStyle(.red)
                    .lineLimit(2)
                    .padding(.horizontal, 12)
                    .padding(.top, 6)
            }

            Spacer(minLength: 16)

            HStack(spacing: 8) {
                Image(systemName: "gearshape")
                Text("设置")
            }
            .font(.system(size: 12))
            .foregroundStyle(palette.secondaryInk)
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
        .frame(maxHeight: .infinity)
        .background(palette.libraryRail)
        .onChange(of: isNameFieldFocused) { _, focused in
            if !focused && editingLibraryID != nil && !isCommitting {
                commitEditing()
            }
        }
    }

    private func libraryRow(_ library: Library) -> some View {
        HStack(spacing: 9) {
            Image(systemName: library.storageKind == .database ? "books.vertical" : "folder")
                .font(.system(size: 13, weight: .regular))
                .frame(width: 18)

            if editingLibraryID == library.id {
                TextField("文库名称", text: $draftName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .focused($isNameFieldFocused)
                    .onSubmit(commitEditing)
                    .onAppear { isNameFieldFocused = true }
            } else {
                Button {
                    onSelect(library)
                } label: {
                    Text(library.name)
                        .font(.system(size: 13, weight: library.id == activeLibraryID ? .semibold : .regular))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onTapGesture(count: 2) { beginEditing(library) }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(palette.primaryInk)
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background(
            library.id == activeLibraryID ? palette.selection : .clear,
            in: RoundedRectangle(cornerRadius: WorkbenchTheme.compactCornerRadius)
        )
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
        .contextMenu {
            Button("重命名库", systemImage: "pencil") {
                beginEditing(library)
            }
        }
    }

    private func beginEditing(_ library: Library) {
        editingLibraryID = library.id
        draftName = library.name
        errorMessage = nil
        isNameFieldFocused = true
    }

    private func commitEditing() {
        guard let id = editingLibraryID, !isCommitting,
              let library = libraries.first(where: { $0.id == id }) else { return }
        isCommitting = true
        let name = draftName
        Task {
            defer { isCommitting = false }
            do {
                _ = try LibraryNameValidator.normalized(name)
                try await onRename(library, name)
                editingLibraryID = nil
                errorMessage = nil
                isNameFieldFocused = false
            } catch {
                errorMessage = Self.message(for: error)
                isNameFieldFocused = true
            }
        }
    }

    private static func message(for error: Error) -> String {
        if let error = error as? LibraryCreationError {
            switch error {
            case .emptyName: return "文库名称不能为空。"
            case .invalidName: return "文库名称包含不支持的字符。"
            case .duplicateName: return "已存在同名文库。"
            default: return "无法保存文库名称。"
            }
        }
        return error.localizedDescription
    }
}
#endif

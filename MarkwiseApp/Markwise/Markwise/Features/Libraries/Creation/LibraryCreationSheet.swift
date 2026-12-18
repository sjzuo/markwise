#if os(macOS)
import SwiftUI
import UniformTypeIdentifiers
import MarkwiseCore

struct LibraryCreationSheet: View {
    let onCreate: (String, LibraryStorageKind, URL?) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var name = ""
    @State private var storageKind: LibraryStorageKind = .localFolder
    @State private var directoryURL: URL?
    @State private var isChoosingFolder = false
    @State private var isCreating = false
    @State private var errorMessage: String?

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    private var canCreate: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (storageKind == .database || directoryURL != nil)
            && !isCreating
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("新建文库")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(palette.primaryInk)
                Text("创建独立的内容空间，之后可在侧边栏切换。")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.secondaryInk)
            }

            VStack(alignment: .leading, spacing: 8) {
                fieldLabel("文库名称")
                TextField("输入文库名称", text: $name)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 10) {
                fieldLabel("存储方式")
                Picker("存储方式", selection: $storageKind) {
                    Text("本地存储").tag(LibraryStorageKind.localFolder)
                    Text("数据库存储").tag(LibraryStorageKind.database)
                }
                .pickerStyle(.segmented)

                if storageKind == .localFolder {
                    VStack(alignment: .leading, spacing: 8) {
                        fieldLabel("本地文件夹位置")
                        HStack(spacing: 8) {
                            Image(systemName: "folder")
                                .foregroundStyle(palette.secondaryInk)
                            Text(directoryURL?.path ?? "尚未选择文件夹")
                                .font(.system(size: 12))
                                .foregroundStyle(directoryURL == nil ? palette.mutedInk : palette.primaryInk)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer(minLength: 4)
                            Button("选择文件夹…") { isChoosingFolder = true }
                                .buttonStyle(.bordered)
                        }
                        Text("文稿将以标准 Markdown 文件保存在所选文件夹中。默认仅本机使用；移除文库或卸载 Markwise 不会删除这些文件。")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text("文稿由 Markwise 在本机数据库中管理。是否通过 iCloud 同步，由应用设置中的全局开关统一决定。")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 11))
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Spacer()
                Button("取消", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button {
                    Task { await create() }
                } label: {
                    if isCreating {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("创建文库")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canCreate)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
        .background(palette.appBackground)
        .fileImporter(
            isPresented: $isChoosingFolder,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false,
            onCompletion: handleFolderSelection
        )
    }

    private func fieldLabel(_ value: String) -> some View {
        Text(value)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(palette.secondaryInk)
    }

    private func handleFolderSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            directoryURL = urls.first
            errorMessage = nil
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func create() async {
        guard canCreate else { return }
        isCreating = true
        errorMessage = nil
        defer { isCreating = false }

        do {
            try await onCreate(name, storageKind, directoryURL)
            dismiss()
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    private static func message(for error: Error) -> String {
        if let error = error as? LibraryCreationError {
            switch error {
            case .emptyName: return "请输入文库名称。"
            case .invalidName: return "文库名称不能包含斜杠或控制字符。"
            case .duplicateName: return "已存在同名文库，请更换名称。"
            case .missingFolderAuthorization, .missingFolderPath: return "请选择有效的本地文件夹。"
            case .unexpectedFolderAuthorization: return "数据库文库不能关联本地文件夹。"
            }
        }
        if let error = error as? LocalFolderAuthorizationError {
            switch error {
            case .accessDenied: return "无法访问所选文件夹，请重新选择。"
            case .notDirectory: return "所选项目不是文件夹。"
            case .notWritable: return "所选文件夹不可写，请选择其他位置。"
            case .overlapsExistingLibrary: return "该文件夹与已有本地文库重叠，请选择独立文件夹。"
            case .bookmarkCreationFailed: return "无法保存文件夹访问授权，请重新选择。"
            }
        }
        return error.localizedDescription
    }
}
#endif

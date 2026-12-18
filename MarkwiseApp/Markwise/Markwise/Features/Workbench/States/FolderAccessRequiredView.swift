#if os(macOS)
import SwiftUI
import MarkwiseCore
struct FolderAccessRequiredView: View {
 let library: Library
 var body: some View { ContentUnavailableView("无法访问本地文件夹", systemImage: "folder.badge.questionmark", description: Text("「\(library.name)」需要重新授权文件夹。原始 Markdown 文件不会被删除。")).frame(maxWidth: .infinity, maxHeight: .infinity) }
}
#endif

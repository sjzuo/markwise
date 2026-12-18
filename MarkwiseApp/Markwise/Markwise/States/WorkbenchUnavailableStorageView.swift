#if os(macOS)
import SwiftUI
import MarkwiseCore
struct WorkbenchUnavailableStorageView: View {
 let library: Library
 var body: some View { ContentUnavailableView("本地文库暂不可打开", systemImage: "folder", description: Text("「\(library.name)」的文件存储适配器尚未接入工作台，暂不会将它误读为数据库文库。")).frame(maxWidth: .infinity, maxHeight: .infinity) }
}
#endif

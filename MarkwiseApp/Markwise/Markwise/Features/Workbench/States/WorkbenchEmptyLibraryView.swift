#if os(macOS)
import SwiftUI
struct WorkbenchEmptyLibraryView: View {
 var body: some View { ContentUnavailableView("还没有文库", systemImage: "books.vertical", description: Text("创建一个文库开始记录。支持本地文件夹或数据库存储。")).frame(maxWidth: .infinity, maxHeight: .infinity) }
}
#endif

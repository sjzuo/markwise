#if os(macOS)
import SwiftUI

struct WorkbenchEmptyLibraryView: View {
    let onCreateLibrary: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "books.vertical")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.secondary)
            Text("还没有文库")
                .font(.system(size: 18, weight: .semibold))
            Text("创建一个文库开始记录。支持本地文件夹或数据库存储。")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Button("新建文库", action: onCreateLibrary)
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
#endif

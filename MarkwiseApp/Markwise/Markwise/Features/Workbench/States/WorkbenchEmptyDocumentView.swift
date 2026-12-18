#if os(macOS)
import SwiftUI
struct WorkbenchEmptyDocumentView: View {
 let onCreateDocument: () -> Void
 var body: some View { VStack(spacing: 16) { Image(systemName: "doc.text").font(.system(size: 28, weight: .light)).foregroundStyle(.secondary); Text("还没有文稿").font(.system(size: 18, weight: .semibold)); Text("点击下方按钮即可在当前库中创建文稿。").font(.system(size: 13)).foregroundStyle(.secondary); Button("新建文稿", action: onCreateDocument).buttonStyle(.borderedProminent) }.frame(maxWidth: .infinity, maxHeight: .infinity) }
}
#endif

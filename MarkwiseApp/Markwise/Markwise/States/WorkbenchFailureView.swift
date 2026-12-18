#if os(macOS)
import SwiftUI
struct WorkbenchFailureView: View {
 let message: String
 let onRetry: () -> Void
 var body: some View { ContentUnavailableView { Label("工作台加载失败", systemImage: "exclamationmark.triangle") } description: { Text(message) } actions: { Button("重试", action: onRetry) }.frame(maxWidth: .infinity, maxHeight: .infinity) }
}
#endif

import Foundation
import SwiftUI
import WebKit
import MarkwiseCore

struct EditorWebView: NSViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let initialText = [
            "# 欢迎使用 Markwise",
            "",
            "这是一个单画布 Markdown 编辑器技术验证版本。",
            "",
            "直接在排版画布中编辑文档。当前阶段先验证原生宿主、WebView 与 CodeMirror 之间的基础运行链路。",
            "",
            "## 开始写作",
            "",
            "- 输入 Markdown 内容",
            "- 使用标准编辑快捷键",
            "- 验证中文输入法与光标行为"
        ].joined(separator: "\n")
        let snapshot = EditorDocumentSnapshot(
            id: EditorDocumentID(),
            title: "欢迎使用 Markwise",
            text: initialText
        )
        let sessionCoordinator = EditorSessionCoordinator(snapshot: snapshot)
        let bootstrapPayload = ["docId": sessionCoordinator.documentID]
        let bootstrapData = try! JSONSerialization.data(withJSONObject: bootstrapPayload)
        let bootstrapJSON = String(decoding: bootstrapData, as: UTF8.self)
        let bootstrapScript = WKUserScript(
            source: "window.__MARKWISE_BOOT__ = \\(bootstrapJSON);",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        configuration.userContentController.addUserScript(bootstrapScript)
        let bridge = EditorBridge(sessionCoordinator: sessionCoordinator)
        configuration.userContentController.addScriptMessageHandler(
            bridge,
            contentWorld: .page,
            name: EditorBridge.channelName
        )
        context.coordinator.bridge = bridge

        let webView = WKWebView(frame: .zero, configuration: configuration)
        bridge.attach(webView)
        webView.allowsBackForwardNavigationGestures = false

        if let editorURL = Bundle.main.url(
            forResource: "index",
            withExtension: "html",
            subdirectory: "editor-dist"
        ) {
            webView.loadFileURL(
                editorURL,
                allowingReadAccessTo: editorURL.deletingLastPathComponent()
            )
        } else {
            webView.loadHTMLString(
                #"<main style="font: 15px -apple-system; padding: 32px">Editor assets not found. Run npm install && npm run build first.</main>"#,
                baseURL: nil
            )
        }
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    final class Coordinator {
        // Keep an explicit owner for the message handler's lifetime.
        var bridge: EditorBridge?
    }
}

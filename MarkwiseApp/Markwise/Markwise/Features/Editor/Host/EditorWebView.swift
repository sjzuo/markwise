#if os(macOS)
import Foundation
import SwiftUI
import WebKit
import MarkwiseCore
import MarkwiseEditor

struct EditorWebView: NSViewRepresentable {
    private let document: MarkwiseDocument?
    private let repository: (any DocumentRepository)?

    /// Retained for previews and the isolated bridge fixture only.
    init() {
        document = nil
        repository = nil
    }

    /// Creates a repository-backed editor for an explicitly selected document.
    /// Selection and restoration remain the workbench's responsibility.
    init(document: MarkwiseDocument, repository: any DocumentRepository) {
        self.document = document
        self.repository = repository
    }

    func makeCoordinator() -> Coordinator {
        if let document, let repository {
            return Coordinator(
                sessionCoordinator: EditorSessionCoordinator(
                    document: document,
                    repository: repository
                )
            )
        }
        return Coordinator(sessionCoordinator: Self.makePreviewSession())
    }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let sessionCoordinator = context.coordinator.sessionCoordinator
        let bootstrapPayload = ["docId": sessionCoordinator.documentID]
        let bootstrapJSON = (try? JSONSerialization.data(withJSONObject: bootstrapPayload))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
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

    private static func makePreviewSession() -> EditorSessionCoordinator {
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
        return EditorSessionCoordinator(
            snapshot: EditorDocumentSnapshot(
                id: EditorDocumentID(),
                title: "欢迎使用 Markwise",
                text: initialText
            )
        )
    }

    final class Coordinator {
        let sessionCoordinator: EditorSessionCoordinator
        // Keep an explicit owner for the message handler's lifetime.
        var bridge: EditorBridge?

        init(sessionCoordinator: EditorSessionCoordinator) {
            self.sessionCoordinator = sessionCoordinator
        }
    }
}

#endif

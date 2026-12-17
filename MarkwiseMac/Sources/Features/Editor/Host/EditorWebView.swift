import SwiftUI
import WebKit

struct EditorWebView: NSViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let bridge = EditorBridge()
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

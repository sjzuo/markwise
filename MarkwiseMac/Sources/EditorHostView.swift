import SwiftUI
import WebKit

struct EditorHostView: View {
    var body: some View {
        EditorWebView()
            .background(Color(nsColor: .windowBackgroundColor))
    }
}

private struct EditorWebView: NSViewRepresentable {
    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.setValue(false, forKey: " drawsBackground")
        webView.allowsBackForwardNavigationGestures = false

        if let editorURL = Bundle.module.url(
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
                "<main style='font: 15px -apple-system; padding: 32px'>Editor assets not found. Run npm install && npm run build first.</main>",
                baseURL: nil
            )
        }
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

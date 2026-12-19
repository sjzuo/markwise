import Foundation
import SwiftUI
import WebKit
import MarkwiseCore

@MainActor
struct EditorWebView: View {
    let document: MarkwiseDocument
    let repository: any DocumentRepository
    let onDocumentUpdated: () -> Void
    let onLoadFailure: (String) -> Void

    var body: some View {
        #if os(macOS)
        EditorPlatformWebView(document: document, repository: repository, onDocumentUpdated: onDocumentUpdated, onLoadFailure: onLoadFailure)
        #elseif os(iOS)
        EditorPlatformWebView(document: document, repository: repository, onDocumentUpdated: onDocumentUpdated, onLoadFailure: onLoadFailure)
        #else
        EmptyView()
        #endif
    }
}

@MainActor
private final class EditorWebViewCoordinator {
    let sessionCoordinator: EditorSessionCoordinator
    var bridge: EditorBridge?
    let onDocumentUpdated: () -> Void
    let onLoadFailure: (String) -> Void

    init(document: MarkwiseDocument, repository: any DocumentRepository, onDocumentUpdated: @escaping () -> Void, onLoadFailure: @escaping (String) -> Void) {
        sessionCoordinator = EditorSessionCoordinator(document: document, repository: repository)
        self.onDocumentUpdated = onDocumentUpdated
        self.onLoadFailure = onLoadFailure
    }
}

@MainActor
private enum EditorWebViewFactory {
    static func makeWebView(coordinator: EditorWebViewCoordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let sessionCoordinator = coordinator.sessionCoordinator
        let bootstrapPayload = ["docId": sessionCoordinator.documentID]
        let bootstrapJSON = (try? JSONSerialization.data(withJSONObject: bootstrapPayload))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        let bootstrapScript = WKUserScript(
            source: "window.__MARKWISE_BOOT__ = \(bootstrapJSON);",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        configuration.userContentController.addUserScript(bootstrapScript)

        let bridge = EditorBridge(sessionCoordinator: sessionCoordinator, onDocumentUpdated: coordinator.onDocumentUpdated, onLoadFailure: coordinator.onLoadFailure)
        configuration.userContentController.addScriptMessageHandler(
            WeakEditorScriptMessageHandler(bridge),
            contentWorld: .page,
            name: EditorBridge.channelName
        )
        coordinator.bridge = bridge

        // The scheme handler has to be registered before the web view is created,
        // otherwise `load` falls back to about:blank and macOS asks LaunchServices
        // to open the URL. `file://` pages are not allowed to load ES module
        // scripts, which is why the packaged editor is served from this scheme.
        let editorRoot = Bundle.module.url(
            forResource: "editor-dist",
            withExtension: nil
        )
        if let editorRoot {
            configuration.setURLSchemeHandler(
                EditorResourceSchemeHandler(rootDirectory: editorRoot),
                forURLScheme: EditorResourceSchemeHandler.scheme
            )
        }

        let webView = WKWebView(frame: .zero, configuration: configuration)
        bridge.attach(webView)
        webView.allowsBackForwardNavigationGestures = false

        if editorRoot != nil {
            webView.load(URLRequest(url: EditorResourceSchemeHandler.entryURL))
        } else {
            webView.loadHTMLString(
                #"<main style="font: 15px -apple-system; padding: 32px">Editor resources are missing. Run npm run build in Packages/MarkwiseEditor.</main>"#,
                baseURL: nil
            )
        }
        return webView
    }
}

#if os(macOS)
@MainActor
private struct EditorPlatformWebView: NSViewRepresentable {
    let document: MarkwiseDocument
    let repository: any DocumentRepository
    let onDocumentUpdated: () -> Void
    let onLoadFailure: (String) -> Void

    func makeCoordinator() -> EditorWebViewCoordinator {
        EditorWebViewCoordinator(document: document, repository: repository, onDocumentUpdated: onDocumentUpdated, onLoadFailure: onLoadFailure)
    }

    func makeNSView(context: Context) -> WKWebView {
        EditorWebViewFactory.makeWebView(coordinator: context.coordinator)
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
#elseif os(iOS)
@MainActor
private struct EditorPlatformWebView: UIViewRepresentable {
    let document: MarkwiseDocument
    let repository: any DocumentRepository
    let onDocumentUpdated: () -> Void
    let onLoadFailure: (String) -> Void

    func makeCoordinator() -> EditorWebViewCoordinator {
        EditorWebViewCoordinator(document: document, repository: repository, onDocumentUpdated: onDocumentUpdated, onLoadFailure: onLoadFailure)
    }

    func makeUIView(context: Context) -> WKWebView {
        EditorWebViewFactory.makeWebView(coordinator: context.coordinator)
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
#endif

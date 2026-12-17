import AppKit
import SwiftUI
import WebKit

struct EditorHostView: View {
    var body: some View {
        EditorWebView()
            .background(Color(nsColor: .windowBackgroundColor))
    }
}

private struct EditorWebView: NSViewRepresentable {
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

@MainActor
private final class EditorBridge: NSObject, WKScriptMessageHandlerWithReply {
    static let channelName = "bridge"
    private let maximumPayloadBytes = 2 * 1024 * 1024
    private let maximumClockSkewMilliseconds: Double = 5 * 60 * 1000

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage,
        replyHandler: @escaping (Any?, String?) -> Void
    ) {
        // The bridge is intentionally available only to the top-level editor document.
        guard message.frameInfo.isMainFrame else {
            replyHandler(nil, "BAD_REQUEST")
            return
        }

        guard let envelope = message.body as? [String: Any],
              Set(envelope.keys).isSubset(of: Set(["v", "type", "id", "channel", "ts", "payload", "error"])),
              let version = envelope["v"] as? Int, version == 1,
              let type = envelope["type"] as? String,
              let channel = envelope["channel"] as? String,
              channel.range(of: #"^[a-z]+(?:\.[a-zA-Z]+)+$"#, options: .regularExpression) != nil,
              let timestamp = envelope["ts"] as? Double,
              timestamp.isFinite,
              abs(Date().timeIntervalSince1970 * 1000 - timestamp) <= maximumClockSkewMilliseconds,
              let payload = envelope["payload"] as? [String: Any] else {
            replyHandler(nil, "BAD_REQUEST")
            return
        }

        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              data.count <= maximumPayloadBytes else {
            replyHandler(nil, "PAYLOAD_TOO_LARGE")
            return
        }

        switch type {
        case "request":
            guard let id = envelope["id"] as? String,
                  id.range(of: #"^[0-9a-f]{16}$"#, options: .regularExpression) != nil,
                  envelope["error"] == nil else {
                replyHandler(nil, "BAD_REQUEST")
                return
            }
            switch channel {
            case "codeblock.copy":
                guard let text = payload["text"] as? String else {
                    replyHandler(nil, "BAD_REQUEST")
                    return
                }
                NSPasteboard.general.clearContents()
                if NSPasteboard.general.setString(text, forType: .string) {
                    replyHandler(["ok": true], nil)
                } else {
                    replyHandler(nil, "IO_ERROR")
                }
            default:
                replyHandler(nil, "UNKNOWN_CHANNEL")
            }

        case "event":
            guard envelope["id"] == nil, envelope["error"] == nil else {
                replyHandler(nil, "BAD_REQUEST")
                return
            }
            // The ready event is the first lifecycle signal. Other events are
            // intentionally rejected until their EditorSession routes exist.
            guard channel == "editor.ready",
                  let protocolVersion = payload["protocolVersion"] as? Int,
                  protocolVersion == 1,
                  let engineVersion = payload["engineVersion"] as? String,
                  !engineVersion.isEmpty,
                  let capabilities = payload["capabilities"] as? [String],
                  !capabilities.isEmpty,
                  let docId = payload["docId"] as? String,
                  !docId.isEmpty else {
                replyHandler(nil, "BAD_REQUEST")
                return
            }
            replyHandler(["ok": true], nil)

        default:
            replyHandler(nil, "BAD_REQUEST")
        }
    }
}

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

@MainActor
private final class EditorBridge: NSObject, WKScriptMessageHandlerWithReply {
    static let channelName = "bridge"
    private let maximumPayloadBytes = 2 * 1024 * 1024
    private let maximumClockSkewMilliseconds: Double = 5 * 60 * 1000

    private weak var webView: WKWebView?
    private var isReady = false
    private var queuedMessages: [PendingNativeMessage] = []

    private struct PendingNativeMessage {
        let envelope: [String: Any]
        let expectsReply: Bool
        let continuation: CheckedContinuation<Any?, Error>?
    }

    private enum TransportError: Error {
        case webViewUnavailable
    }

    func attach(_ webView: WKWebView) {
        self.webView = webView
        isReady = false
    }

    /// Native → Web. Requests wait for a handler result; events are one-way.
    /// All non-theme messages queue until the validated editor.ready event.
    func send(
        _ channel: String,
        payload: [String: Any],
        expectsReply: Bool = false
    ) async throws -> Any? {
        guard channel.range(
            of: #"^[a-z]+(?:\.[a-zA-Z]+)+$"#,
            options: .regularExpression
        ) != nil else {
            throw NSError(domain: "MarkwiseBridge", code: 1)
        }

        let payloadData = try JSONSerialization.data(withJSONObject: payload)
        guard payloadData.count <= maximumPayloadBytes else {
            throw NSError(domain: "MarkwiseBridge", code: 2)
        }

        var envelope: [String: Any] = [
            "v": 1,
            "type": expectsReply ? "request" : "event",
            "channel": channel,
            "ts": Int(Date().timeIntervalSince1970 * 1000),
            "payload": payload
        ]
        if expectsReply {
            envelope["id"] = String(
                UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(16)
            ).lowercased()
        }

        guard webView != nil else { throw TransportError.webViewUnavailable }
        if isReady || channel == "theme.apply" {
            return try await invoke(envelope, expectsReply: expectsReply)
        }

        return try await withCheckedThrowingContinuation { continuation in
            queuedMessages.append(
                PendingNativeMessage(
                    envelope: envelope,
                    expectsReply: expectsReply,
                    continuation: continuation
                )
            )
        }
    }

    private func invoke(
        _ envelope: [String: Any],
        expectsReply: Bool
    ) async throws -> Any? {
        guard let webView else { throw TransportError.webViewUnavailable }
        let script = expectsReply
            ? "return await window.__bridge.handle(env)"
            : "await window.__bridge.handle(env); return null;"
        return try await webView.callAsyncJavaScript(
            script,
            arguments: ["env": envelope],
            in: nil,
            contentWorld: .page
        )
    }

    private func flushQueue() {
        let pending = queuedMessages
        queuedMessages.removeAll()

        for message in pending {
            Task { @MainActor [weak self] in
                guard let self else {
                    message.continuation?.resume(throwing: TransportError.webViewUnavailable)
                    return
                }
                do {
                    let result = try await invoke(
                        message.envelope,
                        expectsReply: message.expectsReply
                    )
                    message.continuation?.resume(returning: result)
                } catch {
                    message.continuation?.resume(throwing: error)
                }
            }
        }
    }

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
            // Do not manufacture a document identity. The real EditorSession must
            // provide docId before the editor can become ready.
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
            isReady = true
            flushQueue()
            replyHandler(["ok": true], nil)

        default:
            replyHandler(nil, "BAD_REQUEST")
        }
    }
}

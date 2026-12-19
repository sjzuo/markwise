#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif
import WebKit

@MainActor
final class EditorBridge: NSObject, WKScriptMessageHandlerWithReply {
    static let channelName = "bridge"
    private let maximumPayloadBytes = 2 * 1024 * 1024
    private let maximumDocumentPayloadBytes = 16 * 1024 * 1024
    private let maximumClockSkewMilliseconds: Double = 5 * 60 * 1000

    private let sessionCoordinator: EditorSessionCoordinator
    private let onDocumentUpdated: () -> Void
    private let onLoadFailure: (String) -> Void
    private var hasTerminalLoadFailure = false
    private weak var webView: WKWebView?
    private var isReady = false
    private var isInitializing = false
    private var queuedMessages: [PendingNativeMessage] = []
    private var queuedTimeoutTasks: [UUID: Task<Void, Never>] = [:]

    private struct PendingNativeMessage {
        let id: UUID
        let envelope: [String: Any]
        let expectsReply: Bool
        let continuation: CheckedContinuation<Any?, Error>?
    }

    private enum TransportError: Error {
        case webViewUnavailable
        case timedOut
    }

    private static let defaultRequestTimeoutNanoseconds: UInt64 = 3_000_000_000
    private static let documentLoadTimeoutNanoseconds: UInt64 = 8_000_000_000

    init(sessionCoordinator: EditorSessionCoordinator, onDocumentUpdated: @escaping () -> Void, onLoadFailure: @escaping (String) -> Void) {
        self.sessionCoordinator = sessionCoordinator
        self.onDocumentUpdated = onDocumentUpdated
        self.onLoadFailure = onLoadFailure
        super.init()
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
        expectsReply: Bool = false,
        bypassQueue: Bool = false
    ) async throws -> Any? {
        guard channel.range(
            of: #"^[a-z]+(?:\.[a-zA-Z]+)+$"#,
            options: .regularExpression
        ) != nil else {
            throw NSError(domain: "MarkwiseBridge", code: 1)
        }

        let payloadData = try JSONSerialization.data(withJSONObject: payload)
        let payloadLimit = channel == "doc.load" ? maximumDocumentPayloadBytes : maximumPayloadBytes
        guard payloadData.count <= payloadLimit else {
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
        if (isReady && !isInitializing) || channel == "theme.apply" || bypassQueue {
            return try await invoke(envelope, expectsReply: expectsReply)
        }

        let timeout = channel == "doc.load"
            ? Self.documentLoadTimeoutNanoseconds
            : Self.defaultRequestTimeoutNanoseconds

        return try await withCheckedThrowingContinuation { continuation in
            let messageID = UUID()
            queuedMessages.append(
                PendingNativeMessage(
                    id: messageID,
                    envelope: envelope,
                    expectsReply: expectsReply,
                    continuation: continuation
                )
            )
            queuedTimeoutTasks[messageID] = Task { @MainActor [weak self] in
                do {
                    try await Task.sleep(nanoseconds: timeout)
                } catch {
                    return
                }
                self?.expireQueuedMessage(id: messageID)
            }
        }
    }

    private func invoke(
        _ envelope: [String: Any],
        expectsReply: Bool
    ) async throws -> Any? {
        guard let webView else { throw TransportError.webViewUnavailable }
        let channel = envelope["channel"] as? String
        let timeoutMilliseconds = channel == "doc.load" ? 8_000 : 3_000
        let script = """
        let timer;
        try {
            const result = await Promise.race([
                window.__bridge.handle(env),
                new Promise((_, reject) => {
                    timer = setTimeout(() => reject(new Error("TIMEOUT")), timeoutMilliseconds);
                })
            ]);
            return expectsReply ? result : null;
        } finally {
            if (timer !== undefined) clearTimeout(timer);
        }
        """
        return try await webView.callAsyncJavaScript(
            script,
            arguments: [
                "env": envelope,
                "timeoutMilliseconds": timeoutMilliseconds,
                "expectsReply": expectsReply
            ],
            in: nil,
            contentWorld: .page
        )
    }

    private func expireQueuedMessage(id: UUID) {
        guard let index = queuedMessages.firstIndex(where: { $0.id == id }) else {
            queuedTimeoutTasks[id]?.cancel()
            queuedTimeoutTasks[id] = nil
            return
        }

        let message = queuedMessages.remove(at: index)
        queuedTimeoutTasks[id] = nil
        message.continuation?.resume(throwing: TransportError.timedOut)
    }

    private func flushQueue() {
        let pending = queuedMessages
        queuedMessages.removeAll()

        for message in pending {
            queuedTimeoutTasks[message.id]?.cancel()
            queuedTimeoutTasks[message.id] = nil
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
                #if os(macOS)
                NSPasteboard.general.clearContents()
                let didCopy = NSPasteboard.general.setString(text, forType: .string)
                #elseif os(iOS)
                UIPasteboard.general.string = text
                let didCopy = true
                #else
                let didCopy = false
                #endif
                if didCopy {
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

            if channel == "editor.ready" {
                if hasTerminalLoadFailure {
                    replyHandler(["ok": true], nil)
                    return
                }
                guard let protocolVersion = payload["protocolVersion"] as? Int,
                      protocolVersion == 1,
                      let engineVersion = payload["engineVersion"] as? String,
                      !engineVersion.isEmpty,
                      let capabilities = payload["capabilities"] as? [String],
                      !capabilities.isEmpty,
                      let docId = payload["docId"] as? String,
                      docId == sessionCoordinator.documentID else {
                    replyHandler(nil, "BAD_REQUEST")
                    return
                }

                // A retry may arrive while initialization is already running.
                // Acknowledge it without starting a second concurrent doc.load.
                guard !isReady && !isInitializing else {
                    replyHandler(["ok": true], nil)
                    return
                }

                isReady = true
                isInitializing = true
                replyHandler(["ok": true], nil)
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    do {
                        let payload = try await self.sessionCoordinator.documentLoadPayload()
                        _ = try await self.send(
                            "doc.load",
                            payload: payload,
                            expectsReply: true,
                            bypassQueue: true
                        )
                        self.isInitializing = false
                        self.flushQueue()
                    } catch {
                        NSLog(
                            "[MarkwiseEditor] doc.load failed for %@: %@",
                            self.sessionCoordinator.documentID,
                            String(describing: error)
                        )
                        self.isReady = false
                        self.isInitializing = false
                        let nsError = error as NSError
                        if nsError.domain == "MarkwiseBridge" && nsError.code == 2 {
                            self.hasTerminalLoadFailure = true
                            self.onLoadFailure("文稿超过编辑器单次加载上限（16 MiB），请拆分文稿后重新打开。原文稿未被修改。")
                            try? await self.webView?.evaluateJavaScript("window.dispatchEvent(new Event('markwise-editor-load-failed'))")
                        }
                    }
                }
                return
            }

            guard isReady else {
                replyHandler(nil, "NOT_READY")
                return
            }

            Task { @MainActor [sessionCoordinator, onDocumentUpdated = self.onDocumentUpdated] in
                do {
                    let result: [String: Any]
                    switch channel {
                    case "content.change":
                        result = try await sessionCoordinator.applyContentChange(payload)
                    case "content.commit":
                        result = try await sessionCoordinator.applyContentCommit(payload)
                    case "fold.change":
                        result = try await sessionCoordinator.applyFoldChange(payload)
                    case "metrics.change":
                        result = try await sessionCoordinator.applyMetrics(payload)
                    default:
                        replyHandler(nil, "UNKNOWN_CHANNEL")
                        return
                    }
                    if channel == "content.change" || channel == "content.commit" || channel == "metrics.change" {
                        onDocumentUpdated()
                    }
                    replyHandler(result, nil)
                } catch let error as BridgePayloadError {
                    replyHandler(nil, error.code)
                } catch {
                    replyHandler(nil, "INTERNAL")
                }
            }

        default:
            replyHandler(nil, "BAD_REQUEST")
        }
    }
}


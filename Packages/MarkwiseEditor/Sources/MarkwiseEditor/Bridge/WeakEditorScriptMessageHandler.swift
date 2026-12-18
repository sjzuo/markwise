import WebKit

/// Prevents WKUserContentController from owning the bridge's lifetime.
/// The representable coordinator remains the strong owner of EditorBridge.
@MainActor
final class WeakEditorScriptMessageHandler: NSObject, WKScriptMessageHandlerWithReply {
    private weak var target: EditorBridge?

    init(_ target: EditorBridge) {
        self.target = target
        super.init()
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage,
        replyHandler: @escaping (Any?, String?) -> Void
    ) {
        guard let target else {
            replyHandler(nil, "NATIVE_UNAVAILABLE")
            return
        }

        target.userContentController(
            userContentController,
            didReceive: message,
            replyHandler: replyHandler
        )
    }
}

#if os(macOS)
import SwiftUI
import MarkwiseCore

struct EditorHostView: View {
    private let editorWebView: EditorWebView
    private let editorIdentity: String

    /// Preview / isolated M0 fixture. Production workbench code should use
    /// the repository-backed initializer with an explicitly selected document.
    init() {
        editorWebView = EditorWebView()
        editorIdentity = "preview-fixture"
    }

    init(document: MarkwiseDocument, repository: any DocumentRepository) {
        editorWebView = EditorWebView(document: document, repository: repository)
        editorIdentity = document.id.rawValue.uuidString.lowercased()
    }

    var body: some View {
        editorWebView
            .id(editorIdentity)
            .background(Color(nsColor: .windowBackgroundColor))
    }
}

#endif

import SwiftUI
import MarkwiseCore

struct EditorHostView: View {
    private let editorWebView: EditorWebView

    /// Preview / isolated M0 fixture. Production workbench code should use
    /// the repository-backed initializer with an explicitly selected document.
    init() {
        editorWebView = EditorWebView()
    }

    init(document: MarkwiseDocument, repository: any DocumentRepository) {
        editorWebView = EditorWebView(document: document, repository: repository)
    }

    var body: some View {
        editorWebView
            .background(Color(nsColor: .windowBackgroundColor))
    }
}

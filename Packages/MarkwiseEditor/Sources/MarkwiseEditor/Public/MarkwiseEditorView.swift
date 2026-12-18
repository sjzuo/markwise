import SwiftUI
import MarkwiseCore

/// Self-contained SwiftUI entry point for the Markwise document editor.
@MainActor
public struct MarkwiseEditorView: View {
    private let document: MarkwiseDocument
    private let repository: any DocumentRepository

    public init(document: MarkwiseDocument, repository: any DocumentRepository) {
        self.document = document
        self.repository = repository
    }

    public var body: some View {
        EditorWebView(document: document, repository: repository)
            .id(document.id.rawValue)
    }
}

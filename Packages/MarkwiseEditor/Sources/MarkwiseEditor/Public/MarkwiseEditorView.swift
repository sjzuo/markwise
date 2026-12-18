import SwiftUI
import MarkwiseCore

/// Self-contained SwiftUI entry point for the Markwise document editor.
@MainActor
public struct MarkwiseEditorView: View {
    private let document: MarkwiseDocument
    private let repository: any DocumentRepository
    private let onDocumentUpdated: () -> Void
    @State private var loadError: String?

    public init(
        document: MarkwiseDocument,
        repository: any DocumentRepository,
        onDocumentUpdated: @escaping () -> Void = {}
    ) {
        self.document = document
        self.repository = repository
        self.onDocumentUpdated = onDocumentUpdated
    }

    public var body: some View {
        ZStack {
            EditorWebView(
                document: document,
                repository: repository,
                onDocumentUpdated: onDocumentUpdated,
                onLoadFailure: { loadError = $0 }
            )

            if let loadError {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 28))
                        .foregroundStyle(.secondary)
                    Text("无法打开这篇文稿")
                        .font(.headline)
                    Text(loadError)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)
                }
                .padding(28)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.regularMaterial)
            }
        }
        .id(document.id.rawValue)
    }
}

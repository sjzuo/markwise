import Foundation

/// Creates a document in a library/folder scope and assigns a collision-free
/// sibling title before handing the write to the persistence adapter.
public struct CreateDocument: Sendable {
    private let repository: any DocumentRepository

    public init(repository: any DocumentRepository) {
        self.repository = repository
    }

    @discardableResult
    public func execute(
        libraryID: UUID,
        folderID: FolderID? = nil,
        baseTitle: String = "无标题文稿"
    ) async throws -> MarkwiseDocument {
        let documents = try await repository.fetchDocuments(
            libraryID: libraryID,
            includingTrashed: false
        )
        let siblingTitles = documents
            .filter { $0.folderID == folderID }
            .map(\.title)
        let title = Self.uniqueTitle(baseTitle: baseTitle, existingTitles: siblingTitles)
        let document = MarkwiseDocument(
            libraryID: libraryID,
            folderID: folderID,
            title: title
        )
        return try await repository.createDocument(document)
    }

    static func uniqueTitle(baseTitle: String, existingTitles: [String]) -> String {
        let normalizedBase = baseTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = normalizedBase.isEmpty ? "无标题文稿" : normalizedBase

        guard contains(base, in: existingTitles) else { return base }

        var suffix = 2
        while contains("\(base) \(suffix)", in: existingTitles) {
            suffix += 1
        }
        return "\(base) \(suffix)"
    }

    private static func contains(_ title: String, in titles: [String]) -> Bool {
        titles.contains {
            $0.localizedCaseInsensitiveCompare(title) == .orderedSame
        }
    }
}

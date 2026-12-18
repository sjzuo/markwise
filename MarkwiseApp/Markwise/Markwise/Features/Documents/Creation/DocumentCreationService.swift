import Foundation
import SwiftData
import MarkwiseCore

/// Native persistence adapter for the platform-neutral document creation use case.
@MainActor
final class DocumentCreationService {
    private let repository: SwiftDataDocumentRepository

    init(container: ModelContainer) {
        repository = SwiftDataDocumentRepository(container: container)
    }

    func createDocument(
        in libraryID: UUID,
        folderID: FolderID? = nil
    ) async throws -> MarkwiseDocument {
        try await CreateDocument(repository: repository).execute(
            libraryID: libraryID,
            folderID: folderID
        )
    }
}

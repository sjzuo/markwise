import Foundation

public enum DocumentRepositoryError: Error, Equatable, Sendable {
    case notFound
    case libraryMismatch
    case folderMismatch
    case revisionConflict(expected: Int, actual: Int)
    case duplicateName
    case invalidParent
    case unsupportedOperation
}

/// Persistence boundary shared by database and local-folder implementations.
///
/// Implementations must scope every lookup and mutation by libraryID. Document
/// insertion must reject a case-insensitive duplicate title within the same
/// library/folder among non-trashed siblings. A save must compare expectedRevision
/// with the stored revision, persist the new body atomically, and only then return
/// the accepted document. It must not advance lastSyncedRevision merely because a
/// local write succeeded.
public protocol DocumentRepository: Sendable {
    func fetchDocument(id: DocumentID, libraryID: UUID) async throws -> MarkwiseDocument?
    func fetchDocuments(libraryID: UUID, includingTrashed: Bool) async throws -> [MarkwiseDocument]
    func createDocument(_ document: MarkwiseDocument) async throws -> MarkwiseDocument
    func renameDocument(id: DocumentID, libraryID: UUID, to title: String) async throws -> MarkwiseDocument
    func saveDocument(_ document: MarkwiseDocument, expectedRevision: Int) async throws -> MarkwiseDocument
    /// Updates editor-derived counters without changing contentRevision or updatedAt.
    func updateDocumentMetrics(id: DocumentID, libraryID: UUID, wordCount: Int, lineCount: Int) async throws
    /// Persists heading fold state without advancing the body revision or updatedAt.
    func updateDocumentFolds(id: DocumentID, libraryID: UUID, folds: [DocumentFoldState]) async throws
    func moveDocument(id: DocumentID, libraryID: UUID, to folderID: FolderID?) async throws
    func setDocumentTrashed(_ isTrashed: Bool, id: DocumentID, libraryID: UUID, at date: Date?) async throws

    func fetchFolder(id: FolderID, libraryID: UUID) async throws -> DocumentFolder?
    func fetchFolders(libraryID: UUID, includingTrashed: Bool) async throws -> [DocumentFolder]
    func createFolder(_ folder: DocumentFolder) async throws -> DocumentFolder
    func renameFolder(id: FolderID, libraryID: UUID, to name: String) async throws -> DocumentFolder
    func moveFolder(id: FolderID, libraryID: UUID, to parentID: FolderID?) async throws
    func setFolderTrashed(_ isTrashed: Bool, id: FolderID, libraryID: UUID, at date: Date?) async throws
}

public extension DocumentRepository {
    func renameDocument(id: DocumentID, libraryID: UUID, to title: String) async throws -> MarkwiseDocument {
        throw DocumentRepositoryError.unsupportedOperation
    }

    func updateDocumentFolds(id: DocumentID, libraryID: UUID, folds: [DocumentFoldState]) async throws {
        throw DocumentRepositoryError.unsupportedOperation
    }
}

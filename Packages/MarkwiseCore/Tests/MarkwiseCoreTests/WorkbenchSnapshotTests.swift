import Foundation
import XCTest
@testable import MarkwiseCore

final class WorkbenchSnapshotTests: XCTestCase {
    func testLoadsTheLastUsedLibraryAndItsNonTrashedContent() async throws {
        let first = makeLibrary("First", id: uuid(1), day: 1)
        let selected = makeLibrary("Selected", id: uuid(2), day: 2)
        let folder = DocumentFolder(libraryID: selected.id.rawValue, name: "Projects")
        let document = MarkwiseDocument(
            libraryID: selected.id.rawValue,
            folderID: folder.id,
            title: "Real document",
            body: "Saved content"
        )
        let trashed = MarkwiseDocument(
            libraryID: selected.id.rawValue,
            title: "Trashed",
            isTrashed: true
        )
        let documents = DocumentRepositoryStub(
            folders: [folder],
            documents: [document, trashed]
        )
        let loader = LoadWorkbench(
            libraryRepository: LibraryRepositoryStub(libraries: [first, selected]),
            documentRepository: documents
        )

        let result = try await loader.execute(lastUsedLibraryID: selected.id)

        XCTAssertEqual(
            result,
            .ready(try WorkbenchSnapshot(
                libraries: [first, selected],
                activeLibrary: selected,
                folders: [folder],
                documents: [document]
            ))
        )
        XCTAssertEqual(documents.lastFetchedLibraryID, selected.id.rawValue)
    }

    func testReturnsEmptyWithoutRequestingDocumentDataWhenNoLibrariesExist() async throws {
        let documents = DocumentRepositoryStub()
        let loader = LoadWorkbench(
            libraryRepository: LibraryRepositoryStub(libraries: []),
            documentRepository: documents
        )

        let result = try await loader.execute(lastUsedLibraryID: nil)

        XCTAssertEqual(result, .empty)
        XCTAssertNil(documents.lastFetchedLibraryID)
    }

    func testPreservesInaccessibleLastUsedFolderInsteadOfSwitchingLibraries() async throws {
        let inaccessible = makeLibrary(
            "Folder",
            id: uuid(1),
            day: 1,
            storageKind: .localFolder
        )
        let fallback = makeLibrary("Database", id: uuid(2), day: 2)
        let loader = LoadWorkbench(
            libraryRepository: LibraryRepositoryStub(libraries: [inaccessible, fallback]),
            documentRepository: DocumentRepositoryStub()
        )

        let result = try await loader.execute(
            lastUsedLibraryID: inaccessible.id,
            inaccessibleLocalFolderIDs: [inaccessible.id]
        )

        XCTAssertEqual(result, .requiresFolderAccess(inaccessible))
    }

    func testRejectsCrossLibraryRowsReturnedByRepository() async throws {
        let selected = makeLibrary("Selected", id: uuid(1), day: 1)
        let otherLibraryDocument = MarkwiseDocument(
            libraryID: uuid(2),
            title: "Leaked document"
        )
        let loader = LoadWorkbench(
            libraryRepository: LibraryRepositoryStub(libraries: [selected]),
            documentRepository: DocumentRepositoryStub(
                documents: [otherLibraryDocument],
                ignoresLibraryScope: true
            )
        )

        do {
            _ = try await loader.execute(lastUsedLibraryID: selected.id)
            XCTFail("Expected a repository scope violation")
        } catch {
            XCTAssertEqual(error as? WorkbenchLoadError, .repositoryScopeViolation)
        }
    }

    private func makeLibrary(
        _ name: String,
        id: UUID,
        day: Int,
        storageKind: LibraryStorageKind = .database
    ) -> Library {
        let date = Date(timeIntervalSince1970: TimeInterval(day * 86_400))
        return Library(
            id: LibraryID(rawValue: id),
            name: name,
            storageKind: storageKind,
            createdAt: date,
            updatedAt: date
        )
    }

    private func uuid(_ value: UInt8) -> UUID {
        UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, value))
    }
}

private final class LibraryRepositoryStub: LibraryRepository, @unchecked Sendable {
    let libraries: [Library]

    init(libraries: [Library]) {
        self.libraries = libraries
    }

    func fetchLibraries() async throws -> [Library] { libraries }
    func insert(_ library: Library) async throws {}
    func update(_ library: Library) async throws {}
}

private final class DocumentRepositoryStub: DocumentRepository, @unchecked Sendable {
    let folders: [DocumentFolder]
    let documents: [MarkwiseDocument]
    private(set) var lastFetchedLibraryID: UUID?
    private let ignoresLibraryScope: Bool

    init(
        folders: [DocumentFolder] = [],
        documents: [MarkwiseDocument] = [],
        ignoresLibraryScope: Bool = false
    ) {
        self.folders = folders
        self.documents = documents
        self.ignoresLibraryScope = ignoresLibraryScope
    }

    func fetchDocument(id: DocumentID, libraryID: UUID) async throws -> MarkwiseDocument? {
        documents.first { $0.id == id && $0.libraryID == libraryID }
    }

    func fetchDocuments(libraryID: UUID, includingTrashed: Bool) async throws -> [MarkwiseDocument] {
        lastFetchedLibraryID = libraryID
        return documents.filter {
            (ignoresLibraryScope || $0.libraryID == libraryID) &&
            (includingTrashed || !$0.isTrashed)
        }
    }

    func createDocument(_ document: MarkwiseDocument) async throws -> MarkwiseDocument { document }
    func saveDocument(_ document: MarkwiseDocument, expectedRevision: Int) async throws -> MarkwiseDocument { document }

    func updateDocumentMetrics(
        id: DocumentID,
        libraryID: UUID,
        wordCount: Int,
        lineCount: Int
    ) async throws {}

    func moveDocument(id: DocumentID, libraryID: UUID, to folderID: FolderID?) async throws {}
    func setDocumentTrashed(_ isTrashed: Bool, id: DocumentID, libraryID: UUID, at date: Date?) async throws {}

    func fetchFolder(id: FolderID, libraryID: UUID) async throws -> DocumentFolder? {
        folders.first { $0.id == id && $0.libraryID == libraryID }
    }

    func fetchFolders(libraryID: UUID, includingTrashed: Bool) async throws -> [DocumentFolder] {
        lastFetchedLibraryID = libraryID
        return folders.filter { $0.libraryID == libraryID && (includingTrashed || !$0.isTrashed) }
    }

    func createFolder(_ folder: DocumentFolder) async throws -> DocumentFolder { folder }
    func renameFolder(id: FolderID, libraryID: UUID, to name: String) async throws -> DocumentFolder {
        throw DocumentRepositoryError.unsupportedOperation
    }
    func moveFolder(id: FolderID, libraryID: UUID, to parentID: FolderID?) async throws {}
    func setFolderTrashed(_ isTrashed: Bool, id: FolderID, libraryID: UUID, at date: Date?) async throws {}
}

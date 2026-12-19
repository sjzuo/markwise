import XCTest
import MarkwiseCore
@testable import MarkwiseEditor

final class EditorSessionPersistenceTests: XCTestCase {
    func testConcurrentCommitsArePersistedInRevisionOrder() async throws {
        let initial = MarkwiseDocument(
            libraryID: UUID(),
            body: "初始",
            contentRevision: 4,
            lastSyncedRevision: 3
        )
        let repository = InMemoryDocumentRepository(document: initial, blocksFirstSave: true)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)
        let documentID = initial.id.rawValue.uuidString

        let first = Task {
            try await persistence.apply(EditorContentCommit(
                docId: documentID,
                baseVersion: 4,
                text: "第一版"
            ))
        }
        await repository.waitUntilFirstSaveStarts()
        let second = Task {
            try await persistence.apply(EditorContentCommit(
                docId: documentID,
                baseVersion: 5,
                text: "第二版"
            ))
        }

        var queued = 0
        for _ in 0..<10_000 {
            queued = await persistence.queuedMutationCountForTesting()
            if queued == 1 { break }
            await Task.yield()
        }
        XCTAssertEqual(queued, 1, "The second mutation should wait behind the first save.")
        await repository.releaseFirstSave()

        let firstResult = try await first.value
        let secondResult = try await second.value
        XCTAssertEqual(firstResult, .applied(contentRevision: 5))
        XCTAssertEqual(secondResult, .applied(contentRevision: 6))

        let snapshot = await persistence.snapshot()
        let saved = await repository.currentDocument()
        XCTAssertEqual(snapshot.text, "第二版")
        XCTAssertEqual(snapshot.contentRevision, 6)
        XCTAssertEqual(saved.contentRevision, 6)
        XCTAssertEqual(saved.lastSyncedRevision, 3)
    }

    func testCancelledQueuedCommitDoesNotMutateDocument() async throws {
        let initial = MarkwiseDocument(libraryID: UUID(), body: "初始", contentRevision: 4)
        let repository = InMemoryDocumentRepository(document: initial, blocksFirstSave: true)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)
        let documentID = initial.id.rawValue.uuidString

        let first = Task {
            try await persistence.apply(EditorContentCommit(
                docId: documentID,
                baseVersion: 4,
                text: "第一版"
            ))
        }
        await repository.waitUntilFirstSaveStarts()

        let cancelled = Task {
            try await persistence.apply(EditorContentCommit(
                docId: documentID,
                baseVersion: 5,
                text: "不应写入"
            ))
        }

        var queued = 0
        for _ in 0..<10_000 {
            queued = await persistence.queuedMutationCountForTesting()
            if queued == 1 { break }
            await Task.yield()
        }
        XCTAssertEqual(queued, 1)

        cancelled.cancel()
        do {
            _ = try await cancelled.value
            XCTFail("Expected the queued mutation to be cancelled.")
        } catch is CancellationError {
            // Expected: cancelled waiters are removed before they acquire the writer.
        }

        await repository.releaseFirstSave()
        _ = try await first.value

        let snapshot = await persistence.snapshot()
        let saved = await repository.currentDocument()
        XCTAssertEqual(snapshot.text, "第一版")
        XCTAssertEqual(snapshot.contentRevision, 5)
        XCTAssertEqual(saved.body, "第一版")
        XCTAssertEqual(saved.contentRevision, 5)
    }

    func testIncrementalChangePersistsValidatedUTF16Patch() async throws {
        let fold = DocumentFoldState(stableID: "heading-1", headingLevel: 2, isFolded: true)
        let initial = MarkwiseDocument(
            libraryID: UUID(),
            body: "A😀C",
            contentRevision: 9,
            folds: [fold]
        )
        let repository = InMemoryDocumentRepository(document: initial)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)

        let updatedText = "B😀D"
        let result = try await persistence.apply(EditorContentChange(
            docId: initial.id.rawValue.uuidString,
            baseVersion: 9,
            patches: [
                EditorTextPatch(from: 0, to: 1, insert: "B"),
                EditorTextPatch(from: 3, to: 4, insert: "D")
            ],
            fullTextLength: EditorContentIntegrity.fullTextLength(updatedText),
            crc32: EditorContentIntegrity.crc32Hex(updatedText)
        ))

        XCTAssertEqual(result, .applied(contentRevision: 10))
        let snapshot = await persistence.snapshot()
        let saved = await repository.currentDocument()
        XCTAssertEqual(snapshot.text, updatedText)
        XCTAssertEqual(saved.body, updatedText)
        XCTAssertEqual(saved.contentRevision, 10)
        XCTAssertEqual(saved.folds, [fold])
    }

    func testFoldChangesPersistWithoutAdvancingContentRevisionOrUpdatedAt() async throws {
        let originalDate = Date(timeIntervalSince1970: 1_700_000_000)
        let initial = MarkwiseDocument(
            libraryID: UUID(),
            body: "# A\\n内容",
            updatedAt: originalDate,
            contentRevision: 12
        )
        let repository = InMemoryDocumentRepository(document: initial)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)
        let folds = [EditorFoldRange(stableID: "012345abcdef", level: 2, folded: true)]

        try await persistence.apply(folds: folds)

        let snapshot = await persistence.snapshot()
        let saved = await repository.currentDocument()
        XCTAssertEqual(snapshot.folds, folds)
        XCTAssertEqual(saved.folds, [DocumentFoldState(
            stableID: "012345abcdef", headingLevel: 2, isFolded: true
        )])
        XCTAssertEqual(snapshot.contentRevision, 12)
        XCTAssertEqual(saved.contentRevision, 12)
        XCTAssertEqual(saved.updatedAt, originalDate)
    }

    func testInvalidFoldChangesAreRejectedBeforePersistence() async throws {
        let initial = MarkwiseDocument(libraryID: UUID(), body: "# A", contentRevision: 3)
        let repository = InMemoryDocumentRepository(document: initial)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)

        do {
            try await persistence.apply(folds: [EditorFoldRange(stableID: "bad-id", level: 7, folded: true)])
            XCTFail("Expected invalid fold state")
        } catch {
            XCTAssertEqual(error as? EditorSessionPersistenceError, .invalidFoldState)
        }

        let snapshot = await persistence.snapshot()
        let saved = await repository.currentDocument()
        XCTAssertTrue(snapshot.folds.isEmpty)
        XCTAssertTrue(saved.folds.isEmpty)
        XCTAssertEqual(saved.contentRevision, 3)
    }

    func testMetricsPersistWithoutAdvancingContentRevisionOrUpdatedAt() async throws {
        let originalDate = Date(timeIntervalSince1970: 1_700_000_000)
        let initial = MarkwiseDocument(
            libraryID: UUID(),
            body: "你好",
            updatedAt: originalDate,
            contentRevision: 8,
            lineCount: 1,
            wordCount: 2
        )
        let repository = InMemoryDocumentRepository(document: initial)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)

        try await persistence.apply(metrics: EditorMetrics(
            words: 12, chars: 20, lines: 4, readingMinutes: 1, cursorLine: 3
        ))

        let saved = await repository.currentDocument()
        let snapshot = await persistence.snapshot()
        XCTAssertEqual(saved.wordCount, 12)
        XCTAssertEqual(saved.lineCount, 4)
        XCTAssertEqual(saved.contentRevision, 8)
        XCTAssertEqual(saved.updatedAt, originalDate)
        XCTAssertEqual(snapshot.contentRevision, 8)
    }

    func testDocumentMismatchDoesNotPersist() async throws {
        let initial = MarkwiseDocument(libraryID: UUID(), body: "原文", contentRevision: 3)
        let repository = InMemoryDocumentRepository(document: initial)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)

        let result = try await persistence.apply(EditorContentCommit(
            docId: UUID().uuidString,
            baseVersion: 3,
            text: "其他文稿"
        ))

        XCTAssertEqual(result, .documentMismatch)
        let snapshot = await persistence.snapshot()
        let saved = await repository.currentDocument()
        XCTAssertEqual(snapshot.text, "原文")
        XCTAssertEqual(saved.body, "原文")
        XCTAssertEqual(saved.contentRevision, 3)
    }

    func testPersistenceFailureDoesNotPublishCandidateSession() async throws {
        let initial = MarkwiseDocument(libraryID: UUID(), body: "原文", contentRevision: 2)
        let repository = InMemoryDocumentRepository(document: initial, shouldFailSave: true)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)

        do {
            _ = try await persistence.apply(EditorContentCommit(
                docId: initial.id.rawValue.uuidString,
                baseVersion: 2,
                text: "未保存"
            ))
            XCTFail("Expected persistence failure")
        } catch {
            XCTAssertEqual(error as? EditorSessionPersistenceError, .persistenceFailure)
        }

        let snapshot = await persistence.snapshot()
        XCTAssertEqual(snapshot.text, "原文")
        XCTAssertEqual(snapshot.contentRevision, 2)
    }

    func testSaveUsesLatestRenamedDocumentMetadata() async throws {
        let initial = MarkwiseDocument(
            libraryID: UUID(),
            title: "新建文稿",
            body: "初始",
            contentRevision: 2,
            relativePath: "新建文稿.md"
        )
        let repository = InMemoryDocumentRepository(document: initial)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)

        _ = try await repository.renameDocument(
            id: initial.id,
            libraryID: initial.libraryID,
            to: "正式标题"
        )

        let result = try await persistence.apply(EditorContentCommit(
            docId: initial.id.rawValue.uuidString,
            baseVersion: 2,
            text: "重命名后首次输入"
        ))

        XCTAssertEqual(result, .applied(contentRevision: 3))
        let saved = await repository.currentDocument()
        XCTAssertEqual(saved.title, "正式标题")
        XCTAssertEqual(saved.relativePath, "正式标题.md")
        XCTAssertEqual(saved.body, "重命名后首次输入")
        XCTAssertEqual(saved.contentRevision, 3)
    }

    func testExternalFileModificationIsRejectedWithoutOverwritingIt() async throws {
        let initial = MarkwiseDocument(
            libraryID: UUID(),
            body: "初始",
            contentRevision: 2,
            fileContentHash: "baseline-hash"
        )
        let repository = InMemoryDocumentRepository(document: initial)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)

        await repository.externallyModifyDocument(body: "外部修改", fileContentHash: "external-hash")

        do {
            _ = try await persistence.apply(EditorContentCommit(
                docId: initial.id.rawValue.uuidString,
                baseVersion: 2,
                text: "画布编辑"
            ))
            XCTFail("Expected an external file modification to be rejected.")
        } catch {
            XCTAssertEqual(error as? EditorSessionPersistenceError, .revisionConflict)
        }

        let snapshot = await persistence.snapshot()
        let saved = await repository.currentDocument()
        XCTAssertEqual(snapshot.text, "初始", "A rejected write must not publish the candidate editor state.")
        XCTAssertEqual(saved.body, "外部修改", "The external file contents must remain intact.")
        XCTAssertEqual(saved.fileContentHash, "external-hash")
        XCTAssertEqual(saved.contentRevision, 2)
    }

    func testStaleRevisionIsRejectedWithoutPersistence() async throws {
        let initial = MarkwiseDocument(libraryID: UUID(), body: "原文", contentRevision: 7)
        let repository = InMemoryDocumentRepository(document: initial)
        let persistence = EditorSessionPersistence(document: initial, repository: repository)

        let result = try await persistence.apply(EditorContentCommit(
            docId: initial.id.rawValue.uuidString,
            baseVersion: 6,
            text: "过期内容"
        ))

        XCTAssertEqual(result, .versionConflict(expected: 7, received: 6))
        let snapshot = await persistence.snapshot()
        let saved = await repository.currentDocument()
        XCTAssertEqual(snapshot.text, "原文")
        XCTAssertEqual(saved.contentRevision, 7)
    }
}

private actor InMemoryDocumentRepository: DocumentRepository {
    private var document: MarkwiseDocument
    private var shouldFailSave: Bool
    private let blocksFirstSave: Bool
    private var firstSaveStarted = false
    private var firstSaveStartWaiter: CheckedContinuation<Void, Never>?
    private var firstSaveReleaseWaiter: CheckedContinuation<Void, Never>?

    init(
        document: MarkwiseDocument,
        shouldFailSave: Bool = false,
        blocksFirstSave: Bool = false
    ) {
        self.document = document
        self.shouldFailSave = shouldFailSave
        self.blocksFirstSave = blocksFirstSave
    }

    func waitUntilFirstSaveStarts() async {
        if firstSaveStarted { return }
        await withCheckedContinuation { firstSaveStartWaiter = $0 }
    }

    func releaseFirstSave() {
        firstSaveReleaseWaiter?.resume()
        firstSaveReleaseWaiter = nil
    }

    func currentDocument() -> MarkwiseDocument { document }

    func externallyModifyDocument(body: String, fileContentHash: String) {
        document.body = body
        document.fileContentHash = fileContentHash
    }

    func fetchDocument(id: DocumentID, libraryID: UUID) async throws -> MarkwiseDocument? {
        id == document.id && libraryID == document.libraryID ? document : nil
    }

    func fetchDocuments(libraryID: UUID, includingTrashed: Bool) async throws -> [MarkwiseDocument] {
        document.libraryID == libraryID ? [document] : []
    }

    func createDocument(_ document: MarkwiseDocument) async throws -> MarkwiseDocument {
        self.document = document
        return document
    }

    func renameDocument(id: DocumentID, libraryID: UUID, to title: String) async throws -> MarkwiseDocument {
        guard id == document.id, libraryID == document.libraryID else {
            throw DocumentRepositoryError.notFound
        }
        document.title = title
        document.relativePath = "\(title).md"
        return document
    }

    func saveDocument(_ candidate: MarkwiseDocument, expectedRevision: Int) async throws -> MarkwiseDocument {
        if blocksFirstSave && !firstSaveStarted {
            firstSaveStarted = true
            firstSaveStartWaiter?.resume()
            firstSaveStartWaiter = nil
            await withCheckedContinuation { firstSaveReleaseWaiter = $0 }
        }
        guard candidate.id == document.id, candidate.libraryID == document.libraryID else {
            throw DocumentRepositoryError.notFound
        }
        guard document.contentRevision == expectedRevision else {
            throw DocumentRepositoryError.revisionConflict(
                expected: expectedRevision,
                actual: document.contentRevision
            )
        }
        if let expectedHash = candidate.fileContentHash, expectedHash != document.fileContentHash {
            throw DocumentRepositoryError.revisionConflict(
                expected: expectedRevision,
                actual: expectedRevision + 1
            )
        }
        guard !shouldFailSave else {
            throw DocumentRepositoryError.unsupportedOperation
        }

        var accepted = candidate
        accepted.contentRevision = expectedRevision + 1
        document = accepted
        return accepted
    }

    func updateDocumentFolds(
        id: DocumentID,
        libraryID: UUID,
        folds: [DocumentFoldState]
    ) async throws {
        guard id == document.id, libraryID == document.libraryID else {
            throw DocumentRepositoryError.notFound
        }
        document.folds = folds
    }

    func updateDocumentMetrics(
        id: DocumentID,
        libraryID: UUID,
        wordCount: Int,
        lineCount: Int
    ) async throws {
        guard id == document.id, libraryID == document.libraryID else {
            throw DocumentRepositoryError.notFound
        }
        document.wordCount = wordCount
        document.lineCount = lineCount
    }

    func moveDocument(id: DocumentID, libraryID: UUID, to folderID: FolderID?) async throws {}
    func setDocumentTrashed(_ isTrashed: Bool, id: DocumentID, libraryID: UUID, at date: Date?) async throws {}
    func fetchFolder(id: FolderID, libraryID: UUID) async throws -> DocumentFolder? { nil }
    func fetchFolders(libraryID: UUID, includingTrashed: Bool) async throws -> [DocumentFolder] { [] }
    func createFolder(_ folder: DocumentFolder) async throws -> DocumentFolder { folder }
    func renameFolder(id: FolderID, libraryID: UUID, to name: String) async throws -> DocumentFolder {
        throw DocumentRepositoryError.unsupportedOperation
    }
    func moveFolder(id: FolderID, libraryID: UUID, to parentID: FolderID?) async throws {}
    func setFolderTrashed(_ isTrashed: Bool, id: FolderID, libraryID: UUID, at date: Date?) async throws {}
}

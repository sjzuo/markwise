import Foundation
import MarkwiseCore

public enum EditorSessionPersistenceError: Error, Equatable, Sendable {
    case revisionConflict
    case persistenceFailure
    case invalidFoldState
}

/// Serializes editor mutations around the asynchronous repository boundary.
/// Actor isolation alone is insufficient here: actors are reentrant while an
/// awaited repository operation is suspended.
public actor EditorSessionPersistence {
    private var document: MarkwiseDocument
    private let repository: any DocumentRepository
    private var session: EditorSession
    private struct Waiter {
        let id: UUID
        let continuation: CheckedContinuation<Bool, Never>
    }

    private var isProcessing = false
    private var waiters: [Waiter] = []

    public init(document: MarkwiseDocument, repository: any DocumentRepository) {
        self.document = document
        self.repository = repository
        session = EditorSession(
            snapshot: EditorDocumentSnapshot(
                id: EditorDocumentID(rawValue: document.id.rawValue),
                title: document.title,
                text: document.body,
                contentRevision: document.contentRevision,
                lastSyncedRevision: document.lastSyncedRevision,
                folds: document.folds.map {
                    EditorFoldRange(stableID: $0.stableID, level: $0.headingLevel, folded: $0.isFolded)
                }
            ),
            metrics: EditorMetrics(
                words: document.wordCount,
                chars: 0,
                lines: max(1, document.lineCount),
                readingMinutes: 0,
                cursorLine: 1
            )
        )
    }

    public func snapshot() -> EditorDocumentSnapshot {
        session.snapshot
    }

    /// Refreshes a newly-created editor session from the repository rather than
    /// trusting a potentially stale workbench list snapshot. This is especially
    /// important when a document is closed and reopened in the same app session.
    public func refreshFromRepository() async throws {
        guard let latest = try await repository.fetchDocument(
            id: document.id,
            libraryID: document.libraryID
        ) else {
            throw DocumentRepositoryError.notFound
        }

        document = latest
        session = EditorSession(
            snapshot: EditorDocumentSnapshot(
                id: EditorDocumentID(rawValue: latest.id.rawValue),
                title: latest.title,
                text: latest.body,
                contentRevision: latest.contentRevision,
                lastSyncedRevision: latest.lastSyncedRevision,
                folds: latest.folds.map {
                    EditorFoldRange(stableID: $0.stableID, level: $0.headingLevel, folded: $0.isFolded)
                }
            ),
            metrics: EditorMetrics(
                words: latest.wordCount,
                chars: latest.body.count,
                lines: max(1, latest.lineCount),
                readingMinutes: max(1, (latest.wordCount + 219) / 220),
                cursorLine: 1
            )
        )
    }

    // Internal observation point for deterministic serialization tests.
    func queuedMutationCountForTesting() -> Int {
        waiters.count
    }

    @discardableResult
    public func apply(_ change: EditorContentChange) async throws -> EditorSessionUpdate {
        guard await acquire() else { throw CancellationError() }
        defer { release() }
        try Task.checkCancellation()

        var candidate = session
        let update = candidate.apply(change)
        guard case .applied = update else { return update }
        try await persist(candidate)
        return update
    }

    @discardableResult
    public func apply(_ commit: EditorContentCommit) async throws -> EditorSessionUpdate {
        guard await acquire() else { throw CancellationError() }
        defer { release() }
        try Task.checkCancellation()

        var candidate = session
        let update = candidate.apply(commit)
        guard case .applied = update else { return update }
        try await persist(candidate)
        return update
    }

    public func apply(folds: [EditorFoldRange]) async throws {
        guard await acquire() else { throw CancellationError() }
        defer { release() }
        try Task.checkCancellation()

        guard EditorFoldRange.isValidCollection(folds) else {
            throw EditorSessionPersistenceError.invalidFoldState
        }

        var candidate = session
        guard candidate.apply(folds: folds) else {
            throw EditorSessionPersistenceError.invalidFoldState
        }
        let persistedFolds = folds.map {
            DocumentFoldState(stableID: $0.stableID, headingLevel: $0.level, isFolded: $0.folded)
        }

        do {
            try await repository.updateDocumentFolds(
                id: document.id,
                libraryID: document.libraryID,
                folds: persistedFolds
            )
            document.folds = persistedFolds
            session = candidate
        } catch {
            throw EditorSessionPersistenceError.persistenceFailure
        }
    }

    public func apply(metrics: EditorMetrics) async throws {
        guard await acquire() else { throw CancellationError() }
        defer { release() }
        try Task.checkCancellation()

        var candidate = session
        guard candidate.apply(metrics: metrics) else {
            throw EditorSessionPersistenceError.persistenceFailure
        }
        do {
            try await repository.updateDocumentMetrics(
                id: document.id,
                libraryID: document.libraryID,
                wordCount: metrics.words,
                lineCount: metrics.lines
            )
            document.wordCount = metrics.words
            document.lineCount = metrics.lines
            session = candidate
        } catch {
            throw EditorSessionPersistenceError.persistenceFailure
        }
    }

    private func persist(_ candidate: EditorSession) async throws {
        do {
            // Resolve the latest repository record immediately before writing.
            // Rename/move operations may update title or relativePath while this
            // editor session remains alive. Never save through a stale file path.
            guard let latest = try await repository.fetchDocument(
                id: document.id,
                libraryID: document.libraryID
            ) else {
                throw DocumentRepositoryError.notFound
            }
            guard latest.contentRevision == document.contentRevision else {
                throw EditorSessionPersistenceError.revisionConflict
            }

            var updated = latest
            // Keep the last successfully persisted fingerprint from this editor
            // session. The freshly fetched record may already contain external
            // file changes; adopting its hash here would bless and overwrite them.
            updated.fileContentHash = document.fileContentHash
            updated.body = candidate.snapshot.text
            updated.folds = candidate.snapshot.folds.map {
                DocumentFoldState(stableID: $0.stableID, headingLevel: $0.level, isFolded: $0.folded)
            }

            let saved = try await repository.saveDocument(
                updated,
                expectedRevision: latest.contentRevision
            )
            document = saved
            session = candidate
        } catch let error as EditorSessionPersistenceError {
            throw error
        } catch let error as DocumentRepositoryError {
            if case .revisionConflict = error {
                throw EditorSessionPersistenceError.revisionConflict
            }
            throw EditorSessionPersistenceError.persistenceFailure
        } catch {
            throw EditorSessionPersistenceError.persistenceFailure
        }
    }

    private func acquire() async -> Bool {
        if !isProcessing {
            isProcessing = true
            return true
        }

        let waiterID = UUID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                if Task.isCancelled {
                    continuation.resume(returning: false)
                } else {
                    waiters.append(Waiter(id: waiterID, continuation: continuation))
                }
            }
        } onCancel: {
            Task { await self.cancelWaiter(id: waiterID) }
        }
    }

    private func cancelWaiter(id: UUID) {
        guard let index = waiters.firstIndex(where: { $0.id == id }) else { return }
        let waiter = waiters.remove(at: index)
        waiter.continuation.resume(returning: false)
    }

    private func release() {
        if waiters.isEmpty {
            isProcessing = false
        } else {
            waiters.removeFirst().continuation.resume(returning: true)
        }
    }
}

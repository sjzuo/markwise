import Foundation
import MarkwiseCore

/// Owns one editor session and persists accepted content before acknowledging it.
@MainActor
final class EditorSessionCoordinator {
    private var session: EditorSession
    private let repository: (any DocumentRepository)?
    private var document: MarkwiseDocument?

    var documentID: String {
        session.snapshot.id.rawValue.uuidString.lowercased()
    }

    /// In-memory initializer retained for the isolated M0 bridge fixture.
    /// Production document sessions must use the repository-backed initializer.
    init(snapshot: EditorDocumentSnapshot) {
        session = EditorSession(snapshot: snapshot)
        repository = nil
        document = nil
    }

    init(document: MarkwiseDocument, repository: any DocumentRepository) {
        self.document = document
        self.repository = repository
        session = EditorSession(snapshot: EditorDocumentSnapshot(
            id: EditorDocumentID(rawValue: document.id.rawValue),
            title: document.title,
            text: document.body,
            contentRevision: document.contentRevision,
            lastSyncedRevision: document.lastSyncedRevision,
            folds: document.folds.map {
                EditorFoldRange(stableID: $0.stableID, level: $0.headingLevel, folded: $0.isFolded)
            }
        ))
    }

    func documentLoadPayload() throws -> [String: Any] {
        let payload = EditorDocumentLoadPayload(snapshot: session.snapshot, encoding: "utf-8")
        let data = try JSONEncoder().encode(payload)
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BridgePayloadError.invalidPayload
        }
        return object
    }

    func applyContentChange(_ payload: [String: Any]) async throws -> [String: Any] {
        let change = try decode(EditorContentChange.self, from: payload)
        var candidate = session
        try validate(candidate.apply(change))
        try await persist(candidate)
        return ["ok": true, "contentRevision": candidate.snapshot.contentRevision]
    }

    func applyContentCommit(_ payload: [String: Any]) async throws -> [String: Any] {
        let commit = try decode(EditorContentCommit.self, from: payload)
        var candidate = session
        try validate(candidate.apply(commit))
        try await persist(candidate)
        return ["ok": true, "contentRevision": candidate.snapshot.contentRevision]
    }

    private func persist(_ candidate: EditorSession) async throws {
        guard var current = document, let repository else {
            session = candidate
            return
        }

        current.body = candidate.snapshot.text
        current.folds = candidate.snapshot.folds.map {
            DocumentFoldState(stableID: $0.stableID, headingLevel: $0.level, isFolded: $0.folded)
        }

        do {
            let saved = try await repository.saveDocument(
                current,
                expectedRevision: document?.contentRevision ?? current.contentRevision
            )
            // Publish the candidate only after the repository confirms durable save.
            document = saved
            session = candidate
        } catch let error as DocumentRepositoryError {
            if case .revisionConflict = error {
                throw BridgePayloadError.conflict
            }
            throw BridgePayloadError.persistence
        } catch {
            throw BridgePayloadError.persistence
        }
    }

    private func validate(_ update: EditorSessionUpdate) throws {
        switch update {
        case .applied:
            return
        case .documentMismatch:
            throw BridgePayloadError.documentMismatch
        case .versionConflict:
            throw BridgePayloadError.conflict
        case .invalidPatch, .integrityMismatch:
            throw BridgePayloadError.invalidPayload
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from payload: [String: Any]) throws -> T {
        do {
            let data = try JSONSerialization.data(withJSONObject: payload)
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw BridgePayloadError.invalidPayload
        }
    }
}

enum BridgePayloadError: Error {
    case invalidPayload
    case documentMismatch
    case conflict
    case persistence

    var code: String {
        switch self {
        case .invalidPayload, .documentMismatch:
            return "BAD_REQUEST"
        case .conflict:
            return "CONFLICT"
        case .persistence:
            return "IO_ERROR"
        }
    }
}

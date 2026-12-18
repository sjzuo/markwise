#if os(macOS)
import Foundation
import MarkwiseCore
import MarkwiseEditor

/// Adapts the platform-neutral editor session to the JavaScript bridge payloads.
@MainActor
final class EditorSessionCoordinator {
    private var inMemorySession: EditorSession?
    private let persistence: EditorSessionPersistence?
    let documentID: String

    /// In-memory initializer retained for the isolated M0 bridge fixture.
    init(snapshot: EditorDocumentSnapshot) {
        inMemorySession = EditorSession(snapshot: snapshot)
        persistence = nil
        documentID = snapshot.id.rawValue.uuidString.lowercased()
    }

    /// Production sessions serialize and persist mutations in the Core actor.
    init(document: MarkwiseDocument, repository: any DocumentRepository) {
        inMemorySession = nil
        persistence = EditorSessionPersistence(document: document, repository: repository)
        documentID = document.id.rawValue.uuidString.lowercased()
    }

    func documentLoadPayload() async throws -> [String: Any] {
        let snapshot: EditorDocumentSnapshot
        if let persistence {
            snapshot = await persistence.snapshot()
        } else if let inMemorySession {
            snapshot = inMemorySession.snapshot
        } else {
            throw BridgePayloadError.persistence
        }

        let payload = EditorDocumentLoadPayload(snapshot: snapshot, encoding: "utf-8")
        let data = try JSONEncoder().encode(payload)
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BridgePayloadError.invalidPayload
        }
        return object
    }

    func applyContentChange(_ payload: [String: Any]) async throws -> [String: Any] {
        let change = try decode(EditorContentChange.self, from: payload)
        let update: EditorSessionUpdate
        if let persistence {
            do {
                update = try await persistence.apply(change)
            } catch {
                throw mapPersistenceError(error)
            }
        } else if var session = inMemorySession {
            update = session.apply(change)
            try validate(update)
            inMemorySession = session
        } else {
            throw BridgePayloadError.persistence
        }
        try validate(update)
        return ["ok": true, "contentRevision": appliedRevision(update)]
    }

    func applyContentCommit(_ payload: [String: Any]) async throws -> [String: Any] {
        let commit = try decode(EditorContentCommit.self, from: payload)
        let update: EditorSessionUpdate
        if let persistence {
            do {
                update = try await persistence.apply(commit)
            } catch {
                throw mapPersistenceError(error)
            }
        } else if var session = inMemorySession {
            update = session.apply(commit)
            try validate(update)
            inMemorySession = session
        } else {
            throw BridgePayloadError.persistence
        }
        try validate(update)
        return ["ok": true, "contentRevision": appliedRevision(update)]
    }

    func applyFoldChange(_ payload: [String: Any]) async throws -> [String: Any] {
        guard Set(payload.keys) == Set(["docId", "folds"]),
              let rawFolds = payload["folds"] as? [[String: Any]],
              rawFolds.allSatisfy({ Set($0.keys) == Set(["stableID", "level", "folded"]) }) else {
            throw BridgePayloadError.invalidPayload
        }
        let change = try decode(EditorFoldChange.self, from: payload)
        guard change.docId.caseInsensitiveCompare(documentID) == .orderedSame,
              EditorFoldRange.isValidCollection(change.folds) else {
            throw BridgePayloadError.invalidPayload
        }

        if let persistence {
            do {
                try await persistence.apply(folds: change.folds)
            } catch let error as EditorSessionPersistenceError {
                if error == .invalidFoldState { throw BridgePayloadError.invalidPayload }
                throw BridgePayloadError.persistence
            } catch {
                throw BridgePayloadError.persistence
            }
        } else if var session = inMemorySession {
            guard session.apply(folds: change.folds) else {
                throw BridgePayloadError.invalidPayload
            }
            inMemorySession = session
        } else {
            throw BridgePayloadError.persistence
        }
        return ["ok": true]
    }

    func applyMetrics(_ payload: [String: Any]) async throws -> [String: Any] {
        let metrics = try decode(EditorMetrics.self, from: payload)
        if let persistence {
            do {
                try await persistence.apply(metrics: metrics)
            } catch {
                throw mapPersistenceError(error)
            }
        } else if var session = inMemorySession {
            guard session.apply(metrics: metrics) else {
                throw BridgePayloadError.invalidPayload
            }
            inMemorySession = session
        } else {
            throw BridgePayloadError.persistence
        }
        return ["ok": true]
    }

    private func appliedRevision(_ update: EditorSessionUpdate) -> Int {
        guard case let .applied(contentRevision) = update else { return 0 }
        return contentRevision
    }

    private func mapPersistenceError(_ error: Error) -> BridgePayloadError {
        guard let error = error as? EditorSessionPersistenceError else {
            return .persistence
        }
        switch error {
        case .revisionConflict:
            return .conflict
        case .persistenceFailure:
            return .persistence
        case .invalidFoldState:
            return .invalidPayload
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

private struct EditorFoldChange: Decodable {
    let docId: String
    let folds: [EditorFoldRange]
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

#endif

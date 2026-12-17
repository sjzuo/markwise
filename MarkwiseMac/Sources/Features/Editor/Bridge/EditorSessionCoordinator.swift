import Foundation
import MarkwiseCore

/// Owns the in-memory editor session and translates bridge payloads at the boundary.
@MainActor
final class EditorSessionCoordinator {
    private var session: EditorSession

    var documentID: String {
        session.snapshot.id.rawValue.uuidString.lowercased()
    }

    init(snapshot: EditorDocumentSnapshot) {
        session = EditorSession(snapshot: snapshot)
    }

    func documentLoadPayload() throws -> [String: Any] {
        let payload = EditorDocumentLoadPayload(snapshot: session.snapshot, encoding: "utf-8")
        let data = try JSONEncoder().encode(payload)
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BridgePayloadError.invalidPayload
        }
        return object
    }

    func applyContentChange(_ payload: [String: Any]) throws -> [String: Any] {
        let change = try decode(EditorContentChange.self, from: payload)
        switch session.apply(change) {
        case let .applied(contentRevision):
            return ["ok": true, "contentRevision": contentRevision]
        default:
            throw BridgePayloadError.conflict
        }
    }

    func applyContentCommit(_ payload: [String: Any]) throws -> [String: Any] {
        let commit = try decode(EditorContentCommit.self, from: payload)
        switch session.apply(commit) {
        case let .applied(contentRevision):
            return ["ok": true, "contentRevision": contentRevision]
        default:
            throw BridgePayloadError.conflict
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from payload: [String: Any]) throws -> T {
        let data = try JSONSerialization.data(withJSONObject: payload)
        return try JSONDecoder().decode(type, from: data)
    }
}

enum BridgePayloadError: Error {
    case invalidPayload
    case conflict
}

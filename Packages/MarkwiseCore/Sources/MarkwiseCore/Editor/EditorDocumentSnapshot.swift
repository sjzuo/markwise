import Foundation

/// A platform-neutral snapshot passed between the native host and the editor bridge.
/// Persistence models stay outside the bridge.
public struct EditorDocumentSnapshot: Codable, Hashable, Sendable {
    public let id: EditorDocumentID
    public var title: String
    public var text: String
    public var contentRevision: Int
    public var lastSyncedRevision: Int
    public var folds: [EditorFoldRange]
    public var readOnly: Bool
    public var restoreCursor: EditorCursorPosition?

    public init(
        id: EditorDocumentID,
        title: String,
        text: String,
        contentRevision: Int = 0,
        lastSyncedRevision: Int = 0,
        folds: [EditorFoldRange] = [],
        readOnly: Bool = false,
        restoreCursor: EditorCursorPosition? = nil
    ) {
        self.id = id
        self.title = title
        self.text = text
        self.contentRevision = contentRevision
        self.lastSyncedRevision = lastSyncedRevision
        self.folds = folds
        self.readOnly = readOnly
        self.restoreCursor = restoreCursor
    }
}

/// Matches the v1.1.2 FoldRange intent persisted by the editor.
public struct EditorFoldRange: Codable, Hashable, Sendable {
    public var stableID: String
    public var level: Int
    public var folded: Bool

    public init(stableID: String, level: Int, folded: Bool) {
        self.stableID = stableID
        self.level = level
        self.folded = folded
    }

    public static func isValidCollection(_ folds: [EditorFoldRange]) -> Bool {
        var identifiers = Set<String>()
        return folds.allSatisfy { fold in
            guard fold.stableID.range(of: "^[0-9a-f]{12}$", options: .regularExpression) != nil,
                  (1...6).contains(fold.level),
                  identifiers.insert(fold.stableID).inserted else {
                return false
            }
            return true
        }
    }
}

/// One-based line and zero-based character column used by doc.load restoration.
public struct EditorCursorPosition: Codable, Hashable, Sendable {
    public var line: Int
    public var ch: Int

    public init(line: Int, ch: Int) {
        self.line = line
        self.ch = ch
    }
}

/// Exact native-to-web doc.load payload. The document identifier is serialized
/// as a UUID string rather than Swift's synthesized UUID object representation.
public struct EditorDocumentLoadPayload: Codable, Hashable, Sendable {
    public let documentId: String
    public let text: String
    public let encoding: String
    public let version: Int
    public let folds: [EditorFoldRange]
    public let readOnly: Bool
    public let restoreCursor: EditorCursorPosition?

    public init(snapshot: EditorDocumentSnapshot, encoding: String) {
        self.documentId = snapshot.id.rawValue.uuidString.lowercased()
        self.text = snapshot.text
        self.encoding = encoding
        self.version = snapshot.contentRevision
        self.folds = snapshot.folds
        self.readOnly = snapshot.readOnly
        self.restoreCursor = snapshot.restoreCursor
    }
}

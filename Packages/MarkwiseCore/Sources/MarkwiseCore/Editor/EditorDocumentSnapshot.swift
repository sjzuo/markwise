import Foundation

/// A platform-neutral snapshot passed between the native host and the editor bridge.
/// It deliberately contains values only; persistence models stay outside the bridge.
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

/// Fold state mirrors the v1.1.2 bridge payload without depending on UI types.
public struct EditorFoldRange: Codable, Hashable, Sendable {
    public var stableID: String
    public var headingLevel: Int
    public var isFolded: Bool

    public init(stableID: String, headingLevel: Int, isFolded: Bool) {
        self.stableID = stableID
        self.headingLevel = headingLevel
        self.isFolded = isFolded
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

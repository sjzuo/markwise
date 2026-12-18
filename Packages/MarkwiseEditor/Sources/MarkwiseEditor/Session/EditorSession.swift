import Foundation

/// A UTF-16 range replacement emitted by CodeMirror's ChangeSet.
public struct EditorTextPatch: Codable, Hashable, Sendable {
    public let from: Int
    public let to: Int
    public let insert: String

    public init(from: Int, to: Int, insert: String) {
        self.from = from
        self.to = to
        self.insert = insert
    }
}

/// A validated content.change payload, limited to the fields whose types are
/// explicitly defined by the v1.1.2 bridge contract.
public struct EditorContentChange: Codable, Hashable, Sendable {
    public let docId: String
    public let baseVersion: Int
    public let patches: [EditorTextPatch]
    public let fullTextLength: Int
    public let crc32: String

    public init(
        docId: String,
        baseVersion: Int,
        patches: [EditorTextPatch],
        fullTextLength: Int,
        crc32: String
    ) {
        self.docId = docId
        self.baseVersion = baseVersion
        self.patches = patches
        self.fullTextLength = fullTextLength
        self.crc32 = crc32
    }
}

/// The full-text content.commit payload.
public struct EditorContentCommit: Codable, Hashable, Sendable {
    public let docId: String
    public let baseVersion: Int
    public let text: String

    public init(docId: String, baseVersion: Int, text: String) {
        self.docId = docId
        self.baseVersion = baseVersion
        self.text = text
    }
}

public struct EditorMetrics: Codable, Hashable, Sendable {
    public let words: Int
    public let chars: Int
    public let lines: Int
    public let readingMinutes: Int
    public let cursorLine: Int

    public init(words: Int, chars: Int, lines: Int, readingMinutes: Int, cursorLine: Int) {
        self.words = words
        self.chars = chars
        self.lines = lines
        self.readingMinutes = readingMinutes
        self.cursorLine = cursorLine
    }
}

public enum EditorSessionUpdate: Equatable, Sendable {
    case applied(contentRevision: Int)
    case documentMismatch
    case versionConflict(expected: Int, received: Int)
    case invalidPatch
    case integrityMismatch
}

/// Platform-neutral, in-memory coordinator for one open editor document.
/// Persistence and UI state intentionally remain outside MarkwiseCore.
public struct EditorSession: Sendable {
    public private(set) var snapshot: EditorDocumentSnapshot
    public private(set) var metrics: EditorMetrics

    public init(snapshot: EditorDocumentSnapshot, metrics: EditorMetrics = EditorMetrics(
        words: 0, chars: 0, lines: 1, readingMinutes: 0, cursorLine: 1
    )) {
        self.snapshot = snapshot
        self.metrics = metrics
    }

    /// Replaces persisted fold intent without changing the document body revision.
    @discardableResult
    public mutating func apply(folds: [EditorFoldRange]) -> Bool {
        guard EditorFoldRange.isValidCollection(folds) else { return false }
        snapshot.folds = folds
        return true
    }

    /// Metrics are editor-authored derived data; native code validates and stores
    /// them but never recalculates the product's language-specific word count.
    @discardableResult
    public mutating func apply(metrics: EditorMetrics) -> Bool {
        guard metrics.words >= 0, metrics.chars >= 0, metrics.lines >= 1,
              metrics.readingMinutes >= 0, metrics.cursorLine >= 1 else { return false }
        self.metrics = metrics
        return true
    }

    /// Applies CodeMirror UTF-16 offsets against the exact document revision
    /// from which the ChangeSet was produced.
    @discardableResult
    public mutating func apply(_ change: EditorContentChange) -> EditorSessionUpdate {
        guard matchesDocument(change.docId) else { return .documentMismatch }
        guard change.baseVersion == snapshot.contentRevision else {
            return .versionConflict(
                expected: snapshot.contentRevision,
                received: change.baseVersion
            )
        }
        guard let updatedText = applying(change.patches, to: snapshot.text) else {
            return .invalidPatch
        }
        guard change.fullTextLength >= 0,
              EditorContentIntegrity.isValidCRC32(change.crc32),
              EditorContentIntegrity.fullTextLength(updatedText) == change.fullTextLength,
              EditorContentIntegrity.crc32Hex(updatedText) == change.crc32 else {
            return .integrityMismatch
        }

        snapshot.text = updatedText
        snapshot.contentRevision += 1
        return .applied(contentRevision: snapshot.contentRevision)
    }

    /// A full commit is accepted only when it is based on the current native
    /// revision. A stale commit is left untouched for the caller to merge.
    @discardableResult
    public mutating func apply(_ commit: EditorContentCommit) -> EditorSessionUpdate {
        guard matchesDocument(commit.docId) else { return .documentMismatch }
        guard commit.baseVersion == snapshot.contentRevision else {
            return .versionConflict(
                expected: snapshot.contentRevision,
                received: commit.baseVersion
            )
        }

        snapshot.text = commit.text
        snapshot.contentRevision += 1
        return .applied(contentRevision: snapshot.contentRevision)
    }

    private func matchesDocument(_ docId: String) -> Bool {
        snapshot.id.rawValue.uuidString.caseInsensitiveCompare(docId) == .orderedSame
    }

    private func applying(_ patches: [EditorTextPatch], to text: String) -> String? {
        let source = text as NSString
        var previousEnd = 0

        for patch in patches {
            guard patch.from >= previousEnd,
                  patch.from >= 0,
                  patch.to >= patch.from,
                  patch.to <= source.length else {
                return nil
            }
            previousEnd = patch.to
        }

        let result = NSMutableString(string: text)
        for patch in patches.reversed() {
            result.replaceCharacters(
                in: NSRange(location: patch.from, length: patch.to - patch.from),
                with: patch.insert
            )
        }
        return result as String
    }
}

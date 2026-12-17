import Foundation

public enum DocumentBodyStorage: String, Codable, Sendable {
    case inline
    case externalBlob
    case file
}

/// Platform-neutral document state. Persistence adapters map this value to
/// SwiftData or coordinated local-file storage without leaking those APIs here.
public struct MarkwiseDocument: Codable, Hashable, Sendable {
    public let id: DocumentID
    public let libraryID: UUID
    public var folderID: FolderID?
    public var title: String
    public var body: String
    public var bodyStorage: DocumentBodyStorage
    public var createdAt: Date
    public var updatedAt: Date
    public var contentRevision: Int
    public var lastSyncedRevision: Int
    public var byteCount: Int
    public var lineCount: Int
    public var wordCount: Int
    public var searchText: String
    public var folds: [DocumentFoldState]
    public var isPinned: Bool
    public var isTrashed: Bool
    public var trashedAt: Date?
    public var relativePath: String?
    public var fileContentHash: String?
    public var fileModifiedAt: Date?

    public init(
        id: DocumentID = DocumentID(),
        libraryID: UUID,
        folderID: FolderID? = nil,
        title: String = "无标题文稿",
        body: String = "",
        bodyStorage: DocumentBodyStorage = .inline,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        contentRevision: Int = 0,
        lastSyncedRevision: Int = 0,
        byteCount: Int = 0,
        lineCount: Int = 1,
        wordCount: Int = 0,
        searchText: String = "",
        folds: [DocumentFoldState] = [],
        isPinned: Bool = false,
        isTrashed: Bool = false,
        trashedAt: Date? = nil,
        relativePath: String? = nil,
        fileContentHash: String? = nil,
        fileModifiedAt: Date? = nil
    ) {
        self.id = id
        self.libraryID = libraryID
        self.folderID = folderID
        self.title = title
        self.body = body
        self.bodyStorage = bodyStorage
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.contentRevision = contentRevision
        self.lastSyncedRevision = lastSyncedRevision
        self.byteCount = byteCount
        self.lineCount = lineCount
        self.wordCount = wordCount
        self.searchText = searchText
        self.folds = folds
        self.isPinned = isPinned
        self.isTrashed = isTrashed
        self.trashedAt = trashedAt
        self.relativePath = relativePath
        self.fileContentHash = fileContentHash
        self.fileModifiedAt = fileModifiedAt
    }

    /// A revision is considered locally saved only when the repository has
    /// durably accepted it; adapters update this value after a successful write.
    public var hasUnsyncedChanges: Bool {
        contentRevision > lastSyncedRevision
    }
}

/// Persistence naming follows the document schema; bridge adapters map this
/// to the wire shape containing stableID, level, and folded.
public struct DocumentFoldState: Codable, Hashable, Sendable {
    public var stableID: String
    public var headingLevel: Int
    public var isFolded: Bool

    public init(stableID: String, headingLevel: Int, isFolded: Bool) {
        self.stableID = stableID
        self.headingLevel = headingLevel
        self.isFolded = isFolded
    }
}

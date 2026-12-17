import Foundation

/// Platform-neutral folder value. Parent and library identities are explicit
/// so repository queries can enforce per-library isolation.
public struct DocumentFolder: Codable, Hashable, Sendable {
    public let id: FolderID
    public let libraryID: UUID
    public var parentID: FolderID?
    public var name: String
    public var sortIndex: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var isTrashed: Bool
    public var trashedAt: Date?

    public init(
        id: FolderID = FolderID(),
        libraryID: UUID,
        parentID: FolderID? = nil,
        name: String = "新建文件夹",
        sortIndex: Int = 0,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        isTrashed: Bool = false,
        trashedAt: Date? = nil
    ) {
        self.id = id
        self.libraryID = libraryID
        self.parentID = parentID
        self.name = name
        self.sortIndex = sortIndex
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isTrashed = isTrashed
        self.trashedAt = trashedAt
    }
}

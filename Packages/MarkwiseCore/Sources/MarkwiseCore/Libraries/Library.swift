import Foundation

public struct LibraryID: Hashable, Codable, Sendable {
    public let rawValue: UUID

    public init(rawValue: UUID = UUID()) {
        self.rawValue = rawValue
    }
}

public enum LibraryStorageKind: String, Codable, CaseIterable, Sendable {
    case localFolder
    case database
}

public struct Library: Codable, Hashable, Sendable, Identifiable {
    public let id: LibraryID
    public var name: String
    public let storageKind: LibraryStorageKind
    public let createdAt: Date
    public var updatedAt: Date
    public var rootBookmark: Data?
    public var displayPath: String?

    public init(
        id: LibraryID = LibraryID(),
        name: String,
        storageKind: LibraryStorageKind,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        rootBookmark: Data? = nil,
        displayPath: String? = nil
    ) {
        self.id = id
        self.name = name
        self.storageKind = storageKind
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.rootBookmark = rootBookmark
        self.displayPath = displayPath
    }
}

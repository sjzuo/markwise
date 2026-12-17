import Foundation
import SwiftData
import MarkwiseCore

@Model
final class LibraryRecord {
    var id: UUID
    var name: String
    var storageKindRaw: String
    var createdAt: Date
    var updatedAt: Date
    var rootBookmark: Data?
    var displayPath: String?

    init(library: Library) {
        id = library.id.rawValue
        name = library.name
        storageKindRaw = library.storageKind.rawValue
        createdAt = library.createdAt
        updatedAt = library.updatedAt
        rootBookmark = library.rootBookmark
        displayPath = library.displayPath
    }

    func value() -> Library? {
        guard let storageKind = LibraryStorageKind(rawValue: storageKindRaw) else {
            return nil
        }
        return Library(
            id: LibraryID(rawValue: id),
            name: name,
            storageKind: storageKind,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rootBookmark: rootBookmark,
            displayPath: displayPath
        )
    }
}

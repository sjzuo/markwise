import Foundation
import SwiftData
import MarkwiseCore

@Model
final class FolderRecord {
    var id: UUID
    var libraryID: UUID
    var parentID: UUID?
    var name: String
    var sortIndex: Int
    var createdAt: Date
    var updatedAt: Date
    var isTrashed: Bool
    var trashedAt: Date?

    init(folder: DocumentFolder) {
        id = folder.id.rawValue
        libraryID = folder.libraryID
        parentID = folder.parentID?.rawValue
        name = folder.name
        sortIndex = folder.sortIndex
        createdAt = folder.createdAt
        updatedAt = folder.updatedAt
        isTrashed = folder.isTrashed
        trashedAt = folder.trashedAt
    }

    func value() -> DocumentFolder {
        DocumentFolder(
            id: FolderID(rawValue: id),
            libraryID: libraryID,
            parentID: parentID.map(FolderID.init(rawValue:)),
            name: name,
            sortIndex: sortIndex,
            createdAt: createdAt,
            updatedAt: updatedAt,
            isTrashed: isTrashed,
            trashedAt: trashedAt
        )
    }
}

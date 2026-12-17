import Foundation
import SwiftData
import MarkwiseCore

@Model
final class DocumentRecord {
    var id: UUID
    var libraryID: UUID
    var folderID: UUID?
    var title: String
    var body: String
    var bodyStorageRaw: String
    var createdAt: Date
    var updatedAt: Date
    var contentRevision: Int
    var lastSyncedRevision: Int
    var byteCount: Int
    var lineCount: Int
    var wordCount: Int
    var searchText: String
    var foldsData: Data?
    var isPinned: Bool
    var isTrashed: Bool
    var trashedAt: Date?
    var relativePath: String?
    var fileContentHash: String?
    var fileModifiedAt: Date?

    init(document: MarkwiseDocument) throws {
        id = document.id.rawValue
        libraryID = document.libraryID
        folderID = document.folderID?.rawValue
        title = document.title
        body = document.body
        bodyStorageRaw = document.bodyStorage.rawValue
        createdAt = document.createdAt
        updatedAt = document.updatedAt
        contentRevision = document.contentRevision
        lastSyncedRevision = document.lastSyncedRevision
        byteCount = document.byteCount
        lineCount = document.lineCount
        wordCount = document.wordCount
        searchText = document.searchText
        foldsData = try JSONEncoder().encode(document.folds)
        isPinned = document.isPinned
        isTrashed = document.isTrashed
        trashedAt = document.trashedAt
        relativePath = document.relativePath
        fileContentHash = document.fileContentHash
        fileModifiedAt = document.fileModifiedAt
    }

    func update(from document: MarkwiseDocument) throws {
        title = document.title
        body = document.body
        bodyStorageRaw = document.bodyStorage.rawValue
        folderID = document.folderID?.rawValue
        updatedAt = document.updatedAt
        contentRevision = document.contentRevision
        lastSyncedRevision = document.lastSyncedRevision
        byteCount = document.byteCount
        lineCount = document.lineCount
        wordCount = document.wordCount
        searchText = document.searchText
        foldsData = try JSONEncoder().encode(document.folds)
        isPinned = document.isPinned
        isTrashed = document.isTrashed
        trashedAt = document.trashedAt
        relativePath = document.relativePath
        fileContentHash = document.fileContentHash
        fileModifiedAt = document.fileModifiedAt
    }

    func value() -> MarkwiseDocument? {
        guard let bodyStorage = DocumentBodyStorage(rawValue: bodyStorageRaw) else {
            return nil
        }
        let folds: [DocumentFoldState]
        if let foldsData {
            guard let decoded = try? JSONDecoder().decode([DocumentFoldState].self, from: foldsData) else {
                return nil
            }
            folds = decoded
        } else {
            folds = []
        }

        return MarkwiseDocument(
            id: DocumentID(rawValue: id),
            libraryID: libraryID,
            folderID: folderID.map(FolderID.init(rawValue:)),
            title: title,
            body: body,
            bodyStorage: bodyStorage,
            createdAt: createdAt,
            updatedAt: updatedAt,
            contentRevision: contentRevision,
            lastSyncedRevision: lastSyncedRevision,
            byteCount: byteCount,
            lineCount: lineCount,
            wordCount: wordCount,
            searchText: searchText,
            folds: folds,
            isPinned: isPinned,
            isTrashed: isTrashed,
            trashedAt: trashedAt,
            relativePath: relativePath,
            fileContentHash: fileContentHash,
            fileModifiedAt: fileModifiedAt
        )
    }
}

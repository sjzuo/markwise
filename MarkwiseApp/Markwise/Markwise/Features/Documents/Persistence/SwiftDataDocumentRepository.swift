import Foundation
import SwiftData
import MarkwiseCore

@MainActor
final class SwiftDataDocumentRepository: DocumentRepository {
    private let context: ModelContext

    init(container: ModelContainer) {
        context = ModelContext(container)
    }

    func fetchDocument(id: DocumentID, libraryID: UUID) async throws -> MarkwiseDocument? {
        guard let record = try documentRecord(id: id.rawValue, libraryID: libraryID) else {
            return nil
        }
        return record.value()
    }

    func fetchDocuments(libraryID: UUID, includingTrashed: Bool) async throws -> [MarkwiseDocument] {
        let records = try context.fetch(FetchDescriptor<DocumentRecord>(
            predicate: #Predicate { $0.libraryID == libraryID }
        ))
        return records
            .filter { includingTrashed || !$0.isTrashed }
            .compactMap { $0.value() }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func createDocument(_ document: MarkwiseDocument) async throws -> MarkwiseDocument {
        guard try documentRecord(id: document.id.rawValue, libraryID: document.libraryID) == nil else {
            throw DocumentRepositoryError.duplicateName
        }
        try validateFolder(document.folderID, libraryID: document.libraryID)
        let siblingRecords = try context.fetch(FetchDescriptor<DocumentRecord>(
            predicate: #Predicate { $0.libraryID == document.libraryID }
        ))
        guard !siblingRecords.contains(where: {
            !$0.isTrashed
                && $0.folderID == document.folderID?.rawValue
                && $0.title.localizedCaseInsensitiveCompare(document.title) == .orderedSame
        }) else {
            throw DocumentRepositoryError.duplicateName
        }
        do {
            context.insert(try DocumentRecord(document: document))
            try context.save()
            return document
        } catch {
            context.rollback()
            throw error
        }
    }

    func renameDocument(id: DocumentID, libraryID: UUID, to title: String) async throws -> MarkwiseDocument {
        guard let record = try documentRecord(id: id.rawValue, libraryID: libraryID) else {
            throw DocumentRepositoryError.notFound
        }
        let normalized = try DocumentNameValidator.normalized(title)
        let siblings = try context.fetch(FetchDescriptor<DocumentRecord>(
            predicate: #Predicate { $0.libraryID == libraryID }
        ))
        guard !siblings.contains(where: {
            $0.id != id.rawValue
                && !$0.isTrashed
                && $0.folderID == record.folderID
                && $0.title.localizedCaseInsensitiveCompare(normalized) == .orderedSame
        }) else {
            throw DocumentRepositoryError.duplicateName
        }

        record.title = normalized
        record.searchText = [normalized, record.body].joined(separator: "\n")
        record.updatedAt = .now
        try saveContext()
        guard let updated = record.value() else {
            throw DocumentRepositoryError.notFound
        }
        return updated
    }

    func saveDocument(_ document: MarkwiseDocument, expectedRevision: Int) async throws -> MarkwiseDocument {
        guard let record = try documentRecord(id: document.id.rawValue, libraryID: document.libraryID) else {
            throw DocumentRepositoryError.notFound
        }
        guard record.contentRevision == expectedRevision else {
            throw DocumentRepositoryError.revisionConflict(expected: expectedRevision, actual: record.contentRevision)
        }
        try validateFolder(document.folderID, libraryID: document.libraryID)

        var accepted = document
        accepted.contentRevision = expectedRevision + 1
        accepted.updatedAt = .now
        accepted.byteCount = accepted.body.lengthOfBytes(using: .utf8)
        accepted.lineCount = accepted.body.isEmpty ? 1 : accepted.body.components(separatedBy: .newlines).count
        accepted.searchText = [accepted.title, accepted.body].joined(separator: "\n")

        do {
            try record.update(from: accepted)
            try context.save()
            return accepted
        } catch {
            context.rollback()
            throw error
        }
    }

    func updateDocumentMetrics(
        id: DocumentID,
        libraryID: UUID,
        wordCount: Int,
        lineCount: Int
    ) async throws {
        guard wordCount >= 0, lineCount >= 1 else {
            throw DocumentRepositoryError.unsupportedOperation
        }
        guard let record = try documentRecord(id: id.rawValue, libraryID: libraryID) else {
            throw DocumentRepositoryError.notFound
        }
        record.wordCount = wordCount
        record.lineCount = lineCount
        try saveContext()
    }

    func updateDocumentFolds(
        id: DocumentID,
        libraryID: UUID,
        folds: [DocumentFoldState]
    ) async throws {
        guard let record = try documentRecord(id: id.rawValue, libraryID: libraryID) else {
            throw DocumentRepositoryError.notFound
        }
        record.foldsData = try JSONEncoder().encode(folds)
        try saveContext()
    }

    func moveDocument(id: DocumentID, libraryID: UUID, to folderID: FolderID?) async throws {
        guard let record = try documentRecord(id: id.rawValue, libraryID: libraryID) else {
            throw DocumentRepositoryError.notFound
        }
        try validateFolder(folderID, libraryID: libraryID)

        let siblings = try context.fetch(FetchDescriptor<DocumentRecord>(
            predicate: #Predicate { $0.libraryID == libraryID }
        ))
        let baseTitle = record.title
        var destinationTitle = baseTitle
        var suffix = 2
        while siblings.contains(where: {
            $0.id != id.rawValue
                && !$0.isTrashed
                && $0.folderID == folderID?.rawValue
                && $0.title.localizedCaseInsensitiveCompare(destinationTitle) == .orderedSame
        }) {
            destinationTitle = "\(baseTitle) \(suffix)"
            suffix += 1
        }

        record.folderID = folderID?.rawValue
        record.title = destinationTitle
        record.searchText = [destinationTitle, record.body].joined(separator: "\n")
        record.updatedAt = .now
        try saveContext()
    }

    func setDocumentTrashed(_ isTrashed: Bool, id: DocumentID, libraryID: UUID, at date: Date?) async throws {
        guard let record = try documentRecord(id: id.rawValue, libraryID: libraryID) else {
            throw DocumentRepositoryError.notFound
        }
        if isTrashed {
            if !record.isTrashed {
                record.isTrashed = true
                record.trashedAt = date ?? .now
                record.updatedAt = .now
            }
        } else if record.isTrashed {
            record.isTrashed = false
            record.trashedAt = nil
            record.updatedAt = .now
        }
        try saveContext()
    }

    func fetchFolder(id: FolderID, libraryID: UUID) async throws -> DocumentFolder? {
        try folderRecord(id: id.rawValue, libraryID: libraryID)?.value()
    }

    func fetchFolders(libraryID: UUID, includingTrashed: Bool) async throws -> [DocumentFolder] {
        let records = try context.fetch(FetchDescriptor<FolderRecord>(
            predicate: #Predicate { $0.libraryID == libraryID },
            sortBy: [SortDescriptor(\.sortIndex), SortDescriptor(\.createdAt)]
        ))
        return records.filter { includingTrashed || !$0.isTrashed }.map { $0.value() }
    }

    func createFolder(_ folder: DocumentFolder) async throws -> DocumentFolder {
        guard try folderRecord(id: folder.id.rawValue, libraryID: folder.libraryID) == nil else {
            throw DocumentRepositoryError.duplicateName
        }
        try validateParent(folder.parentID, libraryID: folder.libraryID)
        let normalizedName = try DocumentNameValidator.normalized(folder.name)
        let siblings = try context.fetch(FetchDescriptor<FolderRecord>(
            predicate: #Predicate { $0.libraryID == folder.libraryID }
        ))
        guard !siblings.contains(where: {
            !$0.isTrashed
                && $0.parentID == folder.parentID?.rawValue
                && $0.name.localizedCaseInsensitiveCompare(normalizedName) == .orderedSame
        }) else {
            throw DocumentRepositoryError.duplicateName
        }
        var normalizedFolder = folder
        normalizedFolder.name = normalizedName
        do {
            context.insert(FolderRecord(folder: normalizedFolder))
            try context.save()
            return normalizedFolder
        } catch {
            context.rollback()
            throw error
        }
    }

    func renameFolder(id: FolderID, libraryID: UUID, to name: String) async throws -> DocumentFolder {
        guard let record = try folderRecord(id: id.rawValue, libraryID: libraryID) else {
            throw DocumentRepositoryError.notFound
        }
        let normalized = try DocumentNameValidator.normalized(name)
        let siblings = try context.fetch(FetchDescriptor<FolderRecord>(
            predicate: #Predicate { $0.libraryID == libraryID }
        ))
        guard !siblings.contains(where: {
            $0.id != id.rawValue
                && !$0.isTrashed
                && $0.parentID == record.parentID
                && $0.name.localizedCaseInsensitiveCompare(normalized) == .orderedSame
        }) else {
            throw DocumentRepositoryError.duplicateName
        }
        record.name = normalized
        record.updatedAt = .now
        try saveContext()
        return record.value()
    }

    func moveFolder(id: FolderID, libraryID: UUID, to parentID: FolderID?) async throws {
        guard let record = try folderRecord(id: id.rawValue, libraryID: libraryID) else {
            throw DocumentRepositoryError.notFound
        }
        try validateParent(parentID, libraryID: libraryID)

        let siblings = try context.fetch(FetchDescriptor<FolderRecord>(
            predicate: #Predicate { $0.libraryID == libraryID }
        ))
        guard !siblings.contains(where: {
            $0.id != id.rawValue
                && !$0.isTrashed
                && $0.parentID == parentID?.rawValue
                && $0.name.localizedCaseInsensitiveCompare(record.name) == .orderedSame
        }) else {
            throw DocumentRepositoryError.duplicateName
        }

        if let parentID {
            var ancestorID: UUID? = parentID.rawValue
            while let currentID = ancestorID {
                if currentID == id.rawValue { throw DocumentRepositoryError.invalidParent }
                ancestorID = try folderRecord(id: currentID, libraryID: libraryID)?.parentID
            }
        }
        record.parentID = parentID?.rawValue
        record.updatedAt = .now
        try saveContext()
    }

    func setFolderTrashed(_ isTrashed: Bool, id: FolderID, libraryID: UUID, at date: Date?) async throws {
        guard let root = try folderRecord(id: id.rawValue, libraryID: libraryID) else {
            throw DocumentRepositoryError.notFound
        }

        let folders = try context.fetch(FetchDescriptor<FolderRecord>(
            predicate: #Predicate { $0.libraryID == libraryID }
        ))
        var subtreeIDs: Set<UUID> = [id.rawValue]
        var pendingIDs = [id.rawValue]
        while let parentID = pendingIDs.popLast() {
            let childIDs = folders
                .filter { $0.parentID == parentID }
                .map(\\.id)
                .filter { !subtreeIDs.contains($0) }
            subtreeIDs.formUnion(childIDs)
            pendingIDs.append(contentsOf: childIDs)
        }

        let documents = try context.fetch(FetchDescriptor<DocumentRecord>(
            predicate: #Predicate { $0.libraryID == libraryID }
        ))
        let now = Date.now

        if isTrashed {
            // A parent deletion must not replace an earlier, independent trash
            // timestamp. The timestamp identifies which cascade owns the state.
            let cascadeDate = root.isTrashed ? (root.trashedAt ?? date ?? now) : (date ?? now)
            for folder in folders where subtreeIDs.contains(folder.id) {
                if !folder.isTrashed {
                    folder.isTrashed = true
                    folder.trashedAt = cascadeDate
                    folder.updatedAt = now
                }
            }
            for document in documents where document.folderID.map(subtreeIDs.contains) == true {
                if !document.isTrashed {
                    document.isTrashed = true
                    document.trashedAt = cascadeDate
                    document.updatedAt = now
                }
            }
        } else {
            // Restore only records deleted by this folder's cascade. Items that
            // were already in Trash keep their own timestamp and remain there.
            let cascadeDate = root.trashedAt
            for folder in folders where subtreeIDs.contains(folder.id) {
                guard folder.isTrashed else { continue }
                if folder.id == root.id || (cascadeDate != nil && folder.trashedAt == cascadeDate) {
                    folder.isTrashed = false
                    folder.trashedAt = nil
                    folder.updatedAt = now
                }
            }
            for document in documents where document.folderID.map(subtreeIDs.contains) == true {
                guard document.isTrashed else { continue }
                if cascadeDate != nil && document.trashedAt == cascadeDate {
                    document.isTrashed = false
                    document.trashedAt = nil
                    document.updatedAt = now
                }
            }

            // A child folder restored while its parent remains in Trash becomes
            // a root-level folder, so it is immediately visible in the normal tree.
            if let parentID = root.parentID,
               let parent = try folderRecord(id: parentID, libraryID: libraryID),
               parent.isTrashed {
                root.parentID = nil
                root.updatedAt = now
            }
        }
        try saveContext()
    }

    private func documentRecord(id: UUID, libraryID: UUID) throws -> DocumentRecord? {
        try context.fetch(FetchDescriptor<DocumentRecord>(
            predicate: #Predicate { $0.id == id && $0.libraryID == libraryID }
        )).first
    }

    private func folderRecord(id: UUID, libraryID: UUID) throws -> FolderRecord? {
        try context.fetch(FetchDescriptor<FolderRecord>(
            predicate: #Predicate { $0.id == id && $0.libraryID == libraryID }
        )).first
    }

    private func validateFolder(_ folderID: FolderID?, libraryID: UUID) throws {
        guard let folderID else { return }
        guard try folderRecord(id: folderID.rawValue, libraryID: libraryID) != nil else {
            throw DocumentRepositoryError.folderMismatch
        }
    }

    private func validateParent(_ parentID: FolderID?, libraryID: UUID) throws {
        try validateFolder(parentID, libraryID: libraryID)
    }

    private func saveContext() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}

#if os(macOS)
import CryptoKit
import Foundation
import MarkwiseCore

enum LocalFolderRepositoryError: Error {
    case invalidPath
    case duplicateName
    case notFound
    case revisionConflict
    case unsupportedOperation
    case indexCorrupted
    case invalidUTF8
}

/// File-backed repository for a user-owned Markdown directory.
/// A small hidden index preserves Markwise identities without changing the
/// Markdown files or requiring a proprietary document format.
@MainActor
final class LocalFolderDocumentRepository: DocumentRepository {
    private struct Index: Codable {
        var documents: [String: UUID] = [:]
        var folders: [String: UUID] = [:]
        var trashedDocuments: Set<String> = []
        var trashedFolders: Set<String> = []
        var documentTrashDates: [String: Date] = [:]
        var folderTrashDates: [String: Date] = [:]

        private enum CodingKeys: String, CodingKey {
            case documents, folders, trashedDocuments, trashedFolders
            case documentTrashDates, folderTrashDates
        }

        init(
            documents: [String: UUID] = [:],
            folders: [String: UUID] = [:],
            trashedDocuments: Set<String> = [],
            trashedFolders: Set<String> = [],
            documentTrashDates: [String: Date] = [:],
            folderTrashDates: [String: Date] = [:]
        ) {
            self.documents = documents
            self.folders = folders
            self.trashedDocuments = trashedDocuments
            self.trashedFolders = trashedFolders
            self.documentTrashDates = documentTrashDates
            self.folderTrashDates = folderTrashDates
        }

        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            documents = try values.decodeIfPresent([String: UUID].self, forKey: .documents) ?? [:]
            folders = try values.decodeIfPresent([String: UUID].self, forKey: .folders) ?? [:]
            trashedDocuments = try values.decodeIfPresent(Set<String>.self, forKey: .trashedDocuments) ?? []
            trashedFolders = try values.decodeIfPresent(Set<String>.self, forKey: .trashedFolders) ?? []
            documentTrashDates = try values.decodeIfPresent([String: Date].self, forKey: .documentTrashDates) ?? [:]
            folderTrashDates = try values.decodeIfPresent([String: Date].self, forKey: .folderTrashDates) ?? [:]
        }
    }

    private let access: LocalFolderAccessSession
    private let fileManager = FileManager.default
    private let indexURL: URL
    private var index: Index

    init(access: LocalFolderAccessSession) throws {
        self.access = access
        indexURL = access.rootURL.appendingPathComponent(".markwise-index.json")
        if fileManager.fileExists(atPath: indexURL.path) {
            let data = try Data(contentsOf: indexURL)
            do {
                index = try JSONDecoder().decode(Index.self, from: data)
            } catch {
                // Never replace an unreadable index with an empty one: doing so
                // would discard stable document/folder identities and trash state.
                throw LocalFolderRepositoryError.indexCorrupted
            }
        } else {
            index = Index()
            try ensureIndexIsSaved()
        }
    }

    func fetchDocument(id: DocumentID, libraryID: UUID) async throws -> MarkwiseDocument? {
        try validateLibrary(libraryID)
        guard let relative = index.documents.first(where: { $0.value == id.rawValue })?.key else {
            return nil
        }
        let fileURL = try safeURL(for: relative)
        guard fileManager.fileExists(atPath: fileURL.path) else { return nil }
        return try makeDocument(from: fileURL, relativePath: relative)
    }

    func fetchDocuments(libraryID: UUID, includingTrashed: Bool) async throws -> [MarkwiseDocument] {
        try validateLibrary(libraryID)
        var results: [MarkwiseDocument] = []
        for fileURL in try markdownFiles() {
            let relative = relativePath(for: fileURL)
            let isTrashed = index.trashedDocuments.contains(relative)
            guard includingTrashed || !isTrashed else { continue }
            results.append(try makeDocument(from: fileURL, relativePath: relative))
        }
        return results.sorted { $0.updatedAt > $1.updatedAt }
    }

    private func makeDocument(from fileURL: URL, relativePath relative: String) throws -> MarkwiseDocument {
        let bodyData = try coordinatedRead(from: fileURL)
        guard let body = String(data: bodyData, encoding: .utf8) else {
            throw LocalFolderRepositoryError.invalidUTF8
        }
        let values = try fileURL.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey, .fileSizeKey])
        let folderPath = (relative as NSString).deletingLastPathComponent
        let folderID = folderPath.isEmpty || folderPath == "." ? nil : FolderID(rawValue: folderIdentity(for: folderPath))
        let id = documentIdentity(for: relative)
        let title = fileURL.deletingPathExtension().lastPathComponent
        let modified = values.contentModificationDate ?? .now
        let byteCount = values.fileSize ?? body.lengthOfBytes(using: .utf8)
        let isTrashed = index.trashedDocuments.contains(relative)
        return MarkwiseDocument(
            id: DocumentID(rawValue: id),
            libraryID: access.libraryID.rawValue,
            folderID: folderID,
            title: title,
            body: body,
            bodyStorage: .file,
            createdAt: values.creationDate ?? modified,
            updatedAt: modified,
            contentRevision: 0,
            lastSyncedRevision: 0,
            byteCount: byteCount,
            lineCount: body.isEmpty ? 1 : body.components(separatedBy: .newlines).count,
            wordCount: body.split { $0.isWhitespace || $0.isNewline }.count,
            searchText: [title, body].joined(separator: "\n"),
            isTrashed: isTrashed,
            trashedAt: isTrashed ? index.documentTrashDates[relative] : nil,
            relativePath: relative,
            fileContentHash: fileFingerprint(data: bodyData),
            fileModifiedAt: modified
        )
    }

    func createDocument(_ document: MarkwiseDocument) async throws -> MarkwiseDocument {
        try validateLibrary(document.libraryID)
        let folderURL = try directoryURL(for: document.folderID)
        let filename = try uniqueMarkdownFilename(document.title, in: folderURL)
        let target = folderURL.appendingPathComponent(filename)
        try coordinatedWrite(Data(document.body.utf8), to: target)
        let relative = relativePath(for: target)
        index.documents[relative] = document.id.rawValue
        index.trashedDocuments.remove(relative)
        index.documentTrashDates.removeValue(forKey: relative)
        try ensureIndexIsSaved()
        return try await fetchDocument(id: document.id, libraryID: document.libraryID) ?? document
    }

    func saveDocument(_ document: MarkwiseDocument, expectedRevision: Int) async throws -> MarkwiseDocument {
        try validateLibrary(document.libraryID)
        guard let oldRelative = document.relativePath else { throw LocalFolderRepositoryError.notFound }
        let oldURL = try safeURL(for: oldRelative)
        guard fileManager.fileExists(atPath: oldURL.path) else { throw LocalFolderRepositoryError.notFound }
        let currentData = try coordinatedRead(from: oldURL)
        let currentFingerprint = fileFingerprint(data: currentData)
        if let expectedFingerprint = document.fileContentHash, expectedFingerprint != currentFingerprint {
            throw LocalFolderRepositoryError.revisionConflict
        }

        let parentURL = oldURL.deletingLastPathComponent()
        let filename = try uniqueMarkdownFilename(document.title, in: parentURL, excluding: oldURL)
        let targetURL = parentURL.appendingPathComponent(filename)
        try coordinatedWrite(Data(document.body.utf8), to: targetURL)
        if targetURL != oldURL {
            try fileManager.removeItem(at: oldURL)
            let oldID = index.documents.removeValue(forKey: oldRelative)
            let newRelative = relativePath(for: targetURL)
            index.documents[newRelative] = oldID ?? document.id.rawValue
            if index.trashedDocuments.remove(oldRelative) != nil {
                index.trashedDocuments.insert(newRelative)
            }
            if let trashDate = index.documentTrashDates.removeValue(forKey: oldRelative) {
                index.documentTrashDates[newRelative] = trashDate
            }
        }
        try ensureIndexIsSaved()
        return try await fetchDocument(id: document.id, libraryID: document.libraryID) ?? document
    }

    func renameDocument(id: DocumentID, libraryID: UUID, to title: String) async throws -> MarkwiseDocument {
        try validateLibrary(libraryID)
        guard let document = try await fetchDocument(id: id, libraryID: libraryID),
              let oldRelative = document.relativePath else {
            throw LocalFolderRepositoryError.notFound
        }
        let normalized = try DocumentNameValidator.normalized(title)
        let siblings = try await fetchDocuments(libraryID: libraryID, includingTrashed: false)
            .filter { $0.id != id && $0.folderID == document.folderID }
        guard !DocumentNameValidator.conflicts(normalized, with: siblings.map(\.title)) else {
            throw DocumentRepositoryError.duplicateName
        }

        let source = try safeURL(for: oldRelative)
        let target = source.deletingLastPathComponent()
            .appendingPathComponent(sanitizedName(normalized) + ".md")
        guard source.standardizedFileURL == target.standardizedFileURL
                || !fileManager.fileExists(atPath: target.path) else {
            throw DocumentRepositoryError.duplicateName
        }
        if source.standardizedFileURL != target.standardizedFileURL {
            try fileManager.moveItem(at: source, to: target)
            let newRelative = relativePath(for: target)
            let identity = index.documents.removeValue(forKey: oldRelative) ?? id.rawValue
            index.documents[newRelative] = identity
            if index.trashedDocuments.remove(oldRelative) != nil {
                index.trashedDocuments.insert(newRelative)
            }
            if let trashDate = index.documentTrashDates.removeValue(forKey: oldRelative) {
                index.documentTrashDates[newRelative] = trashDate
            }
            try ensureIndexIsSaved()
        }
        return try await fetchDocument(id: id, libraryID: libraryID)
            ?? MarkwiseDocument(
                id: document.id,
                libraryID: document.libraryID,
                folderID: document.folderID,
                title: normalized,
                body: document.body,
                bodyStorage: document.bodyStorage,
                createdAt: document.createdAt,
                updatedAt: .now,
                relativePath: relativePath(for: target)
            )
    }

    func updateDocumentMetrics(id: DocumentID, libraryID: UUID, wordCount: Int, lineCount: Int) async throws {
        try validateLibrary(libraryID)
        guard wordCount >= 0, lineCount >= 1,
              let relative = index.documents.first(where: { $0.value == id.rawValue })?.key else {
            throw LocalFolderRepositoryError.notFound
        }
        let url = try safeURL(for: relative)
        guard fileManager.fileExists(atPath: url.path) else {
            throw LocalFolderRepositoryError.notFound
        }
    }

    func updateDocumentFolds(id: DocumentID, libraryID: UUID, folds: [DocumentFoldState]) async throws {
        try validateLibrary(libraryID)
        guard let relative = index.documents.first(where: { $0.value == id.rawValue })?.key else {
            throw LocalFolderRepositoryError.notFound
        }
        let url = try safeURL(for: relative)
        guard fileManager.fileExists(atPath: url.path) else {
            throw LocalFolderRepositoryError.notFound
        }
        // Fold state is editor metadata and is intentionally not written into Markdown.
        // A dedicated metadata record will be added when the document index schema is versioned.
    }

    func moveDocument(id: DocumentID, libraryID: UUID, to folderID: FolderID?) async throws {
        try validateLibrary(libraryID)
        guard let document = try await fetchDocument(id: id, libraryID: libraryID),
              let relative = document.relativePath else { throw LocalFolderRepositoryError.notFound }
        let source = try safeURL(for: relative)
        let destinationFolder = try directoryURL(for: folderID)
        let destination = try uniqueMarkdownURL(document.title, in: destinationFolder)
        try fileManager.moveItem(at: source, to: destination)
        let newRelative = relativePath(for: destination)
        index.documents.removeValue(forKey: relative)
        index.documents[newRelative] = id.rawValue
        if index.trashedDocuments.remove(relative) != nil { index.trashedDocuments.insert(newRelative) }
        if let trashDate = index.documentTrashDates.removeValue(forKey: relative) {
            index.documentTrashDates[newRelative] = trashDate
        }
        try ensureIndexIsSaved()
    }

    func setDocumentTrashed(_ isTrashed: Bool, id: DocumentID, libraryID: UUID, at date: Date?) async throws {
        try validateLibrary(libraryID)
        guard let document = try await fetchDocument(id: id, libraryID: libraryID),
              let relative = document.relativePath else { throw LocalFolderRepositoryError.notFound }
        let previousIndex = index
        if isTrashed {
            if index.trashedDocuments.insert(relative).inserted {
                index.documentTrashDates[relative] = date ?? .now
            }
        } else {
            index.trashedDocuments.remove(relative)
            index.documentTrashDates.removeValue(forKey: relative)
        }
        do {
            try ensureIndexIsSaved()
        } catch {
            index = previousIndex
            throw error
        }
    }

    func fetchFolder(id: FolderID, libraryID: UUID) async throws -> DocumentFolder? {
        try await fetchFolders(libraryID: libraryID, includingTrashed: true).first { $0.id == id }
    }

    func fetchFolders(libraryID: UUID, includingTrashed: Bool) async throws -> [DocumentFolder] {
        try validateLibrary(libraryID)
        var results: [DocumentFolder] = []
        let enumerator = fileManager.enumerator(
            at: access.rootURL,
            includingPropertiesForKeys: [.isDirectoryKey, .isHiddenKey, .creationDateKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )
        while let url = enumerator?.nextObject() as? URL {
            let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isHiddenKey])
            guard values.isDirectory == true, values.isHidden != true else { continue }
            let relative = relativePath(for: url)
            let trashed = index.trashedFolders.contains(relative)
            guard includingTrashed || !trashed else { continue }
            let id = folderIdentity(for: relative)
            let parentPath = (relative as NSString).deletingLastPathComponent
            let parentID = parentPath.isEmpty || parentPath == "." ? nil : FolderID(rawValue: folderIdentity(for: parentPath))
            results.append(DocumentFolder(
                id: FolderID(rawValue: id),
                libraryID: libraryID,
                parentID: parentID,
                name: url.lastPathComponent,
                isTrashed: trashed,
                trashedAt: trashed ? index.folderTrashDates[relative] : nil
            ))
            if index.folders[relative] == nil { index.folders[relative] = id }
        }
        try ensureIndexIsSaved()
        return results.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func createFolder(_ folder: DocumentFolder) async throws -> DocumentFolder {
        try validateLibrary(folder.libraryID)
        let normalized = try DocumentNameValidator.normalized(folder.name)
        let siblings = try await fetchFolders(libraryID: folder.libraryID, includingTrashed: false)
            .filter { $0.parentID == folder.parentID }
        guard !DocumentNameValidator.conflicts(normalized, with: siblings.map(\.name)) else {
            throw DocumentRepositoryError.duplicateName
        }
        let parent = try directoryURL(for: folder.parentID)
        let target = parent.appendingPathComponent(sanitizedName(normalized), isDirectory: true)
        guard !fileManager.fileExists(atPath: target.path) else { throw DocumentRepositoryError.duplicateName }
        try fileManager.createDirectory(at: target, withIntermediateDirectories: false)
        let relative = relativePath(for: target)
        index.folders[relative] = folder.id.rawValue
        try ensureIndexIsSaved()
        return DocumentFolder(id: folder.id, libraryID: folder.libraryID, parentID: folder.parentID, name: target.lastPathComponent)
    }

    func renameFolder(id: FolderID, libraryID: UUID, to name: String) async throws -> DocumentFolder {
        try validateLibrary(libraryID)
        guard let folder = try await fetchFolder(id: id, libraryID: libraryID) else { throw LocalFolderRepositoryError.notFound }
        let normalized = try DocumentNameValidator.normalized(name)
        let siblings = try await fetchFolders(libraryID: libraryID, includingTrashed: false)
            .filter { $0.id != id && $0.parentID == folder.parentID }
        guard !DocumentNameValidator.conflicts(normalized, with: siblings.map(\.name)) else {
            throw DocumentRepositoryError.duplicateName
        }
        let source = try folderURL(for: id)
        let target = source.deletingLastPathComponent().appendingPathComponent(sanitizedName(normalized), isDirectory: true)
        guard source.standardizedFileURL == target.standardizedFileURL
                || !fileManager.fileExists(atPath: target.path) else {
            throw DocumentRepositoryError.duplicateName
        }
        if source.standardizedFileURL != target.standardizedFileURL {
            try fileManager.moveItem(at: source, to: target)
            remapIndexPaths(from: relativePath(for: source), to: relativePath(for: target))
            try ensureIndexIsSaved()
        }
        return DocumentFolder(id: folder.id, libraryID: libraryID, parentID: folder.parentID, name: target.lastPathComponent)
    }

    func moveFolder(id: FolderID, libraryID: UUID, to parentID: FolderID?) async throws {
        try validateLibrary(libraryID)
        let source = try folderURL(for: id)
        let destinationFolder = try directoryURL(for: parentID)
        guard !destinationFolder.standardizedFileURL.path.hasPrefix(source.standardizedFileURL.path + "/") else {
            throw DocumentRepositoryError.invalidParent
        }
        let target = destinationFolder.appendingPathComponent(source.lastPathComponent, isDirectory: true)
        guard !fileManager.fileExists(atPath: target.path) else { throw DocumentRepositoryError.duplicateName }
        try fileManager.moveItem(at: source, to: target)
        remapIndexPaths(from: relativePath(for: source), to: relativePath(for: target))
        try ensureIndexIsSaved()
    }

    func setFolderTrashed(_ isTrashed: Bool, id: FolderID, libraryID: UUID, at date: Date?) async throws {
        try validateLibrary(libraryID)
        let previousIndex = index
        var movedDirectory: (source: URL, destination: URL)?
        var rootURL = try folderURL(for: id)
        var rootRelative = relativePath(for: rootURL)

        if !isTrashed {
            let parentPath = (rootRelative as NSString).deletingLastPathComponent
            if !parentPath.isEmpty, parentPath != ".", index.trashedFolders.contains(parentPath) {
                let destination = access.rootURL.appendingPathComponent(rootURL.lastPathComponent, isDirectory: true)
                guard !fileManager.fileExists(atPath: destination.path) else {
                    throw DocumentRepositoryError.duplicateName
                }
                try fileManager.moveItem(at: rootURL, to: destination)
                movedDirectory = (source: rootURL, destination: destination)
                let newRelative = relativePath(for: destination)
                remapIndexPaths(from: rootRelative, to: newRelative)
                rootURL = destination
                rootRelative = newRelative
            }
        }

        let subtreePrefix = rootRelative + "/"
        var folderPaths: Set<String> = [rootRelative]
        var documentPaths: Set<String> = []
        let enumerator = fileManager.enumerator(
            at: rootURL,
            includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )
        while let url = enumerator?.nextObject() as? URL {
            let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey])
            let relative = relativePath(for: url)
            if values.isDirectory == true {
                folderPaths.insert(relative)
                index.folders[relative] = index.folders[relative] ?? UUID()
            } else if values.isRegularFile == true, url.pathExtension.lowercased() == "md" {
                documentPaths.insert(relative)
                index.documents[relative] = index.documents[relative] ?? UUID()
            }
        }
        folderPaths.formUnion(index.folders.keys.filter { $0.hasPrefix(subtreePrefix) })
        documentPaths.formUnion(index.documents.keys.filter { $0.hasPrefix(subtreePrefix) })

        if isTrashed {
            let cascadeDate = index.folderTrashDates[rootRelative] ?? date ?? .now
            for path in folderPaths where !index.trashedFolders.contains(path) {
                index.trashedFolders.insert(path)
                index.folderTrashDates[path] = cascadeDate
            }
            for path in documentPaths where !index.trashedDocuments.contains(path) {
                index.trashedDocuments.insert(path)
                index.documentTrashDates[path] = cascadeDate
            }
        } else {
            let cascadeDate = index.folderTrashDates[rootRelative]
            for path in folderPaths where index.trashedFolders.contains(path) {
                if path == rootRelative || (cascadeDate != nil && index.folderTrashDates[path] == cascadeDate) {
                    index.trashedFolders.remove(path)
                    index.folderTrashDates.removeValue(forKey: path)
                }
            }
            for path in documentPaths where index.trashedDocuments.contains(path) {
                if cascadeDate != nil && index.documentTrashDates[path] == cascadeDate {
                    index.trashedDocuments.remove(path)
                    index.documentTrashDates.removeValue(forKey: path)
                }
            }
        }
        do {
            try ensureIndexIsSaved()
        } catch {
            if let movedDirectory {
                try? fileManager.moveItem(at: movedDirectory.destination, to: movedDirectory.source)
            }
            index = previousIndex
            throw error
        }
    }

    private func validateLibrary(_ id: UUID) throws {
        guard id == access.libraryID.rawValue else { throw DocumentRepositoryError.libraryMismatch }
    }

    private func markdownFiles() throws -> [URL] {
        let enumerator = fileManager.enumerator(
            at: access.rootURL,
            includingPropertiesForKeys: [.isRegularFileKey, .isHiddenKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )
        var files: [URL] = []
        while let url = enumerator?.nextObject() as? URL {
            let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isHiddenKey])
            if values.isRegularFile == true, values.isHidden != true, url.pathExtension.lowercased() == "md" {
                files.append(url)
            }
        }
        return files
    }

    private func documentIdentity(for relative: String) -> UUID {
        if let id = index.documents[relative] { return id }
        let id = UUID()
        index.documents[relative] = id
        try? ensureIndexIsSaved()
        return id
    }

    private func folderIdentity(for relative: String) -> UUID {
        if let id = index.folders[relative] { return id }
        let id = UUID()
        index.folders[relative] = id
        return id
    }

    private func directoryURL(for id: FolderID?) throws -> URL {
        guard let id else { return access.rootURL }
        return try folderURL(for: id)
    }

    private func folderURL(for id: FolderID) throws -> URL {
        if let entry = index.folders.first(where: { $0.value == id.rawValue }) {
            return try safeURL(for: entry.key)
        }
        throw LocalFolderRepositoryError.notFound
    }

    private func safeURL(for relative: String) throws -> URL {
        guard !relative.hasPrefix("/"),
              !relative.split(separator: "/").contains("..") else {
            throw LocalFolderRepositoryError.invalidPath
        }
        let url = access.rootURL.appendingPathComponent(relative).standardizedFileURL
        guard url.path == access.rootURL.path || url.path.hasPrefix(access.rootURL.path + "/") else {
            throw LocalFolderRepositoryError.invalidPath
        }
        return url
    }

    private func relativePath(for url: URL) -> String {
        let prefix = access.rootURL.standardizedFileURL.path + "/"
        return String(url.standardizedFileURL.path.dropFirst(prefix.count))
    }

    private func sanitizedName(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/:")
        let cleaned = name.components(separatedBy: invalid).joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "未命名" : cleaned
    }

    private func uniqueMarkdownFilename(_ title: String, in directory: URL, excluding: URL? = nil) throws -> String {
        let base = sanitizedName(title)
        var candidate = base + ".md"
        var suffix = 2
        while fileManager.fileExists(atPath: directory.appendingPathComponent(candidate).path),
              directory.appendingPathComponent(candidate).standardizedFileURL != excluding?.standardizedFileURL {
            candidate = "\(base) \(suffix).md"
            suffix += 1
        }
        return candidate
    }

    private func uniqueMarkdownURL(_ title: String, in directory: URL) throws -> URL {
        directory.appendingPathComponent(try uniqueMarkdownFilename(title, in: directory))
    }

    private func fileFingerprint(data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func coordinatedRead(from url: URL) throws -> Data {
        var coordinationError: NSError?
        var readError: Error?
        var result: Data?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            do { result = try Data(contentsOf: coordinatedURL) }
            catch { readError = error }
        }
        if let coordinationError { throw coordinationError }
        if let readError { throw readError }
        guard let result else { throw LocalFolderRepositoryError.notFound }
        return result
    }

    private func coordinatedWrite(_ data: Data, to url: URL) throws {
        var coordinationError: NSError?
        var writeError: Error?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { coordinatedURL in
            do { try data.write(to: coordinatedURL, options: .atomic) }
            catch { writeError = error }
        }
        if let coordinationError { throw coordinationError }
        if let writeError { throw writeError }
    }

    private func remapIndexPaths(from old: String, to new: String) {
        func remap(_ path: String) -> String? {
            guard path == old || path.hasPrefix(old + "/") else { return nil }
            return new + path.dropFirst(old.count)
        }
        for (path, id) in index.documents {
            if let mapped = remap(path) {
                index.documents.removeValue(forKey: path)
                index.documents[mapped] = id
                if index.trashedDocuments.remove(path) != nil { index.trashedDocuments.insert(mapped) }
                if let date = index.documentTrashDates.removeValue(forKey: path) { index.documentTrashDates[mapped] = date }
            }
        }
        for (path, id) in index.folders {
            if let mapped = remap(path) {
                index.folders.removeValue(forKey: path)
                index.folders[mapped] = id
                if index.trashedFolders.remove(path) != nil { index.trashedFolders.insert(mapped) }
                if let date = index.folderTrashDates.removeValue(forKey: path) { index.folderTrashDates[mapped] = date }
            }
        }
    }

    private func ensureIndexIsSaved() throws {
        let data = try JSONEncoder().encode(index)
        try data.write(to: indexURL, options: .atomic)
    }
}

#endif

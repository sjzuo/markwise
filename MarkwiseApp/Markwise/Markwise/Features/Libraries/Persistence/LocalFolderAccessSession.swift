#if os(macOS)
import Foundation
import MarkwiseCore

enum LocalFolderAccessError: Error {
    case missingBookmark
    case inaccessible
    case notDirectory
    case bookmarkResolutionFailed
}

/// Owns one security-scoped directory access for the lifetime of an open library.
/// Call close() before switching away from the library.
@MainActor
final class LocalFolderAccessSession {
    let libraryID: LibraryID
    let rootURL: URL
    private var isAccessing = false

    private init(libraryID: LibraryID, rootURL: URL, isAccessing: Bool) {
        self.libraryID = libraryID
        self.rootURL = rootURL
        self.isAccessing = isAccessing
    }

    static func open(_ library: Library) throws -> LocalFolderAccessSession {
        guard library.storageKind == .localFolder else {
            throw LocalFolderAccessError.missingBookmark
        }
        guard let bookmark = library.rootBookmark, !bookmark.isEmpty else {
            throw LocalFolderAccessError.missingBookmark
        }

        var isStale = false
        let resolvedURL: URL
        do {
            resolvedURL = try URL(
                resolvingBookmarkData: bookmark,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
        } catch {
            throw LocalFolderAccessError.bookmarkResolutionFailed
        }

        let didStartAccess = resolvedURL.startAccessingSecurityScopedResource()
        guard didStartAccess else {
            throw LocalFolderAccessError.inaccessible
        }

        do {
            let values = try resolvedURL.resourceValues(forKeys: [.isDirectoryKey])
            guard values.isDirectory == true else {
                resolvedURL.stopAccessingSecurityScopedResource()
                throw LocalFolderAccessError.notDirectory
            }

            // A stale bookmark is still usable for this session. The caller can
            // persist a refreshed bookmark without interrupting the active access.
            return LocalFolderAccessSession(
                libraryID: library.id,
                rootURL: resolvedURL.standardizedFileURL,
                isAccessing: true
            )
        } catch {
            resolvedURL.stopAccessingSecurityScopedResource()
            throw error
        }
    }

    func refreshedBookmarkIfNeeded(from library: Library) throws -> Data? {
        guard library.id == libraryID else { return nil }
        guard let existing = library.rootBookmark, !existing.isEmpty else { return nil }
        var stale = false
        _ = try URL(
            resolvingBookmarkData: existing,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &stale
        )
        guard stale else { return nil }
        return try rootURL.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }

    func close() {
        guard isAccessing else { return }
        rootURL.stopAccessingSecurityScopedResource()
        isAccessing = false
    }

    deinit {
        if isAccessing {
            rootURL.stopAccessingSecurityScopedResource()
        }
    }
}

#endif

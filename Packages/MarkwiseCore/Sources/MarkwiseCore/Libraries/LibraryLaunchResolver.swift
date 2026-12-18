import Foundation

public enum LibraryLaunchResolution: Equatable, Sendable {
    case restored(Library)
    case fallback(Library)
    case requiresFolderAccess(Library)
    case empty
}

public enum LibraryLaunchResolver {
    /// Resolves the active library without mutating the saved preference.
    ///
    /// - Parameters:
    ///   - libraries: Libraries currently registered in the local repository.
    ///   - lastUsedLibraryID: The device-local library ID saved after a successful open.
    ///   - inaccessibleLocalFolderIDs: Local-folder libraries whose security-scoped access
    ///     could not currently be established.
    public static func resolve(
        libraries: [Library],
        lastUsedLibraryID: LibraryID?,
        inaccessibleLocalFolderIDs: Set<LibraryID> = []
    ) -> LibraryLaunchResolution {
        let orderedLibraries = libraries.sorted(by: stableCreationOrder)

        if let lastUsedLibraryID,
           let lastUsedLibrary = orderedLibraries.first(where: { $0.id == lastUsedLibraryID }) {
            if requiresFolderAccess(
                for: lastUsedLibrary,
                inaccessibleIDs: inaccessibleLocalFolderIDs
            ) {
                return .requiresFolderAccess(lastUsedLibrary)
            }
            return .restored(lastUsedLibrary)
        }

        let firstAccessibleLibrary = orderedLibraries.first {
            !requiresFolderAccess(for: $0, inaccessibleIDs: inaccessibleLocalFolderIDs)
        }
        if let firstAccessibleLibrary {
            return .fallback(firstAccessibleLibrary)
        }

        if let firstRegisteredLibrary = orderedLibraries.first {
            return .requiresFolderAccess(firstRegisteredLibrary)
        }

        return .empty
    }

    private static func requiresFolderAccess(
        for library: Library,
        inaccessibleIDs: Set<LibraryID>
    ) -> Bool {
        library.storageKind == .localFolder && inaccessibleIDs.contains(library.id)
    }

    private static func stableCreationOrder(_ lhs: Library, _ rhs: Library) -> Bool {
        if lhs.createdAt != rhs.createdAt {
            return lhs.createdAt < rhs.createdAt
        }
        return lhs.id.rawValue.uuidString < rhs.id.rawValue.uuidString
    }
}

import Foundation

public struct WorkbenchSnapshot: Sendable, Equatable {
    public let libraries: [Library]
    public let activeLibrary: Library
    public let folders: [DocumentFolder]
    public let documents: [MarkwiseDocument]

    public init(
        libraries: [Library],
        activeLibrary: Library,
        folders: [DocumentFolder],
        documents: [MarkwiseDocument]
    ) throws {
        guard libraries.contains(activeLibrary),
              folders.allSatisfy({ $0.libraryID == activeLibrary.id.rawValue }),
              documents.allSatisfy({ $0.libraryID == activeLibrary.id.rawValue }) else {
            throw WorkbenchLoadError.repositoryScopeViolation
        }
        self.libraries = libraries
        self.activeLibrary = activeLibrary
        self.folders = folders.filter { !$0.isTrashed }
        self.documents = documents.filter { !$0.isTrashed }
    }
}

public enum WorkbenchLoadError: Error, Equatable, Sendable {
    case repositoryScopeViolation
}

/// Loads the data required by the populated native workbench without making
/// presentation decisions or inventing an empty-state experience.
public struct LoadWorkbench: Sendable {
    private let libraryRepository: any LibraryRepository
    private let documentRepository: any DocumentRepository

    public init(
        libraryRepository: any LibraryRepository,
        documentRepository: any DocumentRepository
    ) {
        self.libraryRepository = libraryRepository
        self.documentRepository = documentRepository
    }

    public func execute(
        lastUsedLibraryID: LibraryID?,
        inaccessibleLocalFolderIDs: Set<LibraryID> = []
    ) async throws -> WorkbenchLoadResolution {
        let libraries = try await libraryRepository.fetchLibraries()
        let resolution = LibraryLaunchResolver.resolve(
            libraries: libraries,
            lastUsedLibraryID: lastUsedLibraryID,
            inaccessibleLocalFolderIDs: inaccessibleLocalFolderIDs
        )

        switch resolution {
        case .restored(let library), .fallback(let library):
            let folders = try await documentRepository.fetchFolders(
                libraryID: library.id.rawValue,
                includingTrashed: false
            )
            let documents = try await documentRepository.fetchDocuments(
                libraryID: library.id.rawValue,
                includingTrashed: false
            )
            let snapshot = try WorkbenchSnapshot(
                libraries: libraries,
                activeLibrary: library,
                folders: folders,
                documents: documents
            )
            return .ready(snapshot)

        case .requiresFolderAccess(let library):
            return .requiresFolderAccess(library)
        case .empty:
            return .empty
        }
    }
}

public enum WorkbenchLoadResolution: Sendable, Equatable {
    case ready(WorkbenchSnapshot)
    case requiresFolderAccess(Library)
    case empty
}

#if os(macOS)
import Foundation
import Observation
import SwiftData
import MarkwiseCore

@MainActor
@Observable
final class WorkbenchViewModel {
    enum State {
        case loading
        case empty
        case requiresFolderAccess(Library)
        case localFolderStorageUnavailable(Library)
        case ready
        case failed(String)
    }

    private(set) var state: State = .loading
    private(set) var snapshot: WorkbenchSnapshot?
    private(set) var selectedDocument: MarkwiseDocument?
    private(set) var newlyCreatedDocumentID: DocumentID?

    let libraryRepository: SwiftDataLibraryRepository
    private let databaseDocumentRepository: SwiftDataDocumentRepository
    private(set) var activeDocumentRepository: any DocumentRepository
    private var localFolderAccessSession: LocalFolderAccessSession?

    private let librarySelectionStore: LibrarySelectionStore
    private let documentCreationService: DocumentCreationService
    private let libraryCreationService: LibraryCreationService

    init(container: ModelContainer) {
        libraryRepository = SwiftDataLibraryRepository(container: container)
        let documentRepository = SwiftDataDocumentRepository(container: container)
        databaseDocumentRepository = documentRepository
        activeDocumentRepository = documentRepository
        librarySelectionStore = LibrarySelectionStore()
        documentCreationService = DocumentCreationService(container: container)
        libraryCreationService = LibraryCreationService(container: container)
    }

    func load() async {
        await loadLibrary(preferredID: librarySelectionStore.lastUsedLibraryID())
    }

    func selectLibrary(_ library: Library) async {
        await loadLibrary(preferredID: library.id)
    }

    func createLibrary(
        name: String,
        storageKind: LibraryStorageKind,
        directoryURL: URL?
    ) async throws {
        let library: Library
        switch storageKind {
        case .database:
            library = try await libraryCreationService.createDatabaseLibrary(name: name)
        case .localFolder:
            guard let directoryURL else {
                throw LibraryCreationError.missingFolderAuthorization
            }
            library = try await libraryCreationService.createLocalFolderLibrary(
                name: name,
                directoryURL: directoryURL
            )
        }
        await loadLibrary(preferredID: library.id)
    }

    func selectDocument(_ document: MarkwiseDocument) {
        guard let snapshot, document.libraryID == snapshot.activeLibrary.id.rawValue else { return }
        selectedDocument = document
    }

    func createDocument(in folderID: FolderID? = nil) async throws -> MarkwiseDocument {
        guard let library = snapshot?.activeLibrary else {
            throw DocumentRepositoryError.notFound
        }
        let document = try await CreateDocument(repository: activeDocumentRepository).execute(
            libraryID: library.id.rawValue,
            folderID: folderID
        )
        try await refreshSnapshot(for: library)
        selectedDocument = snapshot?.documents.first { $0.id == document.id } ?? document
        newlyCreatedDocumentID = document.id
        return document
    }

    func createFolder(in parentID: FolderID? = nil) async throws -> DocumentFolder {
        guard let library = snapshot?.activeLibrary else {
            throw DocumentRepositoryError.notFound
        }
        let existing = try await activeDocumentRepository.fetchFolders(
            libraryID: library.id.rawValue,
            includingTrashed: false
        )
        let baseName = parentID == nil ? "新建文件夹" : "新建子文件夹"
        var candidate = baseName
        var suffix = 2
        let siblingNames = existing.filter { $0.parentID == parentID }.map(\.name)
        while DocumentNameValidator.conflicts(candidate, with: siblingNames) {
            candidate = "\(baseName) \(suffix)"
            suffix += 1
        }
        let folder = try await activeDocumentRepository.createFolder(
            DocumentFolder(libraryID: library.id.rawValue, parentID: parentID, name: candidate)
        )
        try await refreshSnapshot(for: library)
        return folder
    }

    func renameLibrary(_ library: Library, to name: String) async throws {
        let updated = try await RenameLibrary(repository: libraryRepository).execute(
            id: library.id,
            name: name
        )
        guard let current = snapshot else { return }
        let libraries = try await libraryRepository.fetchLibraries()
        let active = current.activeLibrary.id == updated.id ? updated : current.activeLibrary
        snapshot = try WorkbenchSnapshot(
            libraries: libraries,
            activeLibrary: active,
            folders: current.folders,
            documents: current.documents
        )
    }

    func renameDocument(_ document: MarkwiseDocument, to title: String) async throws {
        let updated = try await activeDocumentRepository.renameDocument(
            id: document.id,
            libraryID: document.libraryID,
            to: title
        )
        guard let library = snapshot?.activeLibrary else { return }
        try await refreshSnapshot(for: library)
        if selectedDocument?.id == updated.id {
            selectedDocument = snapshot?.documents.first { $0.id == updated.id } ?? updated
        }
    }

    func renameFolder(_ folder: DocumentFolder, to name: String) async throws {
        _ = try await activeDocumentRepository.renameFolder(
            id: folder.id,
            libraryID: folder.libraryID,
            to: name
        )
        guard let library = snapshot?.activeLibrary else { return }
        try await refreshSnapshot(for: library)
    }

    func refreshSelectedDocument() async {
        guard let selected = selectedDocument,
              let library = snapshot?.activeLibrary else { return }
        let documentID = selected.id
        do {
            try await refreshSnapshot(for: library)
            guard snapshot?.activeLibrary.id == library.id,
                  selectedDocument?.id == documentID else { return }
            selectedDocument = snapshot?.documents.first { $0.id == documentID } ?? selected
        } catch {
            // A transient refresh failure must not interrupt the editor session.
            NSLog("[MarkwiseWorkbench] document snapshot refresh failed: %@", String(describing: error))
        }
    }

    private func refreshSnapshot(for library: Library) async throws {
        let libraries = try await libraryRepository.fetchLibraries()
        let folders = try await activeDocumentRepository.fetchFolders(
            libraryID: library.id.rawValue,
            includingTrashed: false
        )
        let documents = try await activeDocumentRepository.fetchDocuments(
            libraryID: library.id.rawValue,
            includingTrashed: false
        )
        snapshot = try WorkbenchSnapshot(
            libraries: libraries,
            activeLibrary: library,
            folders: folders,
            documents: documents
        )
    }

    private func loadLibrary(preferredID: LibraryID?) async {
        state = .loading
        selectedDocument = nil
        localFolderAccessSession?.close()
        localFolderAccessSession = nil
        activeDocumentRepository = databaseDocumentRepository

        do {
            let libraries = try await libraryRepository.fetchLibraries()
            guard !libraries.isEmpty else {
                snapshot = nil
                state = .empty
                return
            }

            let inaccessibleIDs = Set(
                libraries
                    .filter { $0.storageKind == .localFolder && $0.rootBookmark == nil }
                    .map(\.id)
            )
            let resolution = LibraryLaunchResolver.resolve(
                libraries: libraries,
                lastUsedLibraryID: preferredID,
                inaccessibleLocalFolderIDs: inaccessibleIDs
            )

            let activeLibrary: Library
            switch resolution {
            case .empty:
                snapshot = nil
                state = .empty
                return
            case .requiresFolderAccess(let library):
                snapshot = nil
                state = .requiresFolderAccess(library)
                return
            case .restored(let library), .fallback(let library):
                activeLibrary = library
            }

            let selectedRepository: any DocumentRepository
            if activeLibrary.storageKind == .database {
                selectedRepository = databaseDocumentRepository
            } else {
                do {
                    let access = try LocalFolderAccessSession.open(activeLibrary)
                    let repository = try LocalFolderDocumentRepository(access: access)
                    localFolderAccessSession = access
                    selectedRepository = repository
                } catch {
                    snapshot = nil
                    state = .requiresFolderAccess(activeLibrary)
                    return
                }
            }
            activeDocumentRepository = selectedRepository

            let folders = try await selectedRepository.fetchFolders(
                libraryID: activeLibrary.id.rawValue,
                includingTrashed: false
            )
            let documents = try await selectedRepository.fetchDocuments(
                libraryID: activeLibrary.id.rawValue,
                includingTrashed: false
            )
            let loadedSnapshot = try WorkbenchSnapshot(
                libraries: libraries,
                activeLibrary: activeLibrary,
                folders: folders,
                documents: documents
            )
            snapshot = loadedSnapshot
            librarySelectionStore.recordSuccessfulOpen(of: activeLibrary.id)

            // Library restoration is independent from document/session restoration.
            // Leave document selection empty until the editor-session restore flow is connected.
            state = .ready
        } catch {
            snapshot = nil
            state = .failed(error.localizedDescription)
        }
    }
}

#endif

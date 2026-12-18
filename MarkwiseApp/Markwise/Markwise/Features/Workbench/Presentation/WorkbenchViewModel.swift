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

    func createDocument() async {
        guard let library = snapshot?.activeLibrary else { return }
        do {
            let document: MarkwiseDocument
            if library.storageKind == .database {
                document = try await documentCreationService.createDocument(in: library.id.rawValue)
            } else {
                document = try await activeDocumentRepository.createDocument(
                    MarkwiseDocument(libraryID: library.id.rawValue)
                )
            }
            let documents = try await activeDocumentRepository.fetchDocuments(
                libraryID: library.id.rawValue,
                includingTrashed: false
            )
            let folders = try await activeDocumentRepository.fetchFolders(
                libraryID: library.id.rawValue,
                includingTrashed: false
            )
            let refreshed = try WorkbenchSnapshot(
                libraries: snapshot?.libraries ?? [library],
                activeLibrary: library,
                folders: folders,
                documents: documents
            )
            snapshot = refreshed
            selectDocument(document)
        } catch {
            state = .failed(error.localizedDescription)
        }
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

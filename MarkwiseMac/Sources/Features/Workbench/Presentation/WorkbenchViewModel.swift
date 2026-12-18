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
    let documentRepository: SwiftDataDocumentRepository

    private let librarySelectionStore: LibrarySelectionStore
    private let treeStateStore: WorkbenchTreeStateStore
    private let documentCreationService: DocumentCreationService

    init(container: ModelContainer) {
        libraryRepository = SwiftDataLibraryRepository(container: container)
        documentRepository = SwiftDataDocumentRepository(container: container)
        librarySelectionStore = LibrarySelectionStore()
        treeStateStore = WorkbenchTreeStateStore()
        documentCreationService = DocumentCreationService(container: container)
    }

    func load() async {
        await loadLibrary(preferredID: librarySelectionStore.lastUsedLibraryID())
    }

    func selectLibrary(_ library: Library) async {
        await loadLibrary(preferredID: library.id)
    }

    func selectDocument(_ document: MarkwiseDocument) {
        guard let snapshot, document.libraryID == snapshot.activeLibrary.id.rawValue else { return }
        selectedDocument = document
        treeStateStore.recordOpenedDocument(document.id.rawValue, in: snapshot.activeLibrary.id)
    }

    func createDocument() async {
        guard let library = snapshot?.activeLibrary,
              library.storageKind == .database else { return }
        do {
            let document = try await documentCreationService.createDocument(in: library.id.rawValue)
            let documents = try await documentRepository.fetchDocuments(
                libraryID: library.id.rawValue,
                includingTrashed: false
            )
            let refreshed = try WorkbenchSnapshot(
                libraries: snapshot?.libraries ?? [library],
                activeLibrary: library,
                folders: snapshot?.folders ?? [],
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

            // Never route a local-folder library through the SwiftData adapter.
            // Its file-backed repository must be selected before it can be opened.
            guard activeLibrary.storageKind == .database else {
                snapshot = nil
                state = .localFolderStorageUnavailable(activeLibrary)
                return
            }

            let folders = try await documentRepository.fetchFolders(
                libraryID: activeLibrary.id.rawValue,
                includingTrashed: false
            )
            let documents = try await documentRepository.fetchDocuments(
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

            let savedDocumentID = treeStateStore.state(for: activeLibrary.id).lastOpenedDocumentID
            selectedDocument = documents.first { $0.id.rawValue == savedDocumentID }
                ?? documents.max(by: { $0.updatedAt < $1.updatedAt })
            if let selectedDocument {
                treeStateStore.recordOpenedDocument(
                    selectedDocument.id.rawValue,
                    in: activeLibrary.id
                )
            }
            state = .ready
        } catch {
            snapshot = nil
            state = .failed(error.localizedDescription)
        }
    }
}

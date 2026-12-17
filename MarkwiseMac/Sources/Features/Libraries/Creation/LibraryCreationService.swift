import Foundation
import SwiftData
import MarkwiseCore

/// Coordinates platform authorization with the platform-neutral library creation use case.
/// UI presentation and SwiftData implementation remain outside this type.
@MainActor
final class LibraryCreationService {
    private let repository: SwiftDataLibraryRepository

    init(container: ModelContainer) {
        repository = SwiftDataLibraryRepository(container: container)
    }

    func createDatabaseLibrary(name: String) async throws -> Library {
        try await CreateLibrary(repository: repository).execute(
            LibraryCreationRequest(name: name, storageKind: .database)
        )
    }

    func createLocalFolderLibrary(
        name: String,
        directoryURL: URL
    ) async throws -> Library {
        let existingLibraries = try await repository.fetchLibraries()
        let authorization = try LocalFolderAuthorization.authorize(
            directoryURL: directoryURL,
            existingLibraries: existingLibraries
        )
        return try await CreateLibrary(repository: repository).execute(
            LibraryCreationRequest(
                name: name,
                storageKind: .localFolder,
                rootBookmark: authorization.bookmark,
                displayPath: authorization.displayPath
            )
        )
    }
}

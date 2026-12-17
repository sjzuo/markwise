import Foundation

public protocol LibraryRepository: Sendable {
    func fetchLibraries() async throws -> [Library]
    /// Implementations must recheck duplicate names atomically with insertion.
    func insert(_ library: Library) async throws
}

public struct CreateLibrary: Sendable {
    private let repository: any LibraryRepository

    public init(repository: any LibraryRepository) {
        self.repository = repository
    }

    @discardableResult
    public func execute(_ request: LibraryCreationRequest) async throws -> Library {
        let name = try LibraryNameValidator.normalized(request.name)
        let existing = try await repository.fetchLibraries()
        guard !existing.contains(where: {
            $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
        }) else {
            throw LibraryCreationError.duplicateName
        }

        switch request.storageKind {
        case .localFolder:
            guard let bookmark = request.rootBookmark, !bookmark.isEmpty else {
                throw LibraryCreationError.missingFolderAuthorization
            }
        case .database:
            guard request.rootBookmark == nil, request.displayPath == nil else {
                throw LibraryCreationError.unexpectedFolderAuthorization
            }
        }

        let library = Library(
            name: name,
            storageKind: request.storageKind,
            rootBookmark: request.rootBookmark,
            displayPath: request.storageKind == .localFolder ? request.displayPath : nil
        )
        try await repository.insert(library)
        return library
    }
}

import Foundation

public enum LibraryManagementError: Error, Equatable, Sendable {
    case notFound
}

public struct RenameLibrary: Sendable {
    private let repository: any LibraryRepository
    private let now: @Sendable () -> Date

    public init(
        repository: any LibraryRepository,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.repository = repository
        self.now = now
    }

    @discardableResult
    public func execute(id: LibraryID, name: String) async throws -> Library {
        let normalizedName = try LibraryNameValidator.normalized(name)
        let libraries = try await repository.fetchLibraries()
        guard var library = libraries.first(where: { $0.id == id }) else {
            throw LibraryManagementError.notFound
        }
        guard !libraries.contains(where: {
            $0.id != id
                && $0.name.localizedCaseInsensitiveCompare(normalizedName) == .orderedSame
        }) else {
            throw LibraryCreationError.duplicateName
        }

        library.name = normalizedName
        library.updatedAt = now()
        try await repository.update(library)
        return library
    }
}

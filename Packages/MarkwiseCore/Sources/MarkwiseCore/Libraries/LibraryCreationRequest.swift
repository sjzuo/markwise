import Foundation

public struct LibraryCreationRequest: Sendable {
    public var name: String
    public var storageKind: LibraryStorageKind
    public var rootBookmark: Data?
    public var displayPath: String?

    public init(
        name: String,
        storageKind: LibraryStorageKind,
        rootBookmark: Data? = nil,
        displayPath: String? = nil
    ) {
        self.name = name
        self.storageKind = storageKind
        self.rootBookmark = rootBookmark
        self.displayPath = displayPath
    }
}

public enum LibraryCreationError: Error, Equatable, Sendable {
    case emptyName
    case invalidName
    case duplicateName
    case missingFolderAuthorization
    case missingFolderPath
    case unexpectedFolderAuthorization
}

public enum LibraryNameValidator {
    public static func normalized(_ name: String) throws -> String {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw LibraryCreationError.emptyName }
        guard !value.contains("/"), !value.contains("\\"),
              !value.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else {
            throw LibraryCreationError.invalidName
        }
        return value
    }
}

#if os(macOS)
import Foundation
import MarkwiseCore

enum LocalFolderAuthorizationError: Error {
    case accessDenied
    case notDirectory
    case notWritable
    case overlapsExistingLibrary
    case bookmarkCreationFailed
}

struct LocalFolderAuthorization {
    let bookmark: Data
    let displayPath: String

    static func authorize(
        directoryURL: URL,
        existingLibraries: [Library]
    ) throws -> LocalFolderAuthorization {
        let selectedURL = directoryURL.standardizedFileURL
        guard selectedURL.isFileURL else {
            throw LocalFolderAuthorizationError.accessDenied
        }
        let didStartAccess = selectedURL.startAccessingSecurityScopedResource()
        defer {
            if didStartAccess {
                selectedURL.stopAccessingSecurityScopedResource()
            }
        }

        let standardizedURL = selectedURL.resolvingSymlinksInPath()
        let values = try standardizedURL.resourceValues(forKeys: [.isDirectoryKey])
        guard values.isDirectory == true else {
            throw LocalFolderAuthorizationError.notDirectory
        }
        guard FileManager.default.isWritableFile(atPath: standardizedURL.path) else {
            throw LocalFolderAuthorizationError.notWritable
        }

        let candidateComponents = standardizedURL.pathComponents
        for library in existingLibraries where library.storageKind == .localFolder {
            guard let existingPath = library.displayPath else { continue }
            let existingURL = URL(fileURLWithPath: existingPath)
                .standardizedFileURL
                .resolvingSymlinksInPath()
            let existingComponents = existingURL.pathComponents
            if candidateComponents.starts(with: existingComponents)
                || existingComponents.starts(with: candidateComponents) {
                throw LocalFolderAuthorizationError.overlapsExistingLibrary
            }
        }

        do {
            let bookmark = try selectedURL.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            return LocalFolderAuthorization(
                bookmark: bookmark,
                displayPath: standardizedURL.path
            )
        } catch {
            throw LocalFolderAuthorizationError.bookmarkCreationFailed
        }
    }
}

#endif

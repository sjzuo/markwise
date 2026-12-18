import Foundation
import XCTest
@testable import MarkwiseCore

private actor InMemoryLibraryRepository: LibraryRepository {
    private var libraries: [Library] = []

    func fetchLibraries() async throws -> [Library] {
        libraries
    }

    func insert(_ library: Library) async throws {
        libraries.append(library)
    }

    func update(_ library: Library) async throws {
        guard let index = libraries.firstIndex(where: { $0.id == library.id }) else {
            throw LibraryManagementError.notFound
        }
        guard !libraries.contains(where: {
            $0.id != library.id
                && $0.name.localizedCaseInsensitiveCompare(library.name) == .orderedSame
        }) else {
            throw LibraryCreationError.duplicateName
        }
        libraries[index] = library
    }
}

final class LibraryCreationTests: XCTestCase {
    func testCreatesDatabaseLibraryWithoutPerLibrarySyncSetting() async throws {
        let repository = InMemoryLibraryRepository()
        let create = CreateLibrary(repository: repository)

        let library = try await create.execute(
            LibraryCreationRequest(name: "  Research  ", storageKind: .database)
        )

        XCTAssertEqual(library.name, "Research")
        XCTAssertEqual(library.storageKind, .database)
        XCTAssertNil(library.rootBookmark)
        XCTAssertNil(library.displayPath)
        XCTAssertFalse(CloudSyncSettings().isEnabled)
    }

    func testCreatesLocalFolderLibraryWithBookmarkAndDisplayPath() async throws {
        let repository = InMemoryLibraryRepository()
        let create = CreateLibrary(repository: repository)

        let library = try await create.execute(
            LibraryCreationRequest(
                name: "Archive",
                storageKind: .localFolder,
                rootBookmark: Data([1, 2, 3]),
                displayPath: "/Users/example/Archive"
            )
        )

        XCTAssertEqual(library.storageKind, .localFolder)
        XCTAssertEqual(library.rootBookmark, Data([1, 2, 3]))
        XCTAssertEqual(library.displayPath, "/Users/example/Archive")
    }

    func testRejectsEmptyName() async {
        let create = CreateLibrary(repository: InMemoryLibraryRepository())
        do {
            _ = try await create.execute(
                LibraryCreationRequest(name: "  ", storageKind: .database)
            )
            XCTFail("Expected emptyName")
        } catch let error as LibraryCreationError {
            XCTAssertEqual(error, .emptyName)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRejectsDuplicateNamesCaseInsensitively() async throws {
        let repository = InMemoryLibraryRepository()
        let create = CreateLibrary(repository: repository)
        _ = try await create.execute(
            LibraryCreationRequest(name: "Notes", storageKind: .database)
        )

        do {
            _ = try await create.execute(
                LibraryCreationRequest(name: "notes", storageKind: .database)
            )
            XCTFail("Expected duplicateName")
        } catch let error as LibraryCreationError {
            XCTAssertEqual(error, .duplicateName)
        }
    }

    func testLocalFolderRequiresBookmark() async {
        let create = CreateLibrary(repository: InMemoryLibraryRepository())
        do {
            _ = try await create.execute(
                LibraryCreationRequest(name: "Files", storageKind: .localFolder)
            )
            XCTFail("Expected missingFolderAuthorization")
        } catch let error as LibraryCreationError {
            XCTAssertEqual(error, .missingFolderAuthorization)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testLocalFolderRequiresDisplayPath() async {
        let create = CreateLibrary(repository: InMemoryLibraryRepository())
        do {
            _ = try await create.execute(
                LibraryCreationRequest(
                    name: "Files",
                    storageKind: .localFolder,
                    rootBookmark: Data([1])
                )
            )
            XCTFail("Expected missingFolderPath")
        } catch let error as LibraryCreationError {
            XCTAssertEqual(error, .missingFolderPath)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testDatabaseRejectsFolderAuthorization() async {
        let create = CreateLibrary(repository: InMemoryLibraryRepository())
        do {
            _ = try await create.execute(
                LibraryCreationRequest(
                    name: "Database",
                    storageKind: .database,
                    rootBookmark: Data([1]),
                    displayPath: "/tmp/Database"
                )
            )
            XCTFail("Expected unexpectedFolderAuthorization")
        } catch let error as LibraryCreationError {
            XCTAssertEqual(error, .unexpectedFolderAuthorization)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRejectsPathSeparatorsInLibraryName() async {
        let create = CreateLibrary(repository: InMemoryLibraryRepository())
        do {
            _ = try await create.execute(
                LibraryCreationRequest(name: "../Archive", storageKind: .database)
            )
            XCTFail("Expected invalidName")
        } catch let error as LibraryCreationError {
            XCTAssertEqual(error, .invalidName)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}

import Foundation
import XCTest
@testable import MarkwiseCore

private actor InMemoryManagedLibraryRepository: LibraryRepository {
    private var libraries: [Library]

    init(libraries: [Library] = []) {
        self.libraries = libraries
    }

    func fetchLibraries() async throws -> [Library] {
        libraries
    }

    func insert(_ library: Library) async throws {
        guard !libraries.contains(where: {
            $0.name.localizedCaseInsensitiveCompare(library.name) == .orderedSame
        }) else {
            throw LibraryCreationError.duplicateName
        }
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

final class LibraryManagementTests: XCTestCase {
    func testRenameTrimsNameAndPreservesLibraryIdentityAndStorage() async throws {
        let original = Library(
            name: "Original",
            storageKind: .localFolder,
            createdAt: Date(timeIntervalSince1970: 100),
            rootBookmark: Data([1, 2]),
            displayPath: "/tmp/Original"
        )
        let repository = InMemoryManagedLibraryRepository(libraries: [original])
        let expectedDate = Date(timeIntervalSince1970: 200)
        let rename = RenameLibrary(repository: repository, now: { expectedDate })

        let renamed = try await rename.execute(id: original.id, name: "  Research  ")

        XCTAssertEqual(renamed.id, original.id)
        XCTAssertEqual(renamed.name, "Research")
        XCTAssertEqual(renamed.storageKind, .localFolder)
        XCTAssertEqual(renamed.createdAt, original.createdAt)
        XCTAssertEqual(renamed.updatedAt, expectedDate)
        XCTAssertEqual(renamed.rootBookmark, original.rootBookmark)
        XCTAssertEqual(renamed.displayPath, original.displayPath)
    }

    func testRenameRejectsCaseInsensitiveDuplicateName() async throws {
        let first = Library(name: "Notes", storageKind: .database)
        let second = Library(name: "Research", storageKind: .database)
        let repository = InMemoryManagedLibraryRepository(libraries: [first, second])
        let rename = RenameLibrary(repository: repository)

        do {
            _ = try await rename.execute(id: second.id, name: " notes ")
            XCTFail("Expected duplicateName")
        } catch let error as LibraryCreationError {
            XCTAssertEqual(error, .duplicateName)
        }
    }

    func testRenameRejectsUnknownLibrary() async {
        let repository = InMemoryManagedLibraryRepository()
        let rename = RenameLibrary(repository: repository)

        do {
            _ = try await rename.execute(
                id: LibraryID(),
                name: "Research"
            )
            XCTFail("Expected notFound")
        } catch let error as LibraryManagementError {
            XCTAssertEqual(error, .notFound)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRenameRejectsInvalidName() async {
        let library = Library(name: "Original", storageKind: .database)
        let repository = InMemoryManagedLibraryRepository(libraries: [library])
        let rename = RenameLibrary(repository: repository)

        do {
            _ = try await rename.execute(id: library.id, name: "../Research")
            XCTFail("Expected invalidName")
        } catch let error as LibraryCreationError {
            XCTAssertEqual(error, .invalidName)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}

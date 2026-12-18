import Foundation
import XCTest
@testable import MarkwiseCore

final class LibraryLaunchResolverTests: XCTestCase {
    func testRestoresLastUsedLibraryInsteadOfFirstLibrary() {
        let first = makeLibrary(name: "First", id: uuid(1), createdAt: date(1))
        let lastUsed = makeLibrary(name: "Last", id: uuid(2), createdAt: date(2))

        let result = LibraryLaunchResolver.resolve(
            libraries: [first, lastUsed],
            lastUsedLibraryID: lastUsed.id
        )

        XCTAssertEqual(result, .restored(lastUsed))
    }

    func testFirstLaunchFallsBackToOldestLibrary() {
        let newer = makeLibrary(name: "Newer", id: uuid(2), createdAt: date(2))
        let older = makeLibrary(name: "Older", id: uuid(1), createdAt: date(1))

        let result = LibraryLaunchResolver.resolve(
            libraries: [newer, older],
            lastUsedLibraryID: nil
        )

        XCTAssertEqual(result, .fallback(older))
    }

    func testRemovedLastUsedLibraryFallsBackToFirstAvailableLibrary() {
        let available = makeLibrary(name: "Available", id: uuid(1), createdAt: date(1))

        let result = LibraryLaunchResolver.resolve(
            libraries: [available],
            lastUsedLibraryID: LibraryID(rawValue: uuid(9))
        )

        XCTAssertEqual(result, .fallback(available))
    }

    func testInaccessibleLastUsedFolderRequiresAccessInsteadOfSwitching() {
        let lastUsed = makeLibrary(
            name: "Folder",
            id: uuid(1),
            storageKind: .localFolder,
            createdAt: date(1)
        )
        let other = makeLibrary(name: "Other", id: uuid(2), createdAt: date(2))

        let result = LibraryLaunchResolver.resolve(
            libraries: [lastUsed, other],
            lastUsedLibraryID: lastUsed.id,
            inaccessibleLocalFolderIDs: [lastUsed.id]
        )

        XCTAssertEqual(result, .requiresFolderAccess(lastUsed))
    }

    func testFirstLaunchSkipsInaccessibleFolderWhenAnotherLibraryIsAvailable() {
        let inaccessible = makeLibrary(
            name: "Folder",
            id: uuid(1),
            storageKind: .localFolder,
            createdAt: date(1)
        )
        let database = makeLibrary(name: "Database", id: uuid(2), createdAt: date(2))

        let result = LibraryLaunchResolver.resolve(
            libraries: [inaccessible, database],
            lastUsedLibraryID: nil,
            inaccessibleLocalFolderIDs: [inaccessible.id]
        )

        XCTAssertEqual(result, .fallback(database))
    }

    func testAllLibrariesInaccessibleRequiresAccessToFirstRegisteredLibrary() {
        let first = makeLibrary(
            name: "First",
            id: uuid(1),
            storageKind: .localFolder,
            createdAt: date(1)
        )
        let second = makeLibrary(
            name: "Second",
            id: uuid(2),
            storageKind: .localFolder,
            createdAt: date(2)
        )

        let result = LibraryLaunchResolver.resolve(
            libraries: [second, first],
            lastUsedLibraryID: nil,
            inaccessibleLocalFolderIDs: [first.id, second.id]
        )

        XCTAssertEqual(result, .requiresFolderAccess(first))
    }

    func testEmptyLibraryCollectionReturnsEmptyResolution() {
        let result = LibraryLaunchResolver.resolve(
            libraries: [],
            lastUsedLibraryID: nil
        )

        XCTAssertEqual(result, .empty)
    }

    private func makeLibrary(
        name: String,
        id: UUID,
        storageKind: LibraryStorageKind = .database,
        createdAt: Date
    ) -> Library {
        Library(
            id: LibraryID(rawValue: id),
            name: name,
            storageKind: storageKind,
            createdAt: createdAt,
            updatedAt: createdAt
        )
    }

    private func uuid(_ value: UInt8) -> UUID {
        UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, value))
    }

    private func date(_ day: Int) -> Date {
        Date(timeIntervalSince1970: TimeInterval(day * 86_400))
    }
}

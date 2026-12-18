import XCTest
@testable import MarkwiseCore

final class DocumentCreationTests: XCTestCase {
    func testFirstDocumentUsesDefaultTitle() {
        XCTAssertEqual(
            CreateDocument.uniqueTitle(baseTitle: "无标题文稿", existingTitles: []),
            "无标题文稿"
        )
    }

    func testDuplicateSiblingTitleIncrementsFromTwo() {
        XCTAssertEqual(
            CreateDocument.uniqueTitle(
                baseTitle: "无标题文稿",
                existingTitles: ["无标题文稿"]
            ),
            "无标题文稿 2"
        )
    }

    func testDuplicateTitleSkipsExistingSuffixes() {
        XCTAssertEqual(
            CreateDocument.uniqueTitle(
                baseTitle: "无标题文稿",
                existingTitles: ["无标题文稿", "无标题文稿 2", "无标题文稿 3"]
            ),
            "无标题文稿 4"
        )
    }

    func testTitleComparisonIsCaseInsensitive() {
        XCTAssertEqual(
            CreateDocument.uniqueTitle(
                baseTitle: "Meeting Notes",
                existingTitles: ["meeting notes"]
            ),
            "Meeting Notes 2"
        )
    }

    func testBlankBaseTitleFallsBackToDefault() {
        XCTAssertEqual(
            CreateDocument.uniqueTitle(baseTitle: "  \n", existingTitles: []),
            "无标题文稿"
        )
    }

    func testDifferentFoldersCanReuseTheSameBaseTitleByScopeContract() {
        // The use case filters fetched documents by folderID before title allocation.
        let firstFolder = FolderID()
        let secondFolder = FolderID()
        let first = MarkwiseDocument(libraryID: UUID(), folderID: firstFolder, title: "无标题文稿")
        let second = MarkwiseDocument(libraryID: first.libraryID, folderID: secondFolder, title: "无标题文稿")

        XCTAssertNotEqual(first.folderID, second.folderID)
        XCTAssertEqual(
            CreateDocument.uniqueTitle(baseTitle: "无标题文稿", existingTitles: [first.title]),
            "无标题文稿 2"
        )
        XCTAssertEqual(
            CreateDocument.uniqueTitle(baseTitle: "无标题文稿", existingTitles: []),
            second.title
        )
    }
}

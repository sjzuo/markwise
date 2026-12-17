import XCTest
@testable import MarkwiseCore

final class DocumentDomainTests: XCTestCase {
    func testDocumentDefaultsAndRevisionState() {
        let libraryID = UUID()
        var document = MarkwiseDocument(libraryID: libraryID)

        XCTAssertEqual(document.title, "无标题文稿")
        XCTAssertEqual(document.contentRevision, 0)
        XCTAssertEqual(document.lastSyncedRevision, 0)
        XCTAssertFalse(document.hasUnsyncedChanges)

        document.contentRevision = 1
        XCTAssertTrue(document.hasUnsyncedChanges)
    }

    func testDocumentCodableRoundTripPreservesIdentityAndMetadata() throws {
        let document = MarkwiseDocument(
            libraryID: UUID(),
            folderID: FolderID(),
            title: "设计记录",
            body: "# 标题\n正文",
            contentRevision: 8,
            lastSyncedRevision: 6,
            folds: [DocumentFoldState(stableID: "heading-hash", headingLevel: 1, isFolded: true)],
            relativePath: "notes/design.md",
            fileContentHash: "abc123"
        )

        let decoded = try JSONDecoder().decode(
            MarkwiseDocument.self,
            from: JSONEncoder().encode(document)
        )

        XCTAssertEqual(decoded, document)
        XCTAssertTrue(decoded.hasUnsyncedChanges)
    }

    func testFolderCodableRoundTripPreservesHierarchy() throws {
        let libraryID = UUID()
        let parent = FolderID()
        let folder = DocumentFolder(
            libraryID: libraryID,
            parentID: parent,
            name: "项目资料",
            sortIndex: 3
        )

        let decoded = try JSONDecoder().decode(
            DocumentFolder.self,
            from: JSONEncoder().encode(folder)
        )

        XCTAssertEqual(decoded, folder)
        XCTAssertEqual(decoded.parentID, parent)
        XCTAssertEqual(decoded.libraryID, libraryID)
    }

    func testDocumentIDsAreStableValueTypes() {
        let rawID = UUID()
        let first = DocumentID(rawValue: rawID)
        let second = DocumentID(rawValue: rawID)

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.rawValue, rawID)
    }
}

import XCTest
@testable import MarkwiseCore

final class EditorDocumentSnapshotTests: XCTestCase {
    func testSnapshotCodableRoundTripPreservesEditorState() throws {
        let documentID = EditorDocumentID()
        let snapshot = EditorDocumentSnapshot(
            id: documentID,
            title: "设计笔记",
            text: "# 标题\n正文",
            contentRevision: 12,
            lastSyncedRevision: 10,
            folds: [
                EditorFoldRange(stableID: "heading-hash", headingLevel: 1, isFolded: true)
            ],
            readOnly: true,
            restoreCursor: EditorCursorPosition(line: 2, ch: 3)
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(EditorDocumentSnapshot.self, from: data)

        XCTAssertEqual(decoded, snapshot)
    }

    func testSnapshotDefaultsRepresentNewEditableDocument() {
        let snapshot = EditorDocumentSnapshot(
            id: EditorDocumentID(),
            title: "无标题文稿",
            text: ""
        )

        XCTAssertEqual(snapshot.contentRevision, 0)
        XCTAssertEqual(snapshot.lastSyncedRevision, 0)
        XCTAssertTrue(snapshot.folds.isEmpty)
        XCTAssertFalse(snapshot.readOnly)
        XCTAssertNil(snapshot.restoreCursor)
    }
}

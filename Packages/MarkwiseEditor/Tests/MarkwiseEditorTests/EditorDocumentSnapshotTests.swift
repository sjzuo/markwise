import XCTest
@testable import MarkwiseEditor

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
                EditorFoldRange(stableID: "heading-hash", level: 1, folded: true)
            ],
            readOnly: true,
            restoreCursor: EditorCursorPosition(line: 2, ch: 3)
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(EditorDocumentSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)
    }

    func testDocLoadPayloadUsesProtocolFieldNames() throws {
        let snapshot = EditorDocumentSnapshot(
            id: EditorDocumentID(),
            title: "无标题文稿",
            text: "正文",
            contentRevision: 7,
            folds: [EditorFoldRange(stableID: "h1", level: 1, folded: true)]
        )

        let payload = EditorDocumentLoadPayload(snapshot: snapshot, encoding: "utf-8")
        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(payload)) as? [String: Any]
        )

        XCTAssertEqual(object["documentId"] as? String, snapshot.id.rawValue.uuidString.lowercased())
        XCTAssertEqual(object["text"] as? String, "正文")
        XCTAssertEqual(object["encoding"] as? String, "utf-8")
        XCTAssertEqual(object["version"] as? Int, 7)
        XCTAssertNotNil(object["folds"])
        XCTAssertEqual(object["readOnly"] as? Bool, false)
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

    func testSessionAppliesUTF16PatchesInDescendingOrder() {
        let id = EditorDocumentID()
        var session = EditorSession(snapshot: EditorDocumentSnapshot(
            id: id, title: "测试", text: "A😀C", contentRevision: 4
        ))
        let result = session.apply(EditorContentChange(
            docId: id.rawValue.uuidString,
            baseVersion: 4,
            patches: [
                EditorTextPatch(from: 0, to: 1, insert: "B"),
                EditorTextPatch(from: 3, to: 4, insert: "D")
            ],
            fullTextLength: 4,
            crc32: EditorContentIntegrity.crc32Hex("B😀D")
        ))

        XCTAssertEqual(result, .applied(contentRevision: 5))
        XCTAssertEqual(session.snapshot.text, "B😀D")
    }

    func testSessionRejectsStaleChangeWithoutMutatingSnapshot() {
        let id = EditorDocumentID()
        let original = EditorDocumentSnapshot(
            id: id, title: "测试", text: "原文", contentRevision: 8
        )
        var session = EditorSession(snapshot: original)

        let result = session.apply(EditorContentChange(
            docId: id.rawValue.uuidString,
            baseVersion: 7,
            patches: [EditorTextPatch(from: 0, to: 2, insert: "新文")],
            fullTextLength: 2,
            crc32: EditorContentIntegrity.crc32Hex("新文")
        ))

        XCTAssertEqual(result, .versionConflict(expected: 8, received: 7))
        XCTAssertEqual(session.snapshot, original)
    }

    func testSessionRejectsOverlappingOrOutOfBoundsPatches() {
        let id = EditorDocumentID()
        let original = EditorDocumentSnapshot(id: id, title: "测试", text: "abcd")
        var session = EditorSession(snapshot: original)

        let result = session.apply(EditorContentChange(
            docId: id.rawValue.uuidString,
            baseVersion: 0,
            patches: [
                EditorTextPatch(from: 0, to: 3, insert: "x"),
                EditorTextPatch(from: 2, to: 4, insert: "y")
            ],
            fullTextLength: 1,
            crc32: EditorContentIntegrity.crc32Hex("xy")
        ))

        XCTAssertEqual(result, .invalidPatch)
        XCTAssertEqual(session.snapshot, original)
    }


    func testContentIntegrityMatchesStandardCRC32Vector() {
        XCTAssertEqual(EditorContentIntegrity.crc32Hex("123456789"), "cbf43926")
        XCTAssertEqual(EditorContentIntegrity.crc32Hex(""), "00000000")
        XCTAssertEqual(EditorContentIntegrity.crc32Hex("A😀中"), "2ee4da26")
        XCTAssertTrue(EditorContentIntegrity.isValidCRC32("cbf43926"))
        XCTAssertFalse(EditorContentIntegrity.isValidCRC32("CBF43926"))
        XCTAssertFalse(EditorContentIntegrity.isValidCRC32("123"))
    }

    func testContentLengthUsesUTF16CodeUnits() {
        XCTAssertEqual(EditorContentIntegrity.fullTextLength("A😀中"), 4)
    }

    func testSessionRejectsContentIntegrityMismatchWithoutMutation() {
        let id = EditorDocumentID()
        let original = EditorDocumentSnapshot(
            id: id, title: "完整性", text: "旧文", contentRevision: 3
        )
        var session = EditorSession(snapshot: original)

        let result = session.apply(EditorContentChange(
            docId: id.rawValue.uuidString,
            baseVersion: 3,
            patches: [EditorTextPatch(from: 0, to: 2, insert: "新文")],
            fullTextLength: 2,
            crc32: "00000000"
        ))

        XCTAssertEqual(result, .integrityMismatch)
        XCTAssertEqual(session.snapshot, original)
    }

    func testSessionRejectsOtherDocumentAndAcceptsCurrentCommit() {
        let id = EditorDocumentID()
        var session = EditorSession(snapshot: EditorDocumentSnapshot(
            id: id, title: "测试", text: "旧文", contentRevision: 2
        ))

        XCTAssertEqual(
            session.apply(EditorContentCommit(
                docId: UUID().uuidString,
                baseVersion: 2,
                text: "错误文稿"
            )),
            .documentMismatch
        )
        XCTAssertEqual(
            session.apply(EditorContentCommit(
                docId: id.rawValue.uuidString,
                baseVersion: 2,
                text: "完整正文"
            )),
            .applied(contentRevision: 3)
        )
        XCTAssertEqual(session.snapshot.text, "完整正文")
    }
}

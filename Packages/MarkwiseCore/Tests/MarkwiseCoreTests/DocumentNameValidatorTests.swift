import XCTest
@testable import MarkwiseCore

final class DocumentNameValidatorTests: XCTestCase {
    func testTrimsWhitespaceAroundName() throws {
        XCTAssertEqual(try DocumentNameValidator.normalized("  Meeting Notes  "), "Meeting Notes")
    }

    func testRejectsEmptyName() {
        XCTAssertThrowsError(try DocumentNameValidator.normalized("  \n")) { error in
            XCTAssertEqual(error as? DocumentNameValidationError, .emptyName)
        }
    }

    func testRejectsPathSeparatorsAndControlCharacters() {
        for name in ["a/b", "a\\\\b", "a:b", "line\nbreak"] {
            XCTAssertThrowsError(try DocumentNameValidator.normalized(name), name)
        }
    }

    func testSiblingConflictCheckIsCaseInsensitive() {
        XCTAssertTrue(DocumentNameValidator.conflicts("Meeting Notes", with: ["meeting notes"]))
        XCTAssertFalse(DocumentNameValidator.conflicts("Meeting Notes", with: ["Other"]))
    }
}

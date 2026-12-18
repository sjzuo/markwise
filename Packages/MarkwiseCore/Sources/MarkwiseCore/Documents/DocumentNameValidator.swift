import Foundation

public enum DocumentNameValidationError: Error, Equatable, Sendable {
    case emptyName
    case invalidName
}

public enum DocumentNameValidator {
    public static func normalized(_ name: String) throws -> String {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw DocumentNameValidationError.emptyName }
        guard !value.contains("/"), !value.contains("\\"), !value.contains(":"),
              !value.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else {
            throw DocumentNameValidationError.invalidName
        }
        return value
    }

    public static func conflicts(_ name: String, with siblings: [String]) -> Bool {
        siblings.contains { $0.localizedCaseInsensitiveCompare(name) == .orderedSame }
    }
}

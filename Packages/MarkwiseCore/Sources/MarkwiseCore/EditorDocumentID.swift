import Foundation

/// Shared, platform-neutral editor document identity.
public struct EditorDocumentID: Hashable, Codable, Sendable {
    public let rawValue: UUID

    public init(rawValue: UUID = UUID()) {
        self.rawValue = rawValue
    }
}

/// Application-wide CloudKit sync preference. Never persisted on an individual Library.
public struct CloudSyncSettings: Codable, Hashable, Sendable {
    public var isEnabled: Bool

    public init(isEnabled: Bool = false) {
        self.isEnabled = isEnabled
    }
}

import Foundation
import SwiftData
import MarkwiseCore

@Model
final class CloudSyncSettingsRecord {
    /// Stable singleton key. This setting is app-wide, never per Library.
    var key: String
    var isEnabled: Bool
    var updatedAt: Date

    init(settings: CloudSyncSettings, updatedAt: Date = .now) {
        key = "global"
        isEnabled = settings.isEnabled
        self.updatedAt = updatedAt
    }

    func value() -> CloudSyncSettings {
        CloudSyncSettings(isEnabled: isEnabled)
    }
}

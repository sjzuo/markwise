import Foundation
import MarkwiseCore

/// Stores the app-wide sync preference locally, outside the CloudKit-backed data store.
/// This avoids a circular dependency where the setting controls the container that would sync it.
@MainActor
final class LocalCloudSyncSettingsStore {
    private let defaults: UserDefaults
    private let key = "markwise.cloudSync.enabled"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> CloudSyncSettings {
        CloudSyncSettings(isEnabled: defaults.object(forKey: key) as? Bool ?? false)
    }

    func save(_ settings: CloudSyncSettings) {
        defaults.set(settings.isEnabled, forKey: key)
    }
}

import Foundation
import SwiftData
import MarkwiseCore

@MainActor
final class SwiftDataCloudSyncSettingsStore {
    private let context: ModelContext

    init(container: ModelContainer) {
        context = ModelContext(container)
    }

    func load() throws -> CloudSyncSettings {
        let records = try context.fetch(FetchDescriptor<CloudSyncSettingsRecord>())
        if let record = records.first(where: { $0.key == "global" }) {
            return record.value()
        }

        let defaults = CloudSyncSettings()
        context.insert(CloudSyncSettingsRecord(settings: defaults))
        try context.save()
        return defaults
    }

    func save(_ settings: CloudSyncSettings) throws {
        let records = try context.fetch(FetchDescriptor<CloudSyncSettingsRecord>())
        if let record = records.first(where: { $0.key == "global" }) {
            record.isEnabled = settings.isEnabled
            record.updatedAt = .now
        } else {
            context.insert(CloudSyncSettingsRecord(settings: settings))
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}

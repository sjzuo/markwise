import Foundation
import SwiftData

@MainActor
enum LibraryPersistenceController {
    static func makeContainer() throws -> ModelContainer {
        let schema = Schema([
            LibraryRecord.self,
            CloudSyncSettingsRecord.self
        ])
        let configuration = ModelConfiguration(
            "MarkwiseLocal",
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}

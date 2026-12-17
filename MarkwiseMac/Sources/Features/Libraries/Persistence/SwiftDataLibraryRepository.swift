import Foundation
import SwiftData
import MarkwiseCore

@MainActor
final class SwiftDataLibraryRepository: LibraryRepository {
    private let context: ModelContext

    init(container: ModelContainer) {
        context = ModelContext(container)
    }

    func fetchLibraries() async throws -> [Library] {
        let records = try context.fetch(FetchDescriptor<LibraryRecord>(
            sortBy: [SortDescriptor(\\.createdAt)]
        ))
        return records.compactMap { $0.value() }
    }

    func insert(_ library: Library) async throws {
        let records = try context.fetch(FetchDescriptor<LibraryRecord>())
        guard !records.contains(where: {
            $0.name.localizedCaseInsensitiveCompare(library.name) == .orderedSame
        }) else {
            throw LibraryCreationError.duplicateName
        }

        context.insert(LibraryRecord(library: library))
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}

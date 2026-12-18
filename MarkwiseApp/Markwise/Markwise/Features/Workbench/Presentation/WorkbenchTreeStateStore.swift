#if os(macOS)
import Foundation
import MarkwiseCore

/// Device-local navigation state. It is intentionally excluded from SwiftData
/// records and CloudKit synchronization.
struct WorkbenchTreeState: Codable, Equatable {
    var scrollAnchorID: UUID?
    var expandedFolderIDs: Set<UUID>
    var lastOpenedDocumentID: UUID?

    static let empty = WorkbenchTreeState(
        scrollAnchorID: nil,
        expandedFolderIDs: [],
        lastOpenedDocumentID: nil
    )
}

final class WorkbenchTreeStateStore {
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func state(for libraryID: LibraryID) -> WorkbenchTreeState {
        guard
            let data = defaults.data(forKey: key(for: libraryID)),
            let state = try? decoder.decode(WorkbenchTreeState.self, from: data)
        else {
            return .empty
        }
        return state
    }

    func save(_ state: WorkbenchTreeState, for libraryID: LibraryID) {
        guard let data = try? encoder.encode(state) else { return }
        defaults.set(data, forKey: key(for: libraryID))
    }

    func recordOpenedDocument(_ documentID: UUID?, in libraryID: LibraryID) {
        var current = state(for: libraryID)
        current.lastOpenedDocumentID = documentID
        save(current, for: libraryID)
    }

    private func key(for libraryID: LibraryID) -> String {
        "com.markwise.workbench.tree-state.\(libraryID.rawValue.uuidString.lowercased())"
    }
}

#endif

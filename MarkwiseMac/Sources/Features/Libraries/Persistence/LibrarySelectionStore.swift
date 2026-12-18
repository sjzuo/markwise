import Foundation
import MarkwiseCore

/// Stores the last successfully opened library for this device only.
/// This preference must not be added to the CloudKit-backed LibraryRecord.
final class LibrarySelectionStore {
    private enum Keys {
        static let lastUsedLibraryID = "com.markwise.lastUsedLibraryID"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func lastUsedLibraryID() -> LibraryID? {
        guard
            let rawValue = defaults.string(forKey: Keys.lastUsedLibraryID),
            let uuid = UUID(uuidString: rawValue)
        else {
            return nil
        }
        return LibraryID(rawValue: uuid)
    }

    /// Call only after the library has been opened successfully.
    func recordSuccessfulOpen(of libraryID: LibraryID) {
        defaults.set(libraryID.rawValue.uuidString, forKey: Keys.lastUsedLibraryID)
    }

    func clear(ifMatching libraryID: LibraryID) {
        guard lastUsedLibraryID() == libraryID else { return }
        defaults.removeObject(forKey: Keys.lastUsedLibraryID)
    }
}

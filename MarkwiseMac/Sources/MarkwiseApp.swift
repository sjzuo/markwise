import SwiftUI
import SwiftData

@main
struct MarkwiseApp: App {
    private let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try LibraryPersistenceController.makeContainer()
        } catch {
            fatalError("Unable to initialize Markwise local storage: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup("Markwise") {
            WorkbenchView(container: modelContainer)
                .modelContainer(modelContainer)
                .frame(minWidth: 900, minHeight: 620)
        }
        .windowStyle(.titleBar)
    }
}

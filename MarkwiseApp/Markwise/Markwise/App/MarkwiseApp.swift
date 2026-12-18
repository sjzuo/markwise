import SwiftUI
import SwiftData
import MarkwiseCore

@main
struct MarkwiseApp: App {
    #if os(macOS)
    private let modelContainer: ModelContainer
    init() {
        do { modelContainer = try LibraryPersistenceController.makeContainer() }
        catch { fatalError("Unable to initialize Markwise local storage: \(error)") }
    }
    #endif
    var body: some Scene {
        WindowGroup("Markwise") {
            #if os(macOS)
            WorkbenchView(container: modelContainer).modelContainer(modelContainer).frame(minWidth: 900, minHeight: 620)
            #else
            ContentView()
            #endif
        }
        #if os(macOS)
        .windowStyle(.titleBar)
        #endif
    }
}
import SwiftUI
import MarkwiseCore

@main
struct MarkwiseApp: App {
    var body: some Scene {
        WindowGroup("Markwise") {
            EditorHostView()
                .frame(minWidth: 900, minHeight: 620)
        }
        .windowStyle(.titleBar)
    }
}

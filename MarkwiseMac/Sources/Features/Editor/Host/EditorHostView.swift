import SwiftUI

struct EditorHostView: View {
    var body: some View {
        EditorWebView()
            .background(Color(nsColor: .windowBackgroundColor))
    }
}

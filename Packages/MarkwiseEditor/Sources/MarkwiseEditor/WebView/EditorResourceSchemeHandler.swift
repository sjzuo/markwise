import Foundation
import WebKit

/// Serves the packaged `editor-dist` bundle through a custom URL scheme.
///
/// `WKWebView.loadFileURL` gives the page a `file://` origin, and WebKit refuses
/// to load ES module scripts (`<script type="module">`) from such an origin,
/// leaving the canvas blank. Serving the same files from a registered scheme
/// keeps the page same-origin, so module scripts, relative assets and the
/// `WKScriptMessageHandler` bridge all behave as they do on the web.
@MainActor
final class EditorResourceSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "markwise-editor"
    static let host = "editor"
    static var entryURL: URL {
        // URL(string:) cannot fail for this constant string.
        URL(string: "\(scheme)://\(host)/index.html")!
    }

    private let rootDirectory: URL
    private let standardizedRoot: String

    init(rootDirectory: URL) {
        self.rootDirectory = rootDirectory
        self.standardizedRoot = rootDirectory.standardizedFileURL.path
        super.init()
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else {
            fail(urlSchemeTask, code: .badURL)
            return
        }

        let relativePath = url.path
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let requestedPath = relativePath.isEmpty ? "index.html" : relativePath
        let fileURL = rootDirectory
            .appendingPathComponent(requestedPath)
            .standardizedFileURL

        guard fileURL.path == standardizedRoot || fileURL.path.hasPrefix(standardizedRoot + "/") else {
            fail(urlSchemeTask, code: .noPermissionsToReadFile)
            return
        }

        guard let data = try? Data(contentsOf: fileURL) else {
            fail(urlSchemeTask, code: .fileDoesNotExist)
            return
        }

        let response = URLResponse(
            url: url,
            mimeType: Self.mimeType(for: fileURL.pathExtension),
            expectedContentLength: data.count,
            textEncodingName: Self.textEncoding(for: fileURL.pathExtension)
        )
        urlSchemeTask.didReceive(response)
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {
        // Loading finishes synchronously; nothing to cancel.
    }

    private func fail(_ task: any WKURLSchemeTask, code: URLError.Code) {
        task.didFailWithError(URLError(code))
    }

    private static func mimeType(for pathExtension: String) -> String {
        switch pathExtension.lowercased() {
        case "html", "htm": return "text/html"
        case "js", "mjs": return "text/javascript"
        case "css": return "text/css"
        case "json": return "application/json"
        case "svg": return "image/svg+xml"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "webp": return "image/webp"
        case "woff": return "font/woff"
        case "woff2": return "font/woff2"
        case "ttf": return "font/ttf"
        case "otf": return "font/otf"
        case "map": return "application/json"
        default: return "application/octet-stream"
        }
    }

    private static func textEncoding(for pathExtension: String) -> String? {
        switch pathExtension.lowercased() {
        case "html", "htm", "js", "mjs", "css", "json", "svg", "map":
            return "utf-8"
        default:
            return nil
        }
    }
}

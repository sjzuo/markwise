import AppKit
import WebKit
import Foundation

// Minimal WKWebView diagnostic harness.
// Usage: Diag --mode html|file|https|scheme-html|scheme-module|scheme-dist [--out /path/log]

final class DiagHandler: NSObject, WKURLSchemeHandler {
    let root: URL
    init(root: URL) { self.root = root }
    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url else { task.didFailWithError(URLError(.badURL)); return }
        let rel = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let name = rel.isEmpty ? "index.html" : rel
        let fileURL = root.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: fileURL) else {
            log("SCHEME 404 \(name)")
            task.didFailWithError(URLError(.fileDoesNotExist)); return
        }
        let mime: String
        switch fileURL.pathExtension.lowercased() {
        case "html": mime = "text/html"
        case "js": mime = "text/javascript"
        case "css": mime = "text/css"
        default: mime = "application/octet-stream"
        }
        log("SCHEME 200 \(name) \(data.count)B \(mime)")
        let resp = URLResponse(url: url, mimeType: mime, expectedContentLength: data.count, textEncodingName: "utf-8")
        task.didReceive(resp)
        task.didReceive(data)
        task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}

var logHandle: FileHandle?
func log(_ s: String) {
    let line = "[\(Date().timeIntervalSince1970)] \(s)\n"
    if let h = logHandle { h.write(line.data(using: .utf8)!) }
    FileHandle.standardOutput.write(line.data(using: .utf8)!)
}

final class Delegate: NSObject, WKNavigationDelegate {
    var finished = false
    var failed = false
    let mode: String
    init(mode: String) { self.mode = mode }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        log("NAV didStartProvisional")
    }
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        log("NAV didCommit")
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        log("NAV didFinish")
        finished = true
        webView.evaluateJavaScript("(function(){try{return 'JS_OK title=' + document.title + ' text=' + (document.body ? document.body.innerText.slice(0,60) : 'nobody')}catch(e){return 'JS_ERR '+e}})()") { result, err in
            log("JS eval result: \(String(describing: result)) error: \(String(describing: err))")
            // let any JS module settle
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                log("RESULT mode=\(self.mode) NAV_FINISHED")
                exit(0)
            }
        }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        log("NAV didFail: \(error)")
        failed = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { log("RESULT mode=\(self.mode) NAV_FAILED"); exit(4) }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        log("NAV didFailProvisional: \(error)")
        failed = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { log("RESULT mode=\(self.mode) PROVISIONAL_FAILED"); exit(5) }
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        log("WEBPROCESS TERMINATED (webContentProcessDidTerminate)")
        log("RESULT mode=\(mode) WEBCONTENT_CRASH")
        exit(3)
    }
}

let args = CommandLine.arguments
func value(_ flag: String) -> String? {
    guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
    return args[i + 1]
}
guard let mode = value("--mode") else {
    FileHandle.standardError.write("missing --mode\n".data(using: .utf8)!)
    exit(64)
}
if let out = value("--out") {
    FileManager.default.createFile(atPath: out, contents: nil)
    logHandle = FileHandle(forWritingAtPath: out)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let config = WKWebViewConfiguration()
var handlerRoot: URL?
var retainedHandler: DiagHandler?
var load: (WKWebView) -> Void

switch mode {
case "html":
    load = { wv in wv.loadHTMLString("<html><body><h1>diag-html</h1></body></html>", baseURL: nil) }
case "file":
    let res = Bundle.main.resourceURL!.appendingPathComponent("static")
    load = { wv in wv.loadFileURL(res.appendingPathComponent("index.html"), allowingReadAccessTo: res) }
case "https":
    load = { wv in wv.load(URLRequest(url: URL(string: "https://example.com")!)) }
case "scheme-html", "scheme-module", "scheme-dist":
    let rootPath: String
    let res = Bundle.main.resourceURL!
    if mode == "scheme-dist" {
        rootPath = res.appendingPathComponent("dist").path
    } else {
        rootPath = res.appendingPathComponent(mode).path
    }
    handlerRoot = URL(fileURLWithPath: rootPath)
    let h = DiagHandler(root: handlerRoot!)
    retainedHandler = h
    config.setURLSchemeHandler(h, forURLScheme: "diag-editor")
    load = { wv in wv.load(URLRequest(url: URL(string: "diag-editor://editor/index.html")!)) }
default:
    FileHandle.standardError.write("unknown mode\n".data(using: .utf8)!)
    exit(64)
}

let rect = NSRect(x: 0, y: 0, width: 900, height: 700)
let window = NSWindow(contentRect: rect, styleMask: [.titled], backing: .buffered, defer: false)
window.title = "Diag-\(mode)"
let webView = WKWebView(frame: rect, configuration: config)
let delegate = Delegate(mode: mode)
webView.navigationDelegate = delegate
window.contentView = webView
window.makeKeyAndOrderFront(nil)
log("START mode=\(mode) pid=\(ProcessInfo.processInfo.processIdentifier)")
load(webView)

// hard timeout
DispatchQueue.main.asyncAfter(deadline: .now() + 20) {
    log("RESULT mode=\(mode) TIMEOUT")
    exit(6)
}
app.run()

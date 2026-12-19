// Render probe: loads the built editor exactly the way the app does
// (`loadFileURL`, `file://`) inside a real WKWebView and checks that
// CodeMirror mounts, renders text and accepts input.
//
// Usage: swift Editor/tests/render-probe.swift <path-to-editor-dist/index.html>
// Requires macOS. Exits 0 on success, 1 on assertion failure.

import AppKit
import WebKit

guard CommandLine.arguments.count > 1 else {
    print("usage: swift render-probe.swift <editor-dist/index.html>")
    exit(2)
}
let indexURL = URL(fileURLWithPath: CommandLine.arguments[1])
guard FileManager.default.fileExists(atPath: indexURL.path) else {
    print("FAIL: missing \(indexURL.path); run npm run build first")
    exit(2)
}

final class Delegate: NSObject, WKNavigationDelegate {
    var finished = false
    var failure: String?
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { finished = true }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        failure = error.localizedDescription
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        failure = error.localizedDescription
    }
}

_ = NSApplication.shared
let configuration = WKWebViewConfiguration()
configuration.userContentController.addUserScript(WKUserScript(
    source: "window.__MARKWISE_BOOT__ = {docId: 'render-probe'};",
    injectionTime: .atDocumentStart,
    forMainFrameOnly: true
))
let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1200, height: 800), configuration: configuration)
let delegate = Delegate()
webView.navigationDelegate = delegate
webView.loadFileURL(indexURL, allowingReadAccessTo: indexURL.deletingLastPathComponent())

func pump(seconds: Double) {
    let end = Date().addingTimeInterval(seconds)
    while Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
}

func wait(until condition: @autoclosure () -> Bool, timeout: Double) -> Bool {
    var elapsed = 0.0
    while !condition() && elapsed < timeout {
        pump(seconds: 0.1)
        elapsed += 0.1
    }
    return condition()
}

guard wait(until: delegate.finished || delegate.failure != nil, timeout: 15) else {
    print("FAIL: navigation timed out")
    exit(1)
}
if let failure = delegate.failure {
    print("FAIL: navigation error \(failure)")
    exit(1)
}
pump(seconds: 1.5)

struct Snapshot: Decodable {
    let codeMirror: Bool
    let lineCount: Int
    let text: String
    let height: Int
}
struct TypingResult: Decodable {
    let focused: Bool
    let before: Int
    let after: Int
}

var snapshot: Snapshot?
var typing: TypingResult?
var jsError: String?

webView.evaluateJavaScript("""
(() => {
  const root = document.getElementById('editor-root');
  const cm = document.querySelector('.cm-content');
  return JSON.stringify({
    codeMirror: !!cm,
    lineCount: document.querySelectorAll('.cm-line').length,
    text: root ? (root.innerText || '').replace(/\\s+/g, ' ').slice(0, 60) : '',
    height: root ? Math.round(root.getBoundingClientRect().height) : 0
  });
})()
""") { value, error in
    if let error { jsError = error.localizedDescription; return }
    if let json = value as? String { snapshot = try? JSONDecoder().decode(Snapshot.self, from: Data(json.utf8)) }
}

guard wait(until: snapshot != nil || jsError != nil, timeout: 10) else {
    print("FAIL: probe script timed out")
    exit(1)
}
if let jsError {
    print("FAIL: probe script error \(jsError)")
    exit(1)
}
guard let snapshot else {
    print("FAIL: unreadable probe result")
    exit(1)
}

print("probe: codeMirror=\(snapshot.codeMirror) lines=\(snapshot.lineCount) height=\(snapshot.height) text=\(snapshot.text)")

webView.evaluateJavaScript("""
(() => {
  const cm = document.querySelector('.cm-content');
  if (!cm) return '{}';
  cm.focus();
  const before = cm.innerText.length;
  document.execCommand('insertText', false, '探测输入');
  return JSON.stringify({focused: document.activeElement === cm, before: before, after: cm.innerText.length});
})()
""") { value, error in
    if let error { jsError = error.localizedDescription; return }
    if let json = value as? String { typing = try? JSONDecoder().decode(TypingResult.self, from: Data(json.utf8)) }
}

guard wait(until: typing != nil || jsError != nil, timeout: 10) else {
    print("FAIL: typing probe timed out")
    exit(1)
}
if let jsError {
    print("FAIL: typing probe error \(jsError)")
    exit(1)
}
guard let typing else {
    print("FAIL: editor accepted no input")
    exit(1)
}
print("typing: focused=\(typing.focused) chars \(typing.before) -> \(typing.after)")

var failures: [String] = []
if !snapshot.codeMirror { failures.append("CodeMirror did not mount (blank canvas regression)") }
if snapshot.lineCount == 0 { failures.append("no rendered lines") }
if snapshot.height < 100 { failures.append("editor root collapsed to \(snapshot.height)pt") }
if !snapshot.text.contains("Markwise") { failures.append("document text missing from canvas") }
if !typing.focused { failures.append("canvas did not take focus") }
if typing.after <= typing.before { failures.append("typing produced no change") }

if failures.isEmpty {
    print("PASS: file:// editor renders and accepts input")
    exit(0)
} else {
    print("FAIL: " + failures.joined(separator: "; "))
    exit(1)
}

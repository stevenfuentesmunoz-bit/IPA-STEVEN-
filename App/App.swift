import SwiftUI
import WebKit

@main struct UabeaApp: App {
    var body: some Scene { WindowGroup { Web().ignoresSafeArea() } }
}

struct Web: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let w = WKWebView()
        w.navigationDelegate = context.coordinator
        w.uiDelegate = context.coordinator
        w.scrollView.contentInsetAdjustmentBehavior = .never
        if let u = Bundle.main.url(forResource: "index", withExtension: "html") {
            w.loadFileURL(u, allowingReadAccessTo: u.deletingLastPathComponent())
        }
        return w
    }
    func updateUIView(_ v: WKWebView, context: Context) {}
}

func top() -> UIViewController? {
    var c = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController
    while let p = c?.presentedViewController { c = p }
    return c
}

final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
    var files: [ObjectIdentifier: URL] = [:]

    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(a.shouldPerformDownload ? .download : .allow)
    }
    func webView(_ w: WKWebView, navigationAction: WKNavigationAction, didBecome d: WKDownload) { d.delegate = self }

    func download(_ d: WKDownload, decideDestinationUsing r: URLResponse, suggestedFilename n: String, completionHandler: @escaping (URL?) -> Void) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let u = dir.appendingPathComponent(n)
        files[ObjectIdentifier(d)] = u
        completionHandler(u)
    }
    func downloadDidFinish(_ d: WKDownload) {
        guard let u = files.removeValue(forKey: ObjectIdentifier(d)) else { return }
        let s = UIActivityViewController(activityItems: [u], applicationActivities: nil)
        guard let t = top() else { return }
        s.popoverPresentationController?.sourceView = t.view
        t.present(s, animated: true)
    }
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping () -> Void) {
        guard let t = top() else { completionHandler(); return }
        let a = UIAlertController(title: nil, message: m, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        t.present(a, animated: true)
    }
}

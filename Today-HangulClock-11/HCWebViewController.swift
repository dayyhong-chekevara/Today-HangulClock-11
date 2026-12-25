/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa
import WebKit

/// Owns the web view that renders the widgets of one screen.
@MainActor
final class HCWebViewController: NSObject {
    private static let retryDelay: TimeInterval = 5
    private static let configuration = makeConfiguration()

    let webView: WKWebView
    private var url: URL?

    init(frame: NSRect) {
        webView = WKWebView(
            frame: frame,
            configuration: HCWebViewController.configuration
        )
        super.init()

        // no public API for a transparent web view / the "Inspect Element" menu
        HCWebViewController.setPrivate("drawsBackground", to: false, on: webView)
        HCWebViewController.setPrivate(
            "developerExtrasEnabled",
            to: true,
            on: webView.configuration.preferences
        )
        if #available(macOS 12.0, *) {
            webView.underPageBackgroundColor = .clear
        }
        if #available(macOS 13.3, *) {
            webView.isInspectable = true
        }
        webView.navigationDelegate = self
    }

    func load(_ newUrl: URL) {
        url = newUrl
        loadCurrentUrl()
    }

    func reload() {
        webView.reloadFromOrigin()
    }

    @objc func redraw() {
        webView.needsDisplay = true
    }

    func redraw(after delay: TimeInterval) {
        perform(#selector(redraw as () -> Void), with: nil, afterDelay: delay)
    }

    func destroy() {
        NSObject.cancelPreviousPerformRequests(withTarget: self)
        webView.navigationDelegate = nil
        webView.stopLoading()
        webView.removeFromSuperview()
    }

    @objc private func loadCurrentUrl() {
        NSObject.cancelPreviousPerformRequests(
            withTarget: self,
            selector: #selector(loadCurrentUrl),
            object: nil
        )
        if let url = url {
            webView.load(URLRequest(url: url))
        }
    }

    private func loadFailed(_ error: Error) {
        // a newer load replaced this one
        if (error as NSError).code == NSURLErrorCancelled { return }

        NSLog("Error loading webview: %@", error.localizedDescription)
        perform(
            #selector(loadCurrentUrl),
            with: nil,
            afterDelay: HCWebViewController.retryDelay
        )
    }

    /// Key-value coding raises an uncatchable exception for unknown keys, so
    /// check that WebKit still has the (underscored) setter first.
    private static func setPrivate(_ key: String, to value: Bool, on object: NSObject) {
        let name = key.prefix(1).uppercased() + key.dropFirst()
        let setters = ["set\(name):", "_set\(name):"].map(NSSelectorFromString)
        if setters.contains(where: { object.responds(to: $0) }) {
            object.setValue(value, forKey: key)
        } else {
            NSLog("WebKit no longer has %@", key)
        }
    }

    private static func makeConfiguration() -> WKWebViewConfiguration {
        let controller = WKUserContentController()
        controller.add(HCLocation(), name: "geolocation")

        if
            let scriptUrl = Bundle.main.url(forResource: "geolocation", withExtension: "js"),
            let script = try? String(contentsOf: scriptUrl, encoding: .utf8)
        {
            controller.addUserScript(atDocumentStart(script))
        }

        // hack to make old widgets relying on process.argv[0] work
        let nodePath = Bundle.main.path(forResource: "localnode", ofType: nil) ?? ""
        controller.addUserScript(atDocumentStart(
            "process = {argv: ['\(nodePath)'.replace(/ /g, '\\\\ ')]}"
        ))

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = controller
        return configuration
    }

    private static func atDocumentStart(_ source: String) -> WKUserScript {
        return WKUserScript(
            source: source,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
    }
}

extension HCWebViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        NSLog("loaded %@", webView.url?.absoluteString ?? "")
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        loadFailed(error)
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        loadFailed(error)
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        guard navigationAction.targetFrame?.isMainFrame == true else {
            decisionHandler(.allow)
            return
        }

        let target = navigationAction.request.url
        if target == url {
            decisionHandler(.allow)
            return
        }

        // links in widgets open in the browser, never in the clock window
        if navigationAction.navigationType == .linkActivated, let target = target {
            NSWorkspace.shared.open(target)
        }
        decisionHandler(.cancel)
    }
}

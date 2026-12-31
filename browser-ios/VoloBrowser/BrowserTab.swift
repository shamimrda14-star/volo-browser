import Foundation
import UIKit
import WebKit

/// One browser tab: owns a WKWebView and publishes its state for SwiftUI.
/// Private tabs use a non-persistent website data store, so cookies and
/// site data vanish when the tab is closed and nothing is written to history.
final class BrowserTab: NSObject, ObservableObject, Identifiable {
    let id = UUID()
    let isPrivate: Bool
    let webView: WKWebView

    @Published var title: String
    @Published var url: URL?
    @Published var isLoading = false
    @Published var progress: Double = 0
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var errorMessage: String?
    @Published var findMessage: String?

    /// Called after a page finishes loading (non-private tabs only).
    var onPageLoaded: ((String, URL) -> Void)?

    private var observations: [NSKeyValueObservation] = []

    init(isPrivate: Bool = false) {
        self.isPrivate = isPrivate
        self.title = isPrivate ? "Private Tab" : "New Tab"

        let configuration = WKWebViewConfiguration()
        if isPrivate {
            configuration.websiteDataStore = .nonPersistent()
        }
        configuration.allowsInlineMediaPlayback = true
        self.webView = WKWebView(frame: .zero, configuration: configuration)

        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true

        observations.append(webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
            DispatchQueue.main.async { self?.progress = webView.estimatedProgress }
        })
        observations.append(webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                if let pageTitle = webView.title, !pageTitle.isEmpty {
                    self.title = pageTitle
                }
            }
        })
        observations.append(webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
            DispatchQueue.main.async { self?.url = webView.url }
        })
    }

    deinit {
        observations.forEach { $0.invalidate() }
    }

    var displayTitle: String {
        if url == nil { return isPrivate ? "Private Tab" : "New Tab" }
        return title.isEmpty ? (url?.host ?? "Untitled") : title
    }

    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func reload() { webView.reload() }
    func stopLoading() { webView.stopLoading() }

    func find(_ text: String) {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            findMessage = nil
            return
        }
        webView.find(query, configuration: WKFindConfiguration()) { [weak self] result in
            DispatchQueue.main.async {
                self?.findMessage = result.matchFound ? "Found" : "Not found"
            }
        }
    }

    private func refreshNavigationState() {
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
        url = webView.url
    }
}

extension BrowserTab: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
        refreshNavigationState()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        progress = 1
        refreshNavigationState()
        if let pageTitle = webView.title, !pageTitle.isEmpty {
            title = pageTitle
        }
        if !isPrivate, let loadedURL = webView.url,
           let scheme = loadedURL.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            onPageLoaded?(title, loadedURL)
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        refreshNavigationState()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        refreshNavigationState()
        let nsError = error as NSError
        // Ignore cancellations (e.g. a new load replacing this one).
        if nsError.code != NSURLErrorCancelled {
            errorMessage = error.localizedDescription
        }
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let targetURL = navigationAction.request.url,
           let scheme = targetURL.scheme?.lowercased(),
           ["tel", "mailto", "sms", "facetime"].contains(scheme) {
            UIApplication.shared.open(targetURL)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }
}

extension BrowserTab: WKUIDelegate {
    // Links that would open a new window (target="_blank") load in this tab.
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }
}

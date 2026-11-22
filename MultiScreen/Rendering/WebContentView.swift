import SwiftUI
import WebKit

/// Web page in a `WKWebView` with optional zoom, periodic reload and automatic
/// retry after network errors (handy for unattended dashboards).
struct WebContentView: UIViewRepresentable {
    let url: URL
    let zoom: Double
    let desktopSite: Bool
    let reloadInterval: Double

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.defaultWebpagePreferences.preferredContentMode = desktopSite ? .desktop : .mobile

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.showsVerticalScrollIndicator = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.pageZoom = CGFloat(zoom)
        webView.navigationDelegate = context.coordinator
        context.coordinator.start(webView: webView, url: url, reloadInterval: reloadInterval)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if abs(webView.pageZoom - CGFloat(zoom)) > 0.001 {
            webView.pageZoom = CGFloat(zoom)
        }
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        coordinator.stop()
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        private weak var webView: WKWebView?
        private var url: URL?
        private var reloadTask: Task<Void, Never>?
        private var retryTask: Task<Void, Never>?

        func start(webView: WKWebView, url: URL, reloadInterval: Double) {
            self.webView = webView
            self.url = url
            loadInitialPage()
            guard reloadInterval > 0 else { return }
            reloadTask = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(reloadInterval))
                    guard !Task.isCancelled else { return }
                    self?.reload()
                }
            }
        }

        func stop() {
            reloadTask?.cancel()
            retryTask?.cancel()
            webView?.stopLoading()
        }

        private func loadInitialPage() {
            guard let url, let webView else { return }
            webView.load(URLRequest(url: url))
        }

        private func reload() {
            guard let webView else { return }
            if webView.url == nil {
                loadInitialPage()
            } else {
                webView.reload()
            }
        }

        private func scheduleRetry(after error: Error) {
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
            retryTask?.cancel()
            retryTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(15))
                guard !Task.isCancelled else { return }
                self?.loadInitialPage()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            scheduleRetry(after: error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            scheduleRetry(after: error)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            webView.reload()
        }
    }
}

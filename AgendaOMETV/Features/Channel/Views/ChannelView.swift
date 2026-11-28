import OSLog
import SwiftUI
import WebKit

@MainActor
final class WebController: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    let webView: WKWebView
    @Published var progress = 0.0
    @Published var canGoBack = false
    @Published var failed = false
    private var loadedURL: URL?
    private var observers: [NSKeyValueObservation] = []

    override init() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        observers = [
            webView.observe(\.estimatedProgress) { [weak self] web, _ in
                Task { @MainActor in self?.progress = web.estimatedProgress }
            },
            webView.observe(\.canGoBack) { [weak self] web, _ in
                Task { @MainActor in self?.canGoBack = web.canGoBack }
            }
        ]
    }

    func load(_ url: URL) {
        guard AppConfig.allows(url) else { failed = true; return }
        guard loadedURL != url else { return }
        loadedURL = url
        failed = false
        webView.load(URLRequest(url: url))
    }

    func reload() {
        let retrying = failed
        failed = false
        if !retrying, webView.url != nil { webView.reload() }
        else if let loadedURL { webView.load(URLRequest(url: loadedURL)) }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { failed = false }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { failed = true }

    private func handleFailure(_ error: Error) {
        let error = error as NSError
        if error.domain != NSURLErrorDomain || error.code != NSURLErrorCancelled { failed = true }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, AppConfig.allows(url) else {
            AppConfig.logger.notice("Blocked a WebView navigation outside the HTTPS allowlist")
            if action.targetFrame?.isMainFrame != false { failed = true }
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard let url = response.response.url, AppConfig.allows(url) else {
            AppConfig.logger.notice("Blocked a WebView response outside the HTTPS allowlist")
            if response.isForMainFrame { failed = true }
            decisionHandler(.cancel)
            return
        }
        if response.isForMainFrame,
           !response.canShowMIMEType || ((response.response as? HTTPURLResponse)?.statusCode ?? 200) >= 400 {
            failed = true
            decisionHandler(.cancel)
        } else {
            decisionHandler(.allow)
        }
    }

    // Страница сама запросит камеру/микрофон — iOS покажет системный диалог.
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) {
        // Камера/микрофон — только для хоста, ссылку на который отдал Supabase (не для сторонних iframe/редиректов).
        let allowed = origin.protocol == "https" && origin.host.lowercased() == loadedURL?.host(percentEncoded: false)?.lowercased()
            && (origin.port == 0 || origin.port == 443)
        decisionHandler(allowed ? .prompt : .deny)
    }

    // Ссылки с target=_blank открываем в том же окне.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil,
           let url = navigationAction.request.url, AppConfig.allows(url) {
            webView.load(navigationAction.request)
        }
        return nil
    }
}

struct WebViewHost: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct ChannelView: View {
    let url: URL
    @StateObject private var web = WebController()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            WebViewHost(webView: web.webView)
                .ignoresSafeArea()
            if web.progress < 1 && !web.failed {
                VStack {
                    GeometryReader { geo in
                        Theme.gradient.frame(width: geo.size.width * web.progress, height: 2)
                    }.frame(height: 2)
                    Spacer()
                }
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
            }
            if web.failed {
                ContentUnavailableView {
                    Label("Page unavailable", systemImage: "exclamationmark.circle")
                } description: {
                    Text("The page couldn’t be loaded.")
                } actions: {
                    Button("Try again") { web.reload() }.buttonStyle(.borderedProminent)
                }
                .background(Color(.systemGroupedBackground).ignoresSafeArea())
                .transition(.opacity)
            }
        }
        .animation(.snappy, value: web.failed)
        .task { web.load(url) }
    }
}

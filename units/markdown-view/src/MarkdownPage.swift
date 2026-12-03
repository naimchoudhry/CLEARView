// clear-implements: markdown-view#1.1
// clear-implements: markdown-view#1.7
// clear-implements: markdown-view#1.8
// clear-implements: markdown-view#1.9
// clear-implements: markdown-view#2.3
// clear-implements: markdown-view#3.1
// clear-implements: markdown-view#4.2
// clear-implements: web-content-safety#1.1
// clear-implements: web-content-safety#2.1
// clear-implements: web-content-safety#2.2
// clear-implements: web-content-safety#2.3
// clear-implements: web-content-safety#2.4
// clear-implements: web-content-safety#3.1
import AppKit
import Foundation
import MarkdownStudioScripts
import MarkdownViewContract
import WebKit

/// The app's page in its own web view, showing one document at a time.
///
/// Document content reaches the page only as the converter's HTML. The page's Content-Security-Policy lets no script
/// run but the app's own user scripts, every navigation after the page's own load is cancelled, and no window is
/// ever opened: a clicked link comes back here as a message, to act on (markdown-view#4.2).
final class MarkdownPage: NSObject, MarkdownPageHosting {
    let webView: WKWebView
    var configuration: MarkdownViewConfiguration

    /// Set when the page's own navigation is allowed, so every later one is cancelled.
    fileprivate(set) var pageHasLoaded = false
    private var isLoaded = false
    private var loadWaiters: [CheckedContinuation<Void, Never>] = []
    /// The path and opened folder of the document the page shows: links resolve from it, and a new version of it keeps
    /// the reader's place.
    private var shownDocumentPath = ""
    private var shownDocumentRoot: URL?
    private var hasShownDocument = false
    private var lastRequestedDocument: MarkdownDocument?
    private var lastRequestedRoot: URL?
    private var renderingChain: Task<Void, Never>?
    private let relay = MarkdownPageRelay()

    init(configuration: MarkdownViewConfiguration) {
        self.configuration = configuration
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.setURLSchemeHandler(relay, forURLScheme: MarkdownPageNames.scheme)
        webConfiguration.userContentController.add(relay, contentWorld: .page, name: "link")
        for source in [MarkdownStudioScripts.converterSource, MarkdownStudioScripts.tokenizerSource,
                       MarkdownPageResources.script] {
            webConfiguration.userContentController.addUserScript(
                WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .page))
        }
        webConfiguration.preferences.javaScriptCanOpenWindowsAutomatically = false
        webView = MarkdownWebView(frame: .zero, configuration: webConfiguration)
        webView.allowsLinkPreview = false
        webView.allowsBackForwardNavigationGestures = false
        super.init()
        relay.page = self
        webView.navigationDelegate = relay
        webView.uiDelegate = relay
        webView.loadHTMLString(MarkdownPageResources.html, baseURL: MarkdownPageNames.pageURL)
    }

    func waitUntilLoaded() async {
        if isLoaded { return }
        await withCheckedContinuation { loadWaiters.append($0) }
    }

    func show(_ document: MarkdownDocument) async {
        await enqueue(document).value
    }

    /// For the SwiftUI view, which asks again whenever it updates: the same document from the same folder again
    /// leaves the page as it is, scrolled where the reader left it.
    func showIfChanged(_ document: MarkdownDocument) {
        guard document != lastRequestedDocument || configuration.root != lastRequestedRoot else { return }
        enqueue(document)
    }

    /// Shows documents in the order they were asked for, each once the page has loaded.
    @discardableResult private func enqueue(_ document: MarkdownDocument) -> Task<Void, Never> {
        lastRequestedDocument = document
        lastRequestedRoot = configuration.root
        let previous = renderingChain
        let rendering = Task {
            await previous?.value
            await render(document)
        }
        renderingChain = rendering
        return rendering
    }

    private func render(_ document: MarkdownDocument) async {
        await waitUntilLoaded()
        // The same file again, from the same folder, is a new version of it: the reader stays where they were.
        // Another file starts at the top.
        let root = configuration.root
        let keepsPlace = hasShownDocument && document.relativePath == shownDocumentPath && root == shownDocumentRoot
        shownDocumentPath = document.relativePath
        shownDocumentRoot = root
        hasShownDocument = true
        _ = try? await webView.callAsyncJavaScript(
            "return window.clearView.show(markdown, base, keepPlace)",
            arguments: ["markdown": document.text, "base": Self.baseAddress(forDocumentAt: document.relativePath),
                        "keepPlace": keepsPlace],
            in: nil, contentWorld: .page)
    }

    /// The document's folder under the page's address: relative images resolve against it, and the URL parser stops
    /// any path that climbs above the opened folder at its top (markdown-view#3.1).
    static func baseAddress(forDocumentAt relativePath: String) -> String {
        let folder = relativePath.split(separator: "/").dropLast().joined(separator: "/")
        let encoded = folder.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
        return MarkdownPageNames.pageURL.absoluteString + (encoded.isEmpty ? "" : encoded + "/")
    }

    fileprivate func pageDidFinishLoading() {
        isLoaded = true
        let waiters = loadWaiters
        loadWaiters = []
        waiters.forEach { $0.resume() }
    }

    fileprivate func decide(_ url: URL) -> WKNavigationActionPolicy {
        let decision = MarkdownViewUnit.navigationDecision(for: url, pageHasLoaded: pageHasLoaded)
        if decision == .allow { pageHasLoaded = true }
        return decision == .allow ? .allow : .cancel
    }

    fileprivate func linkClicked(_ href: String) {
        switch MarkdownViewUnit.linkTarget(forHref: href, inDocumentAt: shownDocumentPath) {
        case .external(let url):
            if let opener = configuration.opener {
                opener.open(url)
            } else {
                NSWorkspace.shared.open(url)
            }
        case .localFile(let path):
            configuration.onOpenLocalFile(path)
        case .ignored:
            break
        }
    }

    fileprivate func response(for url: URL) -> MarkdownFileResponse {
        MarkdownViewUnit.fileResponse(for: url, root: configuration.root)
    }
}

/// The web view's delegates and handlers. WebKit holds them strongly, so they hold the page weakly.
private final class MarkdownPageRelay: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler,
    WKURLSchemeHandler
{
    weak var page: MarkdownPage?

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async
        -> WKNavigationActionPolicy
    {
        guard let page, let url = navigationAction.request.url else { return .cancel }
        return page.decide(url)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        page?.pageDidFinishLoading()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        page?.pageDidFinishLoading()  // so nothing waits forever; the page shows nothing
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        page?.pageDidFinishLoading()
    }

    /// Never a new window or web view, whatever asks for one (web-content-safety#2.2).
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        nil
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "link", message.frameInfo.isMainFrame, let href = message.body as? String else { return }
        page?.linkClicked(href)
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url, let page,
              case .file(let data, let mimeType) = page.response(for: url)
        else {
            urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        urlSchemeTask.didReceive(URLResponse(url: url, mimeType: mimeType, expectedContentLength: data.count,
                                             textEncodingName: nil))
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {}
}

/// A web view whose context menu has no commands that would navigate, reload, download or open a window. The page's
/// policies would stop them anyway; this keeps the menu from offering what can't happen.
private final class MarkdownWebView: WKWebView {
    private static let removedMenuItems: Set<String> = [
        "WKMenuItemIdentifierOpenLink", "WKMenuItemIdentifierOpenLinkInNewWindow",
        "WKMenuItemIdentifierDownloadLinkedFile", "WKMenuItemIdentifierOpenImageInNewWindow",
        "WKMenuItemIdentifierDownloadImage", "WKMenuItemIdentifierOpenFrameInNewWindow",
        "WKMenuItemIdentifierOpenMediaInNewWindow", "WKMenuItemIdentifierDownloadMedia",
        "WKMenuItemIdentifierReload", "WKMenuItemIdentifierGoBack", "WKMenuItemIdentifierGoForward",
    ]

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        menu.items.removeAll { item in item.identifier.map { Self.removedMenuItems.contains($0.rawValue) } ?? false }
        while menu.items.first?.isSeparatorItem == true { menu.removeItem(at: 0) }
        while menu.items.last?.isSeparatorItem == true { menu.removeItem(at: menu.items.count - 1) }
        super.willOpenMenu(menu, with: event)
    }
}

/// The page and its script, from this unit's resources.
enum MarkdownPageResources {
    static let html = load("page", "html")
    static let script = load("view", "js")

    private static func load(_ name: String, _ ext: String) -> String {
        guard let url = Bundle.module.url(forResource: name, withExtension: ext),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { preconditionFailure("\(name).\(ext) is missing from the MarkdownView resources") }
        return text
    }
}

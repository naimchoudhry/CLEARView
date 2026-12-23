// clear-implements: markdown-view#1.7
// clear-implements: markdown-view#1.8
// clear-implements: markdown-view#1.9
// clear-implements: markdown-view#1.10
// clear-implements: markdown-view#1.12
// clear-implements: markdown-view#2.3
// clear-implements: markdown-view#2.4
// clear-implements: markdown-view#3.1
// clear-implements: markdown-view#4.3
// clear-implements: markdown-view#6.1
// clear-implements: markdown-view#6.6
// clear-implements: markdown-view#6.7
// clear-implements: markdown-view#6.8
// clear-implements: markdown-view#6.10
// clear-implements: markdown-view#6.11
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

/// The app's page in its own web view, showing one document at a time, at the configuration's zoom, and finding text
/// in it.
///
/// Document content reaches the page only as the converter's HTML. The page's Content-Security-Policy lets no script
/// run but the app's own user scripts, every navigation after the page's own load is cancelled, and no window is
/// ever opened: a clicked link comes back here as a message, to act on (markdown-view#4.3).
///
/// Showing, finding and selecting a match run one at a time, in the order they're asked for, and each find result the
/// page comes to goes to `onFindResult` before the call that led to it returns (markdown-view#6.11).
///
/// The conformance's main-actor isolation is written out, not inferred: without it, Xcode 26's compiler rejects the
/// conformance as depending on the main-actor conformance to `MarkdownFinding`, which `MarkdownPageHosting` refines.
final class MarkdownPage: NSObject, @MainActor MarkdownPageHosting {
    let webView: WKWebView
    /// The web view with the cover over it, for the detail pane (markdown-view#1.12).
    let view: NSView
    private let cover = MarkdownLoadingCover()
    var configuration: MarkdownViewConfiguration {
        didSet { applyZoom() }
    }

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
    /// Counts the documents asked for, so the cover stays until the last of them has shown (markdown-view#1.12).
    private var requestCount = 0
    private var lastRequestedRoot: URL?
    /// The last call asked for; the next one starts when it ends.
    private var lastOperation: Task<Void, Never>?
    /// Set once the page has been handed to `onFinderReady` (markdown-view#6.10).
    private var hasHandedOverFinder = false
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
        view = MarkdownPageContainer(webView: webView, cover: cover)
        super.init()
        relay.page = self
        webView.navigationDelegate = relay
        webView.uiDelegate = relay
        applyZoom()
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
        // Documents show in the order asked for, so this one is a new version of the shown one (1.9) exactly when it
        // has the path and opened folder of the one asked for before it. Another one's cover timer starts now, while
        // documents before it may still be showing (1.12).
        let isNewVersion = lastRequestedDocument?.relativePath == document.relativePath
            && lastRequestedRoot == configuration.root
        lastRequestedDocument = document
        lastRequestedRoot = configuration.root
        requestCount += 1
        let request = requestCount
        let askedAt = ContinuousClock.now
        let coverTimer = isNewVersion ? nil : startCoverTimer(for: document, askedAt: askedAt)
        return inOrder {
            await self.render(document, request: request, askedAt: askedAt, coverTimer: coverTimer)
        }
    }

    func find(_ search: MarkdownFindSearch?) async -> MarkdownFindResult {
        await inOrder {
            let result = await self.callFinding("return window.clearView.find(search)",
                                                arguments: ["search": Self.scriptValue(of: search)])
            return self.report(result)
        }.value
    }

    func selectMatch(_ index: Int) async -> MarkdownFindResult {
        await inOrder {
            let result = await self.callFinding("return window.clearView.selectMatch(index)",
                                                arguments: ["index": index])
            return self.report(result)
        }.value
    }

    /// Runs `operation` once every call asked for before it has ended.
    private func inOrder<Value: Sendable>(_ operation: @escaping @MainActor () async -> Value) -> Task<Value, Never> {
        let previous = lastOperation
        let task = Task {
            await previous?.value
            return await operation()
        }
        lastOperation = Task { _ = await task.value }
        return task
    }

    /// Tells `onFindResult` a result the page came to.
    private func report(_ result: MarkdownFindResult) -> MarkdownFindResult {
        configuration.onFindResult?(result)
        return result
    }

    /// Calls one of the page script's find functions once the page has loaded, and reads the result it returns.
    private func callFinding(_ script: String, arguments: [String: Any]) async -> MarkdownFindResult {
        await waitUntilLoaded()
        let returned = try? await webView.callAsyncJavaScript(script, arguments: arguments, in: nil, contentWorld: .page)
        return Self.findResult(fromScript: returned as? String) ?? .none
    }

    /// A search as the page's script takes it, or null for none.
    private static func scriptValue(of search: MarkdownFindSearch?) -> Any {
        guard let search else { return NSNull() }
        return ["query": search.query, "matchCase": search.matchCase,
                "usesRegularExpression": search.usesRegularExpression, "mode": search.mode.rawValue]
    }

    /// A result as the page's script returns it: JSON with `count`, `current` and `error`, the last two null for none.
    private static func findResult(fromScript json: String?) -> MarkdownFindResult? {
        guard let data = json?.data(using: .utf8),
              let result = try? JSONDecoder().decode(ScriptFindResult.self, from: data)
        else { return nil }
        return MarkdownFindResult(count: result.count, current: result.current, error: result.error)
    }

    private nonisolated struct ScriptFindResult: Decodable {
        let count: Int
        let current: Int?
        let error: String?
    }

    /// Lays the page out at the configuration's zoom, which `pageZoom` does without rendering the document again; a
    /// zoom that isn't a finite number above 0 shows the page at 1 (markdown-view#2.4).
    private func applyZoom() {
        let zoom = configuration.zoom
        let pageZoom = zoom.isFinite && zoom > 0 ? zoom : 1
        if webView.pageZoom != pageZoom { webView.pageZoom = pageZoom }
    }

    private func render(_ document: MarkdownDocument, request: Int, askedAt: ContinuousClock.Instant,
                        coverTimer: Task<Void, Never>?) async {
        // The same file again, from the same folder, is a new version of it: the reader stays where they were.
        // Another file starts at the top, and is covered while it takes longer than the delay to show (1.12).
        let root = configuration.root
        let keepsPlace = hasShownDocument && document.relativePath == shownDocumentPath && root == shownDocumentRoot
        defer { coverTimer?.cancel() }
        await waitUntilLoaded()
        shownDocumentPath = document.relativePath
        shownDocumentRoot = root
        hasShownDocument = true
        // With a search active, the page searches the new content again: the same document keeps its current match,
        // and another has none (markdown-view#6.8).
        let searchedAgain = try? await webView.callAsyncJavaScript(
            "return window.clearView.show(markdown, base, keepPlace)",
            arguments: ["markdown": document.text, "base": Self.baseAddress(forDocumentAt: document.relativePath),
                        "keepPlace": keepsPlace],
            in: nil, contentWorld: .page)
        // The page has the document, but WebKit can take far longer to draw it than the script took, as with a code
        // block of thousands of coloured spans: another document's timer runs on until it has been drawn (CV-29).
        var isDrawn = false
        if coverTimer != nil, request == requestCount {
            await waitUntilDrawn()
            isDrawn = true
        }
        coverTimer?.cancel()
        // The timer may not have had its turn on the main actor while the page was busy: past the delay, the page
        // is covered all the same, if only until it is drawn.
        if coverTimer != nil, request == requestCount, cover.text != Self.loadingText(for: document),
           ContinuousClock.now - askedAt >= configuration.loadingDelay {
            setCover(Self.loadingText(for: document))
        }
        if cover.text != nil, request == requestCount {
            if !isDrawn { await waitUntilDrawn() }
            setCover(nil)
        }
        if let result = Self.findResult(fromScript: searchedAgain as? String) {
            _ = report(result)
        }
        // Once it shows its first document, the page can be searched (markdown-view#6.10).
        if !hasHandedOverFinder {
            hasHandedOverFinder = true
            configuration.onFinderReady?(self)
        }
    }

    /// Waits until WebKit has drawn what the page holds, or a moment where it draws nothing, as a web view outside a
    /// window doesn't (1.12).
    private func waitUntilDrawn() async {
        _ = try? await webView.callAsyncJavaScript(
            "await Promise.race([new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done))), "
                + "new Promise(done => setTimeout(done, 100))])",
            arguments: [:], in: nil, contentWorld: .page)
    }

    /// Covers the page with "Loading <name>…" once the configuration's delay has passed since the document was asked
    /// for, unless cancelled first.
    private func startCoverTimer(for document: MarkdownDocument, askedAt: ContinuousClock.Instant) -> Task<Void, Never> {
        let deadline = askedAt + configuration.loadingDelay
        let text = Self.loadingText(for: document)
        return Task { [weak self] in
            try? await Task.sleep(until: deadline)
            guard !Task.isCancelled else { return }
            self?.setCover(text)
        }
    }

    /// "Loading <name>…", the name being the last part of the document's path (1.12).
    static func loadingText(for document: MarkdownDocument) -> String {
        "Loading \(document.relativePath.split(separator: "/").last.map(String.init) ?? document.relativePath)…"
    }

    /// Shows or hides the cover, telling `onLoading` each change (1.12).
    private func setCover(_ text: String?) {
        guard text != cover.text else { return }
        cover.text = text
        configuration.onLoading?(text)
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
        // Search with Google, on selected text, opens the default browser (CV-28).
        "WKMenuItemIdentifierSearchWeb",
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

/// The web view, with the loading cover over it (markdown-view#1.12).
private final class MarkdownPageContainer: NSView {
    init(webView: WKWebView, cover: NSView) {
        super.init(frame: .zero)
        for view in [webView, cover] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            NSLayoutConstraint.activate([
                view.leadingAnchor.constraint(equalTo: leadingAnchor), view.trailingAnchor.constraint(equalTo: trailingAnchor),
                view.topAnchor.constraint(equalTo: topAnchor), view.bottomAnchor.constraint(equalTo: bottomAnchor),
            ])
        }
    }

    required init?(coder: NSCoder) { nil }
}

/// An empty pane in the page's background colour with a spinning indicator and the loading text, hidden while its
/// text is nil (markdown-view#1.12). While it shows, it takes the clicks and scrolls over it, so the page under it,
/// still showing the document before, can't be clicked or scrolled.
final class MarkdownLoadingCover: NSView {
    /// The page's `--bg`: white, or #1e1e1e in Dark Mode.
    private static let pageBackground = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0x1E / 255, green: 0x1E / 255, blue: 0x1E / 255, alpha: 1) : .white
    }

    private let spinner = NSProgressIndicator()
    private let label = NSTextField(labelWithString: "")

    var text: String? {
        didSet {
            label.stringValue = text ?? ""
            isHidden = text == nil
            if text == nil { spinner.stopAnimation(nil) } else { spinner.startAnimation(nil) }
        }
    }

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        isHidden = true
        spinner.style = .spinning
        spinner.controlSize = .regular
        label.textColor = .secondaryLabelColor
        let stack = NSStackView(views: [spinner, label])
        stack.orientation = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo: centerXAnchor),
                                     stack.centerYAnchor.constraint(equalTo: centerYAnchor)])
    }

    required init?(coder: NSCoder) { nil }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = Self.pageBackground.cgColor
        }
    }
}

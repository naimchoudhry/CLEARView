// clear-contract: markdown-view, web-content-safety
import AppKit
import Foundation
import SwiftUI
import WebKit

// The Markdown view: the app's own page in a web view, showing one document at a time (markdown-view), within the
// limits of the web-content-safety policy.

/// A document to show.
nonisolated public struct MarkdownDocument: Hashable, Sendable {
    /// The Markdown text.
    public let text: String
    /// Where the document is, relative to the opened folder, with `/` between names, such as `docs/guide.md`.
    /// Relative image addresses and links resolve from its folder (markdown-view#3.1, #4.1).
    public let relativePath: String

    public init(text: String, relativePath: String) {
        self.text = text
        self.relativePath = relativePath
    }
}

/// Where a clicked link leads (markdown-view#4.1).
nonisolated public enum MarkdownLinkTarget: Hashable, Sendable {
    /// An `http`, `https` or `mailto` address, for the link opener.
    case external(URL)
    /// A path relative to the opened folder, with `/` between names and no `.` or `..` names, for `onOpenLocalFile`.
    case localFile(String)
    /// Nothing happens.
    case ignored
}

/// Whether the page may make a navigation (web-content-safety#2.1).
nonisolated public enum MarkdownNavigationDecision: Hashable, Sendable {
    case allow
    case cancel
}

/// The answer to one of the page's requests for a `clearview://project/<path>` address (web-content-safety#3.1).
nonisolated public enum MarkdownFileResponse: Hashable, Sendable {
    case file(data: Data, mimeType: String)
    case notFound
}

/// Addresses and names the page uses.
nonisolated public enum MarkdownPageNames {
    /// The scheme the page and the opened folder's files are served under.
    public static let scheme = "clearview"
    /// The host of every address under `scheme`.
    public static let host = "project"
    /// The page's own address: the one navigation it allows (web-content-safety#2.1).
    public static let pageURL = URL(string: "clearview://project/")!
    /// The `id` of the element that holds the shown document's HTML (markdown-view#1.10).
    public static let contentElementID = "document"
    /// The CSS highlights that mark every match of a find, and the current one (markdown-view#6.9).
    public static let findHighlight = "find"
    public static let currentFindHighlight = "find-current"
}

/// Opens web and mail addresses (markdown-view#4.3).
public protocol MarkdownLinkOpening: AnyObject {
    func open(_ url: URL)
}

/// Where a match may sit among the words around it (markdown-view#6.4).
nonisolated public enum MarkdownFindMode: String, CaseIterable, Hashable, Sendable {
    case contains
    case startsWith
    case wholeWord
    case endsWith
}

/// What to find in the page, and how to match it (markdown-view, Requirement 6).
nonisolated public struct MarkdownFindSearch: Hashable, Sendable {
    public var query: String
    /// Off: letter case is ignored (markdown-view#6.3).
    public var matchCase: Bool
    /// On: `query` is a JavaScript regular expression (markdown-view#6.5); off: it is matched as written (#6.3).
    public var usesRegularExpression: Bool
    public var mode: MarkdownFindMode

    public init(query: String, matchCase: Bool = false, usesRegularExpression: Bool = false,
                mode: MarkdownFindMode = .contains) {
        self.query = query
        self.matchCase = matchCase
        self.usesRegularExpression = usesRegularExpression
        self.mode = mode
    }
}

/// What a find found (markdown-view, Requirement 6).
nonisolated public struct MarkdownFindResult: Hashable, Sendable {
    /// How many matches the page holds.
    public let count: Int
    /// The current match's index, counting from 0, or nil when there is none.
    public let current: Int?
    /// Why the search couldn't run, such as an invalid regular expression, or nil.
    public let error: String?

    public init(count: Int, current: Int?, error: String?) {
        self.count = count
        self.current = current
        self.error = error
    }

    /// No search: no matches, no current match, no error.
    public static let none = MarkdownFindResult(count: 0, current: nil, error: nil)
}

/// A page as the window's find bar uses it (markdown-view, Requirement 6). A page made by `makePage` is one; the
/// SwiftUI view hands its page to the configuration's `onFinderReady` (markdown-view#6.10). The page runs these calls
/// one at a time, in the order they're made (markdown-view#6.11).
public protocol MarkdownFinding: AnyObject {
    /// Shows a document (markdown-view, Requirement 1), even one the page already shows. Returns once `#document`
    /// holds it, its code is coloured, and an active search has been run again (markdown-view#6.8).
    func show(_ document: MarkdownDocument) async
    /// Finds `search` in the shown document, highlights the matches and reveals the current one; nil, or an empty
    /// query, ends the search (markdown-view#6.1–#6.7). Returns once the page has done it.
    func find(_ search: MarkdownFindSearch?) async -> MarkdownFindResult
    /// Makes the match at `index` current and reveals it; an index with no match changes nothing
    /// (markdown-view#6.6).
    func selectMatch(_ index: Int) async -> MarkdownFindResult
}

/// What the view shows documents from, at what zoom, and who hears about clicked links and finds.
public struct MarkdownViewConfiguration {
    /// The opened folder, which relative image addresses are served from; nil serves nothing (web-content-safety#3.1).
    public var root: URL?
    /// Receives `.external` addresses. With nil, they open with the system (`NSWorkspace`) (markdown-view#4.3).
    public var opener: (any MarkdownLinkOpening)?
    /// Receives `.localFile` paths (markdown-view#4.3).
    public var onOpenLocalFile: (String) -> Void
    /// The page's zoom: 1 for 100% (markdown-view#2.4).
    public var zoom: Double
    /// Given the page once it has loaded, so the window can find text in it (markdown-view#6.10).
    public var onFinderReady: ((any MarkdownFinding) -> Void)?
    /// Told each find result the page comes to, in order: each `find`'s and `selectMatch`'s, and each search it runs
    /// again by itself after showing a document (markdown-view#6.8, #6.11).
    public var onFindResult: ((MarkdownFindResult) -> Void)?
    /// How long another document may take to show before the page is covered with "Loading <name>…"
    /// (markdown-view#1.12).
    public var loadingDelay: Duration
    /// Told the loading text when the page is covered, and nil when it is uncovered (markdown-view#1.12).
    public var onLoading: ((String?) -> Void)?

    public init(root: URL?, opener: (any MarkdownLinkOpening)? = nil, onOpenLocalFile: @escaping (String) -> Void,
                zoom: Double = 1, onFinderReady: ((any MarkdownFinding) -> Void)? = nil,
                onFindResult: ((MarkdownFindResult) -> Void)? = nil, loadingDelay: Duration = .milliseconds(200),
                onLoading: ((String?) -> Void)? = nil) {
        self.root = root
        self.opener = opener
        self.onOpenLocalFile = onOpenLocalFile
        self.zoom = zoom
        self.onFinderReady = onFinderReady
        self.onFindResult = onFindResult
        self.loadingDelay = loadingDelay
        self.onLoading = onLoading
    }
}

/// The page, in its own web view. The evidence inspects the page through `webView`. It finds text as
/// `MarkdownFinding` says (markdown-view, Requirement 6).
public protocol MarkdownPageHosting: MarkdownFinding {
    /// The page's scripts run in the page's content world (`WKContentWorld.page`), where Markdown Studio's converter
    /// is the global `Markdown`, and `Markdown.toHTML(text)` gives a document's HTML. The evidence may replace
    /// `Markdown.toHTML` there with a function that throws, to make conversion fail (markdown-view#1.6).
    var webView: WKWebView { get }
    /// Read when the page needs it: for each file request, each clicked link and each search; setting it applies its
    /// zoom (markdown-view#2.4).
    var configuration: MarkdownViewConfiguration { get set }
}

/// The entry point the evidence and `app/` call: `public enum MarkdownViewUnit: MarkdownViewEntryPoint` in `src/`.
public protocol MarkdownViewEntryPoint {
    /// A page whose web view has finished loading the app's page, ready for `show`.
    static func makePage(configuration: MarkdownViewConfiguration) async -> any MarkdownPageHosting
    /// The SwiftUI view for the detail pane: a page showing `document`, kept up to date as either argument changes.
    static func makeView(document: MarkdownDocument, configuration: MarkdownViewConfiguration) -> AnyView
    /// Where a link leads, from its address as written and the path of the document it is in (markdown-view#4.1).
    static func linkTarget(forHref href: String, inDocumentAt relativePath: String) -> MarkdownLinkTarget
    /// Whether the page may make a navigation to `url` (web-content-safety#2.1).
    static func navigationDecision(for url: URL, pageHasLoaded: Bool) -> MarkdownNavigationDecision
    /// The answer to the page's request for `url`, serving files from `root` (web-content-safety#3.1, #3.2).
    static func fileResponse(for url: URL, root: URL?) -> MarkdownFileResponse
}

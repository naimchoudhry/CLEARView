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
    /// The `id` of the element that holds the shown document's HTML (markdown-view#1.1).
    public static let contentElementID = "document"
}

/// Opens web and mail addresses (markdown-view#4.2).
public protocol MarkdownLinkOpening: AnyObject {
    func open(_ url: URL)
}

/// What the view shows documents from, and who hears about clicked links.
public struct MarkdownViewConfiguration {
    /// The opened folder, which relative image addresses are served from; nil serves nothing (web-content-safety#3.1).
    public var root: URL?
    /// Receives `.external` addresses. With nil, they open with the system (`NSWorkspace`) (markdown-view#4.2).
    public var opener: (any MarkdownLinkOpening)?
    /// Receives `.localFile` paths (markdown-view#4.2).
    public var onOpenLocalFile: (String) -> Void

    public init(root: URL?, opener: (any MarkdownLinkOpening)? = nil, onOpenLocalFile: @escaping (String) -> Void) {
        self.root = root
        self.opener = opener
        self.onOpenLocalFile = onOpenLocalFile
    }
}

/// The page, in its own web view. The evidence inspects the page through `webView`.
public protocol MarkdownPageHosting: AnyObject {
    /// The page's scripts run in the page's content world (`WKContentWorld.page`), where Markdown Studio's converter
    /// is the global `Markdown`, and `Markdown.toHTML(text)` gives a document's HTML. The evidence may replace
    /// `Markdown.toHTML` there with a function that throws, to make conversion fail (markdown-view#1.6).
    var webView: WKWebView { get }
    /// Read when the page needs it: for each file request and each clicked link.
    var configuration: MarkdownViewConfiguration { get set }
    /// Shows a document (markdown-view, Requirement 1). Returns once `#document` holds it and its code is coloured.
    func show(_ document: MarkdownDocument) async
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

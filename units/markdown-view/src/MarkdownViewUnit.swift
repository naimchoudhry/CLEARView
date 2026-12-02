// clear-implements: markdown-view#4.1
// clear-implements: web-content-safety#2.1
// clear-implements: web-content-safety#3.1
import AppKit
import Foundation
import MarkdownViewContract
import SwiftUI

/// The Markdown view unit: the page that shows one document at a time, and the rules for what it may do.
public enum MarkdownViewUnit: MarkdownViewEntryPoint {
    public static func makePage(configuration: MarkdownViewConfiguration) async -> any MarkdownPageHosting {
        let page = MarkdownPage(configuration: configuration)
        await page.waitUntilLoaded()
        return page
    }

    public static func makeView(document: MarkdownDocument, configuration: MarkdownViewConfiguration) -> AnyView {
        AnyView(MarkdownPageView(document: document, configuration: configuration))
    }

    public static func linkTarget(forHref href: String, inDocumentAt relativePath: String) -> MarkdownLinkTarget {
        MarkdownLinkTargets.target(forHref: href, inDocumentAt: relativePath)
    }

    /// Only the page's own load is allowed, once.
    public static func navigationDecision(for url: URL, pageHasLoaded: Bool) -> MarkdownNavigationDecision {
        !pageHasLoaded && url.absoluteString == MarkdownPageNames.pageURL.absoluteString ? .allow : .cancel
    }

    public static func fileResponse(for url: URL, root: URL?) -> MarkdownFileResponse {
        MarkdownFileServer.response(for: url, root: root)
    }
}

// clear-implements: markdown-view#1.1
// clear-implements: markdown-view#1.7
// clear-implements: markdown-view#1.8
// clear-implements: markdown-view#1.9
import AppKit
import MarkdownViewContract
import SwiftUI
import WebKit

/// The detail pane's view: one page for the view's lifetime, kept showing the latest document and configuration.
/// Keeping the one page is what lets a new version of the shown document keep the reader's place, and the
/// configuration goes to the page before the document, so the page can tell a document from another opened folder.
/// The web view takes the window's appearance, so the page follows light and dark (markdown-view#2.2).
struct MarkdownPageView: NSViewRepresentable {
    let document: MarkdownDocument
    let configuration: MarkdownViewConfiguration

    func makeCoordinator() -> MarkdownPage {
        MarkdownPage(configuration: configuration)
    }

    func makeNSView(context: Context) -> WKWebView {
        context.coordinator.webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.configuration = configuration
        context.coordinator.showIfChanged(document)
    }
}

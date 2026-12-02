// clear-implements: markdown-view#1.1
// clear-implements: markdown-view#1.4
import AppKit
import MarkdownViewContract
import SwiftUI
import WebKit

/// The detail pane's view: one page for the view's lifetime, kept showing the latest document and configuration.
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

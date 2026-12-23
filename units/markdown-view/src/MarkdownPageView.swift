// clear-implements: markdown-view#1.7
// clear-implements: markdown-view#1.8
// clear-implements: markdown-view#1.9
// clear-implements: markdown-view#1.10
// clear-implements: markdown-view#1.12
// clear-implements: markdown-view#2.4
import AppKit
import MarkdownViewContract
import SwiftUI
import WebKit

/// The detail pane's view: one page for the view's lifetime, kept showing the latest document and configuration.
/// Keeping the one page is what lets a new version of the shown document keep the reader's place, and the
/// configuration goes to the page before the document, so the page can tell a document from another opened folder,
/// and a new zoom applies without rendering again (markdown-view#2.4). The page hands itself to `onFinderReady` once
/// it shows its first document (markdown-view#6.10). The web view has no appearance of its own: it takes the
/// window's, which follows the app's Dark Mode setting, so the page follows light and dark (markdown-view#2.5). Over
/// it, the page's cover shows while another document takes long to show (markdown-view#1.12).
struct MarkdownPageView: NSViewRepresentable {
    let document: MarkdownDocument
    let configuration: MarkdownViewConfiguration

    func makeCoordinator() -> MarkdownPage {
        MarkdownPage(configuration: configuration)
    }

    func makeNSView(context: Context) -> NSView {
        context.coordinator.view
    }

    func updateNSView(_ view: NSView, context: Context) {
        context.coordinator.configuration = configuration
        context.coordinator.showIfChanged(document)
    }
}

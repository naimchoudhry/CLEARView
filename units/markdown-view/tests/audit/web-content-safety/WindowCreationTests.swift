import AppKit
import Testing
import WebKit
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("web-content-safety: windows and menus")
struct WindowCreationTests {
    /// A navigation action for a link with `target="_blank"`: no target frame.
    final class BlankAction: WKNavigationAction {
        let url: URL
        init(url: URL) { self.url = url; super.init() }
        override var request: URLRequest { URLRequest(url: url) }
        override var targetFrame: WKFrameInfo? { nil }
        override var navigationType: WKNavigationType { .linkActivated }
    }

    // clear-clause: web-content-safety#2.2
    // clear-needs: display
    @Test("web-content-safety#2.2: must not, the web view's UI delegate creates no web view for a new-window request", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func uiDelegateCreatesNothing() async {
        let rig = await PageRig.make()
        let web = rig.page.webView
        let windowsBefore = NSApplication.shared.windows.count
        guard let delegate = web.uiDelegate else {
            // Without a UI delegate WebKit opens nothing; that is the safe answer.
            #expect(NSApplication.shared.windows.count == windowsBefore, "clause 2.2: expected no new window")
            return
        }
        for text in ["https://example.com/", "clearview://project/x", "javascript:void(0)"] {
            let action = BlankAction(url: URL(string: text)!)
            let created = delegate.webView?(web, createWebViewWith: WKWebViewConfiguration(), for: action, windowFeatures: WKWindowFeatures())
            #expect(created == nil, "clause 2.2: expected no web view for a new-window request to \(text), got one")
        }
        #expect(NSApplication.shared.windows.count == windowsBefore, "clause 2.2: expected \(windowsBefore) windows, got \(NSApplication.shared.windows.count)")
    }

    // clear-clause: web-content-safety#2.4
    // clear-needs: app
    @Test("web-content-safety#2.4: the context menu offers no open, download or reload commands", .disabled("NOT RUN: needs app: right-click a link, an image and plain text in the pane; the menu may offer Copy Link and similar, but none of Open Link, Open Link in New Window, Download Linked File, Open Image in New Window, Download Image, Open Frame in New Window, Open Media in New Window, Download Media, Reload, Back, Forward"), .timeLimit(.minutes(1)))
    func contextMenuCommands() {}
}

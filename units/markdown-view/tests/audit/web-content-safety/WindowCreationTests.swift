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
        let windows = WindowWatch()
        guard let delegate = web.uiDelegate else {
            // Without a UI delegate WebKit opens nothing; that is the safe answer.
            #expect(windows.appeared.isEmpty, "clause 2.2: expected no new window, got \(windows.description)")
            return
        }
        for text in ["https://example.com/", "clearview://project/x", "javascript:void(0)"] {
            let action = BlankAction(url: URL(string: text)!)
            let created = delegate.webView?(web, createWebViewWith: WKWebViewConfiguration(), for: action, windowFeatures: WKWindowFeatures())
            #expect(created == nil, "clause 2.2: expected no web view for a new-window request to \(text), got one")
        }
        #expect(windows.appeared.isEmpty, "clause 2.2: expected no new window, got \(windows.description)")
    }

    // clear-clause: web-content-safety#2.4
    // clear-needs: display
    @Test("web-content-safety#2.4: the page's menu offers no command that opens, downloads or reloads, Search with Google among them", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func menuFiltered() async throws {
        // WebKit's identifiers for the commands 2.4 rules out. Search with Google opens the default browser.
        let forbidden = ["SearchWeb", "OpenLink", "OpenLinkInNewWindow", "DownloadLinkedFile", "OpenImageInNewWindow",
                         "DownloadImage", "OpenFrameInNewWindow", "OpenMediaInNewWindow", "DownloadMedia", "Reload",
                         "GoBack", "GoForward"].map { "WKMenuItemIdentifier" + $0 }
        let kept = ["Copy", "CopyLink", "LookUp"].map { "WKMenuItemIdentifier" + $0 }
        let rig = await PageRig.make()
        let web = rig.page.webView

        // The items that must stay sit between and around the others, so removing by position can't pass.
        let identifiers = [kept[0]] + forbidden.prefix(6) + [kept[1]] + forbidden.dropFirst(6) + [kept[2]]
        let menu = NSMenu()
        for identifier in identifiers {
            let item = NSMenuItem(title: identifier, action: nil, keyEquivalent: "")
            item.identifier = NSUserInterfaceItemIdentifier(identifier)
            menu.addItem(item)
        }
        let event = try #require(NSEvent.mouseEvent(with: .rightMouseDown, location: NSPoint(x: 10, y: 10), modifierFlags: [],
                                                    timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0,
                                                    context: nil, eventNumber: 0, clickCount: 1, pressure: 1),
                                 "clause 2.4: could not make a right-mouse-down event")
        // As AppKit does before showing a context menu.
        web.willOpenMenu(menu, with: event)

        let offered = menu.items.filter { !$0.isHidden }.compactMap { $0.identifier?.rawValue }
        let wrong = offered.filter { forbidden.contains($0) }
        #expect(wrong.isEmpty, "clause 2.4: expected no opening, downloading or reloading item in the menu, got \(wrong)")
        let missing = kept.filter { !offered.contains($0) }
        #expect(missing.isEmpty, "clause 2.4: expected the menu to keep \(kept), missing \(missing)")
    }

    // clear-clause: web-content-safety#2.4
    // clear-needs: app
    @Test("web-content-safety#2.4: the context menu offers no open, download or reload commands", .disabled("NOT RUN: needs app: Control-click a word of plain text (it is selected), then a link, then an image in the pane; each menu may offer Copy, Copy Link, Look Up and similar, but none of Search with Google, Open Link, Open Link in New Window, Download Linked File, Open Image in New Window, Download Image, Open Frame in New Window, Open Media in New Window, Download Media, Reload, Back, Forward"), .timeLimit(.minutes(1)))
    func contextMenuCommands() {}
}

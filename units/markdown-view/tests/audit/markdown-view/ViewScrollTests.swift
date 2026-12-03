import AppKit
import SwiftUI
import Testing
import WebKit
import Foundation
import MarkdownViewContract
import MarkdownView

/// Hosts `MarkdownViewUnit.makeView` in a window and reads the web view inside it.
@MainActor private final class ViewRig {
    let host: NSHostingView<AnyView>
    let window: NSWindow
    var web: WKWebView!

    init(_ doc: MarkdownDocument, _ cfg: MarkdownViewConfiguration) {
        host = NSHostingView(rootView: MarkdownViewUnit.makeView(document: doc, configuration: cfg))
        host.frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
        window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        host.layoutSubtreeIfNeeded()
    }

    func update(_ doc: MarkdownDocument, _ cfg: MarkdownViewConfiguration) {
        host.rootView = MarkdownViewUnit.makeView(document: doc, configuration: cfg)
        host.layoutSubtreeIfNeeded()
    }

    func js<T>(_ script: String, as: T.Type = T.self) async -> T? {
        guard let web else { return nil }
        return try? await web.evaluateJavaScript(script) as? T
    }

    /// Waits until `#document` holds `count` paragraphs (or, with nil, the text `heading` as its first child).
    func waitForContent(_ clause: String, paragraphs count: Int? = nil, heading: String? = nil) async -> Bool {
        await waitFor(clause, "the view to show the expected content", timeout: 15) {
            self.host.layoutSubtreeIfNeeded()
            if self.web == nil { self.web = ReadOnlyTests.findWebView(self.host) }
            if let count {
                return await self.js("document.querySelectorAll('#document > p').length", as: Int.self) == count
            }
            return await self.js("document.querySelector('#document > h1') ? document.querySelector('#document > h1').textContent : ''", as: String.self) == heading
        }
    }

    func scrollY() async -> Double { await js("window.scrollY", as: Double.self) ?? -1 }
}

@MainActor private func paragraphs(_ n: Int) -> String {
    (1...n).map { "Paragraph \($0)" }.joined(separator: "\n\n")
}

private func config(root: String?) -> MarkdownViewConfiguration {
    MarkdownViewConfiguration(root: root.map { URL(fileURLWithPath: $0, isDirectory: true) }, opener: nil, onOpenLocalFile: { _ in })
}

@Suite("markdown-view: scrolling on update through the view")
@MainActor struct ViewScrollTests {
    private func start(root: String?) async throws -> ViewRig? {
        let cfg = config(root: root)
        let rig = ViewRig(MarkdownDocument(text: paragraphs(200), relativePath: "docs/a.md"), cfg)
        defer { }
        guard await rig.waitForContent("1.8/1.9", paragraphs: 200) else { rig.window.close(); return nil }
        _ = await rig.js("window.scrollTo(0, 2000); 0", as: Int.self)
        await pause(150)
        let before = await rig.scrollY()
        if !(before > 0) {
            rig.window.close()
            Issue.record("instrument fault: scrolling a 200-paragraph document through the view did not move window.scrollY (got \(before))")
            return nil
        }
        return rig
    }

    // clear-clause: markdown-view#1.9
    // clear-needs: display
    @Test("markdown-view#1.9: through the view, same path and root with other text keeps the scroll position", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func viewKeepsPlace() async throws {
        guard let rig = try await start(root: nil) else { return }
        defer { rig.window.close() }
        let before = await rig.scrollY()
        rig.update(MarkdownDocument(text: paragraphs(201), relativePath: "docs/a.md"), config(root: nil))
        guard await rig.waitForContent("1.9", paragraphs: 201) else { return }
        await pause(300)
        let after = await rig.scrollY()
        #expect(after == before, "clause 1.9: expected window.scrollY \(before) after updating the view with 201 paragraphs at the same path, got \(after)")
    }

    // clear-clause: markdown-view#1.8
    // clear-needs: display
    @Test("markdown-view#1.8: through the view, another path scrolls to the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func viewAnotherPath() async throws {
        guard let rig = try await start(root: nil) else { return }
        defer { rig.window.close() }
        let before = await rig.scrollY()
        rig.update(MarkdownDocument(text: "# Next", relativePath: "docs/b.md"), config(root: nil))
        guard await rig.waitForContent("1.8", heading: "Next") else { return }
        await pause(300)
        let after = await rig.scrollY()
        #expect(after == 0, "clause 1.8: expected window.scrollY 0 after updating the view to another path (was \(before)), got \(after)")
    }

    // clear-clause: markdown-view#1.8
    // clear-needs: display
    @Test("markdown-view#1.8: through the view, another root with the same path and text scrolls to the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func viewAnotherRoot() async throws {
        guard let rig = try await start(root: "/tmp/P") else { return }
        defer { rig.window.close() }
        let before = await rig.scrollY()
        // Marker on the first paragraph: it only disappears if the content was replaced.
        _ = await rig.js("document.querySelector('#document > p').dataset.cvMarker = '1'; 0", as: Int.self)
        rig.update(MarkdownDocument(text: paragraphs(200), relativePath: "docs/a.md"), config(root: "/tmp/Q"))
        let replaced = await waitFor("1.8", "the content to be replaced after the root changed (marker gone)", timeout: 10) {
            await rig.js("document.querySelector('#document > p') ? (document.querySelector('#document > p').dataset.cvMarker || '') : 'none'", as: String.self) == ""
        }
        guard replaced else { return }
        await pause(300)
        let n = await rig.js("document.querySelectorAll('#document > p').length", as: Int.self) ?? -1
        let after = await rig.scrollY()
        #expect(n == 200, "clause 1.8: expected 200 paragraphs in #document, got \(n)")
        #expect(after == 0, "clause 1.8: expected window.scrollY 0 after updating the view to another root (was \(before)), got \(after)")
    }
}

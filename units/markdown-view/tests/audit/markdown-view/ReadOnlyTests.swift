import AppKit
import SwiftUI
import Testing
import WebKit
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: read-only content and updates")
struct ReadOnlyTests {
    // clear-clause: markdown-view#1.2
    // clear-needs: display
    @Test("markdown-view#1.2: raw HTML checkboxes are disabled and keep their state", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func rawCheckboxes() async throws {
        let rig = await PageRig.make()
        await rig.show("<div><input type=\"checkbox\" checked> <input type=\"checkbox\"></div>")
        let boxes = try await rig.value("return [...document.querySelectorAll('#document input[type=checkbox]')].map(c => [c.disabled, c.checked])", as: [[Bool]].self)
        #expect(boxes == [[true, true], [true, false]], "clause 1.2: expected [[disabled,checked]] = [[true,true],[true,false]] for raw checkboxes, got \(boxes)")
    }

    // clear-clause: markdown-view#1.3
    // clear-needs: display
    @Test("markdown-view#1.3: select all selects the document's text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func selectAll() async throws {
        let rig = await PageRig.make()
        await rig.show("Some *text*.")
        let selected = try await rig.value("""
            const r = document.createRange(); r.selectNodeContents(document.getElementById('document'));
            const s = getSelection(); s.removeAllRanges(); s.addRange(r); return s.toString();
            """, as: String.self)
        #expect(selected == "Some text.", "clause 1.3: expected the selection text \"Some text.\", got \(selected.debugDescription)")
        let select = try await rig.value("const s = getComputedStyle(document.getElementById('document')); return [String(s.userSelect ?? ''), String(s.webkitUserSelect ?? '')]", as: [String].self)
        #expect(!select.contains("none"), "clause 1.3: expected #document not to have user-select none, got \(select)")
    }

    // clear-clause: markdown-view#1.3
    // clear-needs: display
    @Test("markdown-view#1.3: raw form controls are shown disabled", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func rawControls() async throws {
        let rig = await PageRig.make()
        await rig.show("<div><input type=\"text\" value=\"a\"><textarea>b</textarea><select><option>c</option></select> <button>d</button></div>")
        let controls = try await rig.value("return [...document.querySelectorAll('#document input, #document textarea, #document select, #document button')].map(c => [c.tagName, String(c.disabled)])", as: [[String]].self)
        let tags = controls.map { $0[0] }
        #expect(tags == ["INPUT", "TEXTAREA", "SELECT", "BUTTON"] || Set(tags) == ["INPUT", "TEXTAREA", "SELECT", "BUTTON"], "instrument fault / clause 1.3: expected the four controls to be present, got \(tags)")
        #expect(controls.allSatisfy { $0[1] == "true" }, "clause 1.3: expected every control disabled, got \(controls)")
    }

    // clear-clause: markdown-view#1.6
    // clear-needs: display
    @Test("markdown-view#1.6: a converter failure shows the text as plain text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func converterFailure() async throws {
        let rig = await PageRig.make()
        await rig.show("previous document")
        let kind = try await rig.value("return typeof Markdown === 'object' || typeof Markdown === 'function' ? typeof Markdown.toHTML : 'no Markdown global'", as: String.self)
        try #require(kind == "function", "instrument fault: expected the page-world global Markdown.toHTML to be a function, got \(kind)")
        await rig.show("# Title")
        let h1 = try await rig.value("return document.querySelectorAll('#document h1').length", as: Int.self)
        try #require(h1 == 1, "instrument fault: expected the unbroken converter to give an h1 for \"# Title\", got \(h1)")
        await rig.run("Markdown.toHTML = function () { throw new Error('converter failure'); };")
        await rig.show("# Title")
        let nodes = try await rig.value("return [...document.getElementById('document').childNodes].map(n => [String(n.nodeType), n.textContent])", as: [[String]].self)
        #expect(nodes == [["3", "# Title"]], "clause 1.6: expected one text node \"# Title\" after a converter failure, got \(nodes)")
        await rig.show("previous document")
        await rig.show("# Title")
        let again = await rig.documentText()
        #expect(again == "# Title", "clause 1.6: expected the failed document's text, not the previous document, got \(again.debugDescription)")
    }

    @MainActor static func findWebView(_ v: NSView) -> WKWebView? {
        if let w = v as? WKWebView { return w }
        for s in v.subviews { if let w = findWebView(s) { return w } }
        return nil
    }

    // clear-clause: markdown-view#1.7
    // clear-needs: display
    @Test("markdown-view#1.7: updating the view with the same document keeps the page and scroll position", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func sameDocumentUpdate() async throws {
        let long = (1...200).map { "Paragraph \($0)" }.joined(separator: "\n\n")
        let cfg = MarkdownViewConfiguration(root: nil, opener: nil, onOpenLocalFile: { _ in })
        let doc = MarkdownDocument(text: long, relativePath: "docs/a.md")
        let host = NSHostingView(rootView: MarkdownViewUnit.makeView(document: doc, configuration: cfg))
        host.frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
        let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.close() }
        host.layoutSubtreeIfNeeded()

        var web: WKWebView?
        let shown = await waitFor("1.7", "the view's web view to show the document", timeout: 15) {
            host.layoutSubtreeIfNeeded()
            web = Self.findWebView(host)
            guard let web else { return false }
            let n = try? await web.evaluateJavaScript("document.getElementById('document') ? document.getElementById('document').childNodes.length : 0") as? Int
            return (n ?? 0) > 0
        }
        guard shown, let web else { return }
        func scrollY() async -> Double { (try? await web.evaluateJavaScript("window.scrollY") as? Double) ?? -1 }
        _ = try? await web.evaluateJavaScript("window.scrollTo(0, 2000); document.getElementById('document').firstElementChild.dataset.cvMarker = '1'; 0")
        await pause(150)
        let before = await scrollY()
        try #require(before > 0, "instrument fault: scrolling did not move window.scrollY (got \(before))")

        host.rootView = MarkdownViewUnit.makeView(document: MarkdownDocument(text: long, relativePath: "docs/a.md"), configuration: cfg)
        host.layoutSubtreeIfNeeded()
        await pause(800)
        let after = await scrollY()
        let marker = (try? await web.evaluateJavaScript("document.getElementById('document').firstElementChild.dataset.cvMarker") as? String) ?? "gone"
        #expect(after == before, "clause 1.7: expected window.scrollY \(before) after updating with the same document, got \(after)")
        #expect(marker == "1", "clause 1.7: expected the content not to be rendered again (marker kept), got \(marker)")

        // Control: a document at another path does render and scroll to the top (1.8), so the update path above was live.
        host.rootView = MarkdownViewUnit.makeView(document: MarkdownDocument(text: "# Changed", relativePath: "docs/b.md"), configuration: cfg)
        host.layoutSubtreeIfNeeded()
        let changed = await waitFor("1.7", "the changed document to show (control)", timeout: 10) {
            ((try? await web.evaluateJavaScript("document.getElementById('document').textContent") as? String) ?? "").contains("Changed")
        }
        if changed {
            let y = await scrollY()
            #expect(y == 0, "clause 1.8/1.7: expected scroll back to the top for a document at another path, got \(y)")
        }
    }
}

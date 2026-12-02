import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: image sources")
struct ImageSourceTests {
    // clear-clause: markdown-view#3.1
    // clear-needs: display
    @Test("markdown-view#3.1: a root-relative address starts at the opened folder", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func rootRelative() async {
        let t = TempFolder(); defer { t.remove() }
        t.write(PNGFixtures.b, to: "P/img/a.png")
        t.folder("P/docs")
        let rig = await PageRig.make(root: t.url.appendingPathComponent("P"))
        await rig.show("![a](/img/a.png)", at: "docs/guide.md")
        let s = await rig.imageState("3.1")
        #expect(s?.complete == true && (s?.w ?? 0) == 5, "clause 3.1: expected /img/a.png to load (width 5), got \(String(describing: s))")
    }

    // clear-clause: markdown-view#3.2
    // clear-needs: display, network
    @Test("markdown-view#3.2: must not, an http image does not load and the rest of the document shows", .enabled(if: AuditEnvironment.provides("display") && AuditEnvironment.provides("network")), .timeLimit(.minutes(1)))
    func httpImage() async {
        let rig = await PageRig.make()
        await rig.show("before\n\n![b](http://www.apple.com/favicon.ico)\n\nafter")
        let s = await rig.imageState("3.2", timeout: 30)
        #expect(s?.complete == true && (s?.w ?? -1) == 0, "clause 3.2: expected the http image not to load (width 0), got \(String(describing: s))")
        let text = await rig.documentText()
        #expect(text.contains("before") && text.contains("after"), "clause 3.2: expected the rest of the document to show, got \(text.debugDescription)")
    }

    // clear-clause: markdown-view#3.3
    // clear-needs: display
    @Test("markdown-view#3.3: an inline data: image shows", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func dataImage() async {
        let rig = await PageRig.make()
        await rig.show("![d](data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==)")
        let s = await rig.imageState("3.3")
        #expect(s?.complete == true && (s?.w ?? 0) == 1, "clause 3.3: expected the data image loaded with natural width 1, got \(String(describing: s))")
    }
}

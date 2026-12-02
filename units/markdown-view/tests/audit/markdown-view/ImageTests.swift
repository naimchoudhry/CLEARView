import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: images")
struct ImageTests {
    static func tree() -> TempFolder {
        let t = TempFolder()
        t.write(PNGFixtures.a, to: "P/docs/img/a.png")
        t.write(PNGFixtures.a, to: "P/docs/sub dir/a.png")
        t.write(PNGFixtures.b, to: "P/img/a.png")
        t.write(PNGFixtures.b, to: "outside.png")
        return t
    }

    // clear-clause: markdown-view#3.1
    // clear-needs: display
    @Test("markdown-view#3.1: relative image loads from the document's folder", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func relativeImage() async throws {
        let t = Self.tree(); defer { t.remove() }
        let rig = await PageRig.make(root: t.url.appendingPathComponent("P"))
        await rig.show("![a](img/a.png)", at: "docs/guide.md")
        let s = await rig.imageState("3.1")
        #expect(s?.complete == true && (s?.w ?? 0) == 3, "clause 3.1: expected image loaded with natural width 3, got \(String(describing: s))")
    }

    // clear-clause: markdown-view#3.1
    // clear-needs: display
    @Test("markdown-view#3.1: addresses with spaces load", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func spaces() async throws {
        let t = Self.tree(); defer { t.remove() }
        let rig = await PageRig.make(root: t.url.appendingPathComponent("P"))
        for text in ["![a](sub%20dir/a.png)", "![a](<sub dir/a.png>)"] {
            await rig.show(text, at: "docs/guide.md")
            let s = await rig.imageState("3.1")
            #expect(s?.complete == true && (s?.w ?? 0) == 3, "clause 3.1: expected image for \(text) loaded with width 3, got \(String(describing: s))")
        }
    }

    // clear-clause: markdown-view#3.1
    // clear-needs: display
    @Test("markdown-view#3.1: a missing image fails and the rest of the document shows", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func missing() async throws {
        let t = Self.tree(); defer { t.remove() }
        let rig = await PageRig.make(root: t.url.appendingPathComponent("P"))
        await rig.show("before\n\n![a](missing.png)\n\nafter", at: "docs/guide.md")
        let s = await rig.imageState("3.1")
        #expect(s?.complete == true && (s?.w ?? -1) == 0, "clause 3.1: expected image not loaded (width 0), got \(String(describing: s))")
        let text = await rig.documentText()
        #expect(text.contains("before") && text.contains("after"), "clause 3.1: expected the document text to show around the broken image, got \(text.debugDescription)")
    }

    // clear-clause: markdown-view#3.1
    // clear-needs: display
    @Test("markdown-view#3.1: the opened folder is the top, a path cannot climb above it", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func climbing() async throws {
        let t = Self.tree(); defer { t.remove() }
        let rig = await PageRig.make(root: t.url.appendingPathComponent("P"))
        await rig.show("![a](../../img/a.png)", at: "docs/guide.md")
        let s = await rig.imageState("3.1")
        #expect(s?.complete == true && (s?.w ?? 0) == 5, "clause 3.1: expected ../../img/a.png to load /img/a.png (width 5), got \(String(describing: s))")
        for href in ["../../../outside.png", "../../outside.png", "../outside.png", "../../../../outside.png"] {
            await rig.show("![o](\(href))", at: "docs/guide.md")
            let o = await rig.imageState("3.1")
            #expect(o?.complete == true && (o?.w ?? -1) == 0, "clause 3.1: expected \(href) not to load the file above the opened folder, got \(String(describing: o))")
        }
    }

    // clear-clause: markdown-view#3.2
    // clear-needs: display, network
    @Test("markdown-view#3.2: https image loads from the web", .enabled(if: AuditEnvironment.provides("display") && AuditEnvironment.provides("network")), .timeLimit(.minutes(1)))
    func webImage() async throws {
        let rig = await PageRig.make()
        await rig.show("![b](https://www.apple.com/favicon.ico)")
        let s = await rig.imageState("3.2", timeout: 30)
        #expect(s?.complete == true && (s?.w ?? 0) > 0, "clause 3.2: expected the web image loaded with width above 0, got \(String(describing: s))")
    }
}

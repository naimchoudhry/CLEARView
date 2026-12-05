import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: reading only")
struct ReadingOnlyTests {
    /// /tmp/P-like folder: the Example's items, plus another listed document, an empty folder and a file with unusual permissions.
    static func tree() -> TempFolder {
        let t = TempFolder()
        t.write(Data("![a](img/a.png)".utf8), to: "P/docs/guide.md")
        t.write(PNGFixtures.a, to: "P/docs/img/a.png")
        t.write(Data("# Other\n".utf8), to: "P/docs/other.md")
        t.write(PNGFixtures.b, to: "P/top.png")
        t.write(Data("outside".utf8), to: "outside.txt")
        t.folder("P/empty")
        t.stamp("P/docs/guide.md", mode: 0o644)
        t.stamp("P/docs/img/a.png", mode: 0o644)
        t.stamp("P/docs/other.md", mode: 0o640)
        t.stamp("P/top.png", mode: 0o600)
        t.stamp("P/docs/img", mode: 0o755)
        t.stamp("P/docs", mode: 0o755)
        t.stamp("P/empty", mode: 0o750)
        t.stamp("P", mode: 0o755)
        return t
    }

    // clear-clause: markdown-view#5.1
    // clear-needs: display
    @Test("markdown-view#5.1: showing a document and loading its image leaves the folder as it was", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func exampleFolderUnchanged() async throws {
        let t = Self.tree(); defer { t.remove() }
        let root = t.url.appendingPathComponent("P")
        let before = FolderSnapshot(of: root)
        #expect(before.items.count >= 7 && before.items["."]?.kind == FileAttributeType.typeDirectory.rawValue, "clause 5.1: instrument fault: expected the snapshot to list the folder's items, got \(before.items.keys.sorted())")
        let rig = await PageRig.make(root: root)
        await rig.show("![a](img/a.png)", at: "docs/guide.md")
        let s = await rig.imageState("5.1")
        #expect(s?.complete == true && (s?.w ?? 0) == 3, "clause 5.1: instrument fault: expected the image loaded (width 3) before comparing, got \(String(describing: s))")
        await pause(300)
        let after = FolderSnapshot(of: root)
        let diff = after.differences(from: before)
        #expect(diff.isEmpty, "clause 5.1: expected the folder as it was (same items, sizes, contents, dates, permissions), got differences \(diff)")
    }

    // clear-clause: markdown-view#5.1
    // clear-needs: display
    @Test("markdown-view#5.1: missing files, paths above the folder and a followed link create, change, move or delete nothing", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func mustNotChange() async throws {
        let t = Self.tree(); defer { t.remove() }
        let root = t.url.appendingPathComponent("P")
        let before = FolderSnapshot(of: root)
        let rig = await PageRig.make(root: root)
        let text = "![a](img/a.png)\n\n![m](missing.png)\n\n![n](nosuch/dir/x.png)\n\n![c](../../../outside.txt)\n\n![d](../../../../../../etc/hosts)\n\n![e](img/)\n\n![r](/top.png)\n\n[other](other.md) [up](../../outside.txt) [dir](img/)" + PageRig.sentinelMarkdown
        await rig.show(text, at: "docs/guide.md")
        for i in 0..<7 {
            let s = await rig.imageState("5.1", index: i)
            #expect(s?.complete == true, "clause 5.1: expected image \(i) to finish (load or fail), got \(String(describing: s))")
        }
        let first = await rig.imageState("5.1", index: 0)
        #expect(first?.w == 3, "clause 5.1: instrument fault: expected the real image loaded (width 3), got \(String(describing: first))")
        // Follow the link to another listed file, then the links that lead nowhere.
        await rig.click("#document a", index: 0)
        _ = await waitFor("5.1", "onOpenLocalFile to receive docs/other.md") { rig.local.paths.count >= 1 }
        await rig.click("#document a", index: 1)
        await rig.click("#document a", index: 2)
        await rig.settle("5.1")
        #expect(rig.local.paths.first == "docs/other.md", "clause 5.1: instrument fault: expected the link to docs/other.md reported first, got \(rig.local.paths)")
        let after = FolderSnapshot(of: root)
        let diff = after.differences(from: before)
        #expect(diff.isEmpty, "clause 5.1: expected the folder as it was, got differences \(diff)")
        let outside = FileManager.default.contents(atPath: t.url.appendingPathComponent("outside.txt").path)
        #expect(outside == Data("outside".utf8), "clause 5.1: expected the file above the opened folder untouched, got \(String(describing: outside))")
        let listing = (try? FileManager.default.contentsOfDirectory(atPath: t.url.path).sorted()) ?? []
        #expect(listing == ["P", "outside.txt"], "clause 5.1: expected nothing created beside the opened folder, got \(listing)")
    }
}

import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: link clicks")
struct LinkClickTests {
    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: clicking an external link hands it to the opener once", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func externalClick() async {
        let rig = await PageRig.make()
        await rig.show("[docs](https://example.com/docs)" + PageRig.sentinelMarkdown, at: "docs/guide.md")
        await rig.click("#document a", index: 0)
        _ = await waitFor("4.3", "the opener to receive https://example.com/docs") { rig.openedWithoutSentinel.count >= 1 }
        await rig.settle("4.3")
        #expect(rig.openedWithoutSentinel == [URL(string: "https://example.com/docs")!], "clause 4.3: expected the opener to receive https://example.com/docs once, got \(rig.openedWithoutSentinel)")
        #expect(rig.local.paths.isEmpty, "clause 4.3: expected onOpenLocalFile to receive nothing, got \(rig.local.paths)")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 4.3: expected the page not to navigate, location is \(location)")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: clicking a local link reports the path once", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func localClick() async {
        let rig = await PageRig.make()
        await rig.show("[r](../clear/rules.md)" + PageRig.sentinelMarkdown, at: "docs/guide.md")
        await rig.click("#document a", index: 0)
        _ = await waitFor("4.3", "onOpenLocalFile to receive clear/rules.md") { rig.local.paths.count >= 1 }
        await rig.settle("4.3")
        #expect(rig.local.paths == ["clear/rules.md"], "clause 4.3: expected onOpenLocalFile to receive clear/rules.md once, got \(rig.local.paths)")
        #expect(rig.openedWithoutSentinel.isEmpty, "clause 4.3: expected the opener to receive nothing, got \(rig.openedWithoutSentinel)")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 4.3: expected the page not to navigate, location is \(location)")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: example: clicking a link to an id the document doesn't hold does nothing", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func fragmentWithoutElementClick() async {
        let rig = await PageRig.make()
        await rig.show("[i](#intro)" + PageRig.sentinelMarkdown, at: "a.md")
        await rig.click("#document a", index: 0)
        await rig.settle("4.3")
        #expect(rig.openedWithoutSentinel.isEmpty, "clause 4.3: expected the opener to receive nothing, got \(rig.openedWithoutSentinel)")
        #expect(rig.local.paths.isEmpty, "clause 4.3: expected onOpenLocalFile to receive nothing, got \(rig.local.paths)")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 4.3: expected the page not to navigate, location is \(location)")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: each click acts once, links in a mail and escaped path", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func oncePerClick() async {
        let rig = await PageRig.make()
        await rig.show("[m](mailto:me@example.com) [p](sub%20dir/x.md?raw=1#top) [i](../../x.md)" + PageRig.sentinelMarkdown, at: "docs/guide.md")
        await rig.click("#document a", index: 0)
        await rig.click("#document a", index: 0)
        await rig.click("#document a", index: 1)
        await rig.click("#document a", index: 2)
        await rig.settle("4.3")
        let mail = URL(string: "mailto:me@example.com")!
        #expect(rig.openedWithoutSentinel == [mail, mail], "clause 4.3: expected two clicks on the mail link to give two opener calls, got \(rig.openedWithoutSentinel)")
        #expect(rig.local.paths == ["docs/sub dir/x.md"], "clause 4.3: expected onOpenLocalFile to receive docs/sub dir/x.md once, got \(rig.local.paths)")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: app
    @Test("markdown-view#4.3: with no opener an external address opens with the system", .disabled("NOT RUN: needs app: with a page made without an opener, click an https link and check the default browser opens the address (and that nothing else opens)"), .timeLimit(.minutes(1)))
    func systemOpener() {}
}

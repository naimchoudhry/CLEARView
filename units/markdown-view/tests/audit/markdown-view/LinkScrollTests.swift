import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

// markdown-view#4.3: a link to an element of the document scrolls the page to it. The page is a web view of 1200 x 600
// points, as the clause's examples say.

nonisolated struct ScrollFacts: Decodable {
    let scrollY: Double
    let maxScroll: Double
    let innerHeight: Double
    /// The element's top, relative to the view's top, or nil when there is no such element.
    let top: Double?
    /// The element's top in the document (its distance from the page's top), or nil.
    let documentTop: Double?
}

private func paragraphs(_ count: Int) -> String {
    (1...count).map { "Paragraph \($0)" }.joined(separator: "\n\n")
}

@MainActor
private func rig(height: Double = 600) async -> PageRig {
    let rig = await PageRig.make()
    rig.page.webView.frame = CGRect(x: 0, y: 0, width: 1200, height: height)
    return rig
}

@MainActor
private func facts(_ rig: PageRig, selector: String) async -> ScrollFacts? {
    let body = """
    const e = document.querySelector(\(PageRig.literal(selector)));
    const r = e ? e.getBoundingClientRect() : null;
    return {scrollY: window.scrollY, maxScroll: Math.max(0, document.documentElement.scrollHeight - window.innerHeight),
            innerHeight: window.innerHeight, top: r ? r.top : null, documentTop: r ? r.top + window.scrollY : null};
    """
    return try? await rig.value(body, as: ScrollFacts.self)
}

/// A reference measured first: scrolling the shown document by script moves `window.scrollY`, then goes back to the top.
@MainActor
private func scrollingWorks(_ rig: PageRig, clause: String) async -> Bool {
    await rig.run("window.scrollTo(0, 1000);")
    let moved = await rig.settledScrollY()
    await rig.run("window.scrollTo(0, 0);")
    let back = await rig.settledScrollY()
    #expect(moved > 0 && back == 0, "instrument fault (clause \(clause)): scrolling by script gave window.scrollY \(moved), then \(back) after scrolling back; expected a positive value, then 0")
    return moved > 0 && back == 0
}

@MainActor
private func nothingReceived(_ rig: PageRig, clause: String, _ what: String) async {
    await rig.settle(clause)
    #expect(rig.openedWithoutSentinel.isEmpty, "clause \(clause): \(what): expected the opener to receive nothing, got \(rig.openedWithoutSentinel)")
    #expect(rig.local.paths.isEmpty, "clause \(clause): \(what): expected onOpenLocalFile to receive nothing, got \(rig.local.paths)")
    let location = await rig.location()
    #expect(location == "clearview://project/", "clause \(clause): \(what): expected the page not to navigate, location is \(location)")
}

@Suite("markdown-view: links within the document")
struct LinkScrollTests {
    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: example: a link to #usage, with 200 paragraphs, the heading, then 200 more, scrolls the h2's top to the top of the view, and neither the opener nor onOpenLocalFile receives anything",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func scrollsToHeading() async {
        let rig = await rig()
        await rig.show("[u](#usage)\n\n\(paragraphs(200))\n\n## Usage\n\n\(paragraphs(200))" + PageRig.sentinelMarkdown, at: "a.md")
        guard await scrollingWorks(rig, clause: "4.3") else { return }
        await rig.click("#document a", index: 0)
        _ = await waitFor("4.3", "the page to scroll after clicking [u](#usage)") { (await facts(rig, selector: "#document h2")?.scrollY ?? 0) > 0 }
        _ = await rig.settledScrollY()
        let f = await facts(rig, selector: "#document h2")
        #expect(f?.top.map { abs($0) <= 1 } == true, "clause 4.3: expected the h2's top at the top of the view (0), got \(String(describing: f?.top)), window.scrollY \(String(describing: f?.scrollY))")
        await nothingReceived(rig, clause: "4.3", "a link to #usage")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: example: a link to the last heading of the document scrolls the page as far as it reaches, to its end",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func scrollsToEnd() async {
        let rig = await rig()
        await rig.show("[e](#end)\n\n\(paragraphs(200))\n\n## End" + PageRig.sentinelMarkdown.replacingOccurrences(of: "\n\n[sentinel](https://sentinel.invalid/)", with: ""), at: "a.md")
        guard await scrollingWorks(rig, clause: "4.3") else { return }
        await rig.click("#document a", index: 0)
        _ = await waitFor("4.3", "the page to scroll after clicking [e](#end)") { (await facts(rig, selector: "#document h2")?.scrollY ?? 0) > 0 }
        let y = await rig.settledScrollY()
        let f = await facts(rig, selector: "#document h2")
        #expect(f.map { abs(y - $0.maxScroll) <= 1 } == true, "clause 4.3: expected window.scrollY at the end of the page (\(String(describing: f?.maxScroll))), got \(y)")
        #expect(rig.openedWithoutSentinel.isEmpty && rig.local.paths.isEmpty, "clause 4.3: expected nothing received, got \(rig.openedWithoutSentinel), \(rig.local.paths)")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: a link to an id that two elements hold, one the document gave and one 4.4 made, reaches the first in the document",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func firstElementWithTheID() async {
        let rig = await rig()
        await rig.show("[o](#options)\n\n\(paragraphs(100))\n\n<h2 id=\"options\">Given</h2>\n\n\(paragraphs(200))\n\n## Options\n\n\(paragraphs(200))", at: "a.md")
        guard await scrollingWorks(rig, clause: "4.3") else { return }
        await rig.click("#document a", index: 0)
        _ = await waitFor("4.3", "the page to scroll after clicking [o](#options)") { (await facts(rig, selector: "#document h2")?.scrollY ?? 0) > 0 }
        _ = await rig.settledScrollY()
        let f = await facts(rig, selector: "#document h2")
        #expect(f?.top.map { abs($0) <= 1 } == true, "clause 4.3: expected the first element with the id (the h2 \"Given\") at the top of the view (0), got \(String(describing: f?.top))")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: example: a percent-encoded address names the heading with the decoded id", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func percentDecoded() async {
        let rig = await rig()
        await rig.show("[c](#caf%C3%A9)\n\n\(paragraphs(200))\n\n## Café\n\n\(paragraphs(200))" + PageRig.sentinelMarkdown, at: "a.md")
        guard await scrollingWorks(rig, clause: "4.3") else { return }
        await rig.click("#document a", index: 0)
        _ = await waitFor("4.3", "the page to scroll after clicking [c](#caf%C3%A9)") { (await facts(rig, selector: "#document h2")?.scrollY ?? 0) > 0 }
        _ = await rig.settledScrollY()
        let f = await facts(rig, selector: "#document h2")
        #expect(f?.top.map { abs($0) <= 1 } == true, "clause 4.3: expected the Café heading's top at the top of the view (0), got \(String(describing: f?.top))")
        await nothingReceived(rig, clause: "4.3", "a link to #caf%C3%A9")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: a link to the id of any element inside the content, not only a heading, scrolls to it",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func scrollsToAnyElement() async {
        let rig = await rig()
        await rig.show("[t](#target)\n\n\(paragraphs(200))\n\n<p id=\"target\">The target</p>\n\n\(paragraphs(200))" + PageRig.sentinelMarkdown, at: "a.md")
        guard await scrollingWorks(rig, clause: "4.3") else { return }
        await rig.click("#document a", index: 0)
        _ = await waitFor("4.3", "the page to scroll after clicking [t](#target)") { (await facts(rig, selector: "#target")?.scrollY ?? 0) > 0 }
        _ = await rig.settledScrollY()
        let f = await facts(rig, selector: "#target")
        #expect(f?.top.map { abs($0) <= 1 } == true, "clause 4.3: expected the element #target at the top of the view (0), got \(String(describing: f?.top))")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: example and must not: a link to an id the document doesn't hold, or to #document, doesn't scroll and nothing receives anything",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func noScrollWithoutElement() async {
        let rig = await rig()
        await rig.show("[i](#intro) [d](#document)\n\n\(paragraphs(200))" + PageRig.sentinelMarkdown, at: "a.md")
        guard await scrollingWorks(rig, clause: "4.3") else { return }
        await rig.run("window.scrollTo(0, 700);")
        let before = await rig.settledScrollY()
        #expect(before > 0, "instrument fault (clause 4.3): expected the page scrolled to 700, got \(before)")
        await rig.click("#document a", index: 0)
        await rig.click("#document a", index: 1)
        await nothingReceived(rig, clause: "4.3", "links to #intro and #document")
        let after = await rig.settledScrollY()
        #expect(after == before, "clause 4.3: expected the page not to scroll for #intro and #document (was \(before)), got \(after)")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: a link that isn't to an element of the document leaves the page where it is: an external, a local and an ignored address do not scroll",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func otherLinksDoNotScroll() async {
        let rig = await rig()
        await rig.show("[e](https://example.com/x) [l](other.md#usage) [m](../../x.md)\n\n\(paragraphs(200))\n\n## Usage" + PageRig.sentinelMarkdown, at: "docs/a.md")
        guard await scrollingWorks(rig, clause: "4.3") else { return }
        await rig.click("#document a", index: 0)
        await rig.click("#document a", index: 1)
        await rig.click("#document a", index: 2)
        await rig.settle("4.3")
        let y = await rig.settledScrollY()
        #expect(y == 0, "clause 4.3: expected links that leave the document not to scroll it, got window.scrollY \(y)")
        #expect(rig.openedWithoutSentinel == [URL(string: "https://example.com/x")!], "clause 4.3: expected the opener to receive https://example.com/x once, got \(rig.openedWithoutSentinel)")
        #expect(rig.local.paths == ["docs/other.md"], "clause 4.3: expected onOpenLocalFile to receive docs/other.md once, got \(rig.local.paths)")
    }

    // clear-clause: markdown-view#4.3
    // clear-needs: display
    @Test("markdown-view#4.3: fuzz: clicking links to random fragments never navigates the page or reaches the opener and onOpenLocalFile",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func fragmentFuzz() async {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let pool = ["", "#", "%", "%zz", "%FF", "a b", "intro", "Intro", "usage", "caf%C3%A9", "café", "document", "%64ocument", "é", "😀", "x%00y", "..", "/", "?q=1", "a#b", String(repeating: "z", count: 300)]
        let rig = await rig()
        var links: [String] = []
        for _ in 0..<100 { links.append("#" + pool.randomElement(using: &rng)!) }
        let markdown = links.enumerated().map { "<a href=\"\($0.element.replacingOccurrences(of: "\"", with: "&quot;"))\">link\($0.offset)</a>" }.joined(separator: "\n") + "\n\n## Usage\n\n## Café\n\n\(paragraphs(40))" + PageRig.sentinelMarkdown
        await rig.show(markdown, at: "a.md")
        for index in links.indices { await rig.click("#document a", index: index) }
        await rig.settle("4.3")
        #expect(rig.openedWithoutSentinel.isEmpty, "clause 4.3: CLEAR_SEED=\(seed): expected the opener to receive nothing, got \(rig.openedWithoutSentinel)")
        #expect(rig.local.paths.isEmpty, "clause 4.3: CLEAR_SEED=\(seed): expected onOpenLocalFile to receive nothing, got \(rig.local.paths)")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 4.3: CLEAR_SEED=\(seed): expected the page not to navigate, location is \(location)")
    }
}

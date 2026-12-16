import AppKit
import Foundation
import Testing
import MarkdownViewContract
import MarkdownView

// markdown-view#6.12: the colours of 6.9 are painted behind every match, wherever the text lies. These tests read
// pixels of a picture of the page (PaintSupport.swift); `CSS.highlights` is not evidence for them.

/// Random Markdown and HTML in which the word "cat" lies in, above, beside or below nested blocks.
nonisolated enum PaintGenerator {
    static let nests = [
        "- cat\n  - a", "1. cat\n   - a", "- **b** cat\n  - a\n  - b", "- [ ] cat\n  - a", "- [x] cat\n  - a", "- cat\n  > a",
        "- a\n  - cat\n    - b", "- a\n  - b\n    - cat", "<div>cat<div>a</div></div>", "<ul><li>cat<ul><li>a</li></ul></li></ul>",
        "- *i* cat `x`\n  - a\n- cat\n  - b", "cat", "# cat", "> cat\n> - a", "- cat\n\n  - a", "<div><span>cat</span> tail<div>a</div></div>",
        "| a | b |\n|---|---|\n| cat | b |", "- a\n  ```\n  cat\n  ```", "- a\n  - b\n  cat\n  - c", "1. a\n   1. cat\n      - [ ] cat\n        - z",
        "<blockquote>cat<ul><li>a</li></ul></blockquote>", "<div>x<div>y</div>cat<div>z</div>cat</div>", "* cat\n  * a\n    * cat",
    ]

    /// `count` nests, each its own list or block, with a paragraph between them.
    static func document(_ rng: inout SplitMix64, count: Int) -> (text: String, nests: Int) {
        let parts = (0..<count).map { _ in nests.randomElement(using: &rng)! }
        return (parts.joined(separator: "\n\nsep\n\n"), parts.count)
    }
}

@Suite("markdown-view: paint of finds (6.12)")
@MainActor struct FindPaintTests {
    /// Finds `needle` in `text` and checks the paint of every match: the current one #FFC800, the others pale.
    private func paintsAll(_ rig: PaintRig, _ reference: PaintReference, text: String, needle: String, note: String = "") async throws -> [String] {
        await rig.rig.show(text)
        let found = await rig.rig.find(needle)
        guard found.count > 0, let current = found.current else { return ["instrument fault: \(note)find \(needle.debugDescription) in \(text.debugDescription) gave \(found), expected matches"] }
        let wrong = try await rig.verify(needle: needle, count: found.count, reference: reference) { $0 == current ? .current : .pale }
        return wrong.map { "\(note)\(text.debugDescription): \($0)" }
    }

    // clear-clause: markdown-view#6.12, markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.12: example: a match in a list item's text above its nested list is painted #FFC800, and not after find(nil)", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func bracketedClauseInListItem() async throws {
        let rig = await PaintRig.make()
        defer { rig.close() }
        let reference = try await rig.reference(for: "[1.6]")
        await rig.rig.show("- [1.6] cat\n  - dog")
        let found = await rig.rig.find("[1.6]")
        try #require(found == MarkdownFindResult(count: 1, current: 0, error: nil), "instrument fault: expected 1 match, current 0, got \(found)")
        let painted = try await rig.verify(needle: "[1.6]", count: 1, reference: reference) { _ in .current }
        #expect(painted.isEmpty, "clause 6.12 (violating 6.9): expected the pixels behind \"[1.6]\" to be #FFC800, got \(painted)")
        _ = await rig.rig.page.find(nil)
        let cleared = try await rig.verify(needle: "[1.6]", count: 1, reference: reference) { _ in .none }
        #expect(cleared.isEmpty, "clause 6.12: expected no yellow behind \"[1.6]\" after find(nil), got \(cleared)")
    }

    // clear-clause: markdown-view#6.12
    // clear-needs: display
    @Test("markdown-view#6.12: example: of \"- cat\\n  - cat\" the first cat is #FFC800 and the second pale", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func currentAndPale() async throws {
        let rig = await PaintRig.make()
        defer { rig.close() }
        let reference = try await rig.reference(for: "cat")
        await rig.rig.show("- cat\n  - cat")
        let found = await rig.rig.find("cat")
        try #require(found == MarkdownFindResult(count: 2, current: 0, error: nil), "instrument fault: expected 2 matches, current 0, got \(found)")
        let wrong = try await rig.verify(needle: "cat", count: 2, reference: reference) { $0 == 0 ? .current : .pale }
        #expect(wrong.isEmpty, "clause 6.12: expected #FFC800 behind the first cat and the pale colour behind the second, got \(wrong)")
    }

    // clear-clause: markdown-view#6.12
    // clear-needs: display
    @Test("markdown-view#6.12: example: \"cat\" is #FFC800 in an ordered item, after bold text, above a quote, after a checkbox and in a div", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func otherLooseTexts() async throws {
        let rig = await PaintRig.make()
        defer { rig.close() }
        let reference = try await rig.reference(for: "cat")
        var wrong: [String] = []
        for text in ["1. cat\n   - a", "- **b** cat\n  - a", "- cat\n  > a", "- [ ] cat\n  - a", "<div>cat<div>a</div></div>"] {
            await rig.rig.show(text)
            let found = await rig.rig.find("cat")
            guard found == MarkdownFindResult(count: 1, current: 0, error: nil) else { wrong.append("instrument fault: \(text.debugDescription) gave \(found), expected 1 match, current 0"); continue }
            wrong += try await rig.verify(needle: "cat", count: 1, reference: reference) { _ in .current }.map { "\(text.debugDescription): \($0)" }
        }
        #expect(wrong.isEmpty, "clause 6.12: expected #FFC800 behind \"cat\" in each document, got \(wrong)")
    }

    // clear-clause: markdown-view#6.12
    // clear-needs: display
    @Test("markdown-view#6.12: example: the text of #document for \"- cat\\n  - dog\" is the converter's HTML's text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func textIsConvertersText() async throws {
        let rig = await PageRig.make()
        let text = "- cat\n  - dog"
        await rig.show(text)
        let shown = await rig.documentText()
        let converted = try await rig.value("const d = document.createElement('div'); d.innerHTML = Markdown.toHTML(\(PageRig.literal(text))); return d.textContent;", as: String.self)
        #expect(shown == converted, "clause 6.12: expected the text of #document to be \(converted.debugDescription), got \(shown.debugDescription)")
        _ = await rig.find("cat")
        let during = await rig.documentText()
        #expect(during == converted, "clause 6.12: expected the text of #document to stay \(converted.debugDescription) during a find, got \(during.debugDescription)")
    }

    // clear-clause: markdown-view#6.12
    // clear-needs: display
    @Test("markdown-view#6.12: must not: a document of Markdown without HTML keeps its text and the place and size of its elements", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func layoutUnchanged() async throws {
        let rig = await PaintRig.make()
        defer { rig.close() }
        let documents = [
            "- cat\n  - dog", "1. cat\n   - a\n   - b", "- **b** cat\n  - a\n  - b\n- more text\n  1. x", "- [ ] cat\n  - a", "- cat\n  > a\n  > b",
            "- a\n  - b\n    - cat\n      - d", "# Title\n\npara with `code` and *em*\n\n- one\n  - two\n\n> quote\n\n```\nfenced\n```\n\n| a | b |\n|---|---|\n| c | d |",
            "- tight\n  - nested\n\n- loose item\n\n  - nested loose",
        ]
        for text in documents {
            await rig.rig.show(text)
            // The rects of the page as shown, then those of the converter's own HTML in the same element.
            let probe = """
                const root = document.getElementById('document');
                const measure = () => ({
                  boxes: [...root.querySelectorAll('li, p, h1, h2, h3, h4, h5, h6, pre, code, blockquote, ul, ol, table, tr, td, th, hr, input')].map(e => { const r = e.getBoundingClientRect(); return [e.tagName, r.left, r.top, r.width, r.height]; }),
                  length: root.textContent.length, text: root.textContent,
                  texts: (() => { const out = []; const w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
                    for (let n = w.nextNode(); n; n = w.nextNode()) { if (n.data.trim() === '') continue;
                      const r = document.createRange(); r.selectNodeContents(n);
                      out.push({t: n.data, rects: [...r.getClientRects()].map(b => [b.left, b.top, b.width, b.height])}); }
                    return out; })(), height: document.documentElement.scrollHeight });
                const shown = measure(); const html = root.innerHTML;
                root.innerHTML = Markdown.toHTML(\(PageRig.literal(text)));
                const raw = measure();
                root.innerHTML = html;
                return {shown, raw};
                """
            let both = try await rig.rig.value(probe, as: LayoutProbe.self)
            #expect(both.shown.text == both.raw.text, "clause 6.12: \(text.debugDescription): expected the text \(both.raw.text.debugDescription), got \(both.shown.text.debugDescription)")
            #expect(both.shown.boxes.count == both.raw.boxes.count, "clause 6.12: \(text.debugDescription): expected \(both.raw.boxes.count) elements, got \(both.shown.boxes.count)")
            #expect(abs(both.shown.height - both.raw.height) <= 0.5, "clause 6.12: \(text.debugDescription): expected the page height \(both.raw.height), got \(both.shown.height)")
            #expect(both.shown.texts.count == both.raw.texts.count, "clause 6.12: \(text.debugDescription): expected \(both.raw.texts.count) text runs, got \(both.shown.texts.count)")
            for (a, b) in zip(both.shown.texts, both.raw.texts) {
                let same = a.t == b.t && a.rects.count == b.rects.count && zip(a.rects, b.rects).allSatisfy { x, y in zip(x, y).allSatisfy { abs($0 - $1) <= 0.5 } }
                #expect(same, "clause 6.12: \(text.debugDescription): expected the text \(b.t.debugDescription) at \(b.rects), got \(a.t.debugDescription) at \(a.rects) (within 0.5 points)")
            }
            for (a, b) in zip(both.shown.boxes, both.raw.boxes) {
                let same = a.count == 5 && b.count == 5 && a[0].name == b[0].name && (1...4).allSatisfy { abs((a[$0].number ?? .nan) - (b[$0].number ?? .nan)) <= 0.5 }
                #expect(same, "clause 6.12: \(text.debugDescription): expected an element at \(b.map(\.description)), got \(a.map(\.description)) (within 0.5 points)")
            }
        }
    }

    // clear-clause: markdown-view#6.12, markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.12: must not: a find leaves the markup as it was, and ending it does too, in documents with loose text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func markupUnchangedByFind() async throws {
        let rig = await PageRig.make()
        for text in ["- cat\n  - dog", "- **b** cat\n  - a", "<div>cat<div>a</div></div>", "1. cat\n   - a\n   - cat"] {
            await rig.show(text)
            let before = try await rig.innerHTML()
            let found = await rig.find("cat")
            try #require(found.count > 0, "instrument fault: \(text.debugDescription) gave \(found), expected matches")
            let during = try await rig.innerHTML()
            #expect(during == before, "clause 6.12: \(text.debugDescription): expected the markup to stay \(before.debugDescription) during a find, got \(during.debugDescription)")
            _ = await rig.page.find(nil)
            let after = try await rig.innerHTML()
            #expect(after == before, "clause 6.12: \(text.debugDescription): expected the markup to stay \(before.debugDescription) after find(nil), got \(after.debugDescription)")
        }
    }

    // clear-clause: markdown-view#6.12
    // clear-needs: display
    @Test("markdown-view#6.12: \"cat\" directly in a div is painted #FFC800 beside a sibling of any display value", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func besideSiblingsOfEveryDisplay() async throws {
        let rig = await PaintRig.make()
        defer { rig.close() }
        let reference = try await rig.reference(for: "cat")
        // Siblings that stop WebKit painting the text, then ones that don't; each must be painted.
        let siblings = [
            "<span style=\"display:table-row\">a</span>", "<span style=\"display:table-cell\">a</span>",
            "<span style=\"display:table-row-group\">a</span>", "<span style=\"display:table-caption\">a</span>",
            "<span style=\"display:contents\"><div>a</div></span>", "<span style=\"display:contents\">a</span>",
            "<span>a</span>", "<span style=\"display:inline-block\">a</span>", "<span style=\"display:inline-flex\">a</span>",
            "<span style=\"display:inline-table\">a</span>", "<ruby>a<rt>b</rt></ruby>", "<span style=\"display:none\">a</span>",
            "<span style=\"float:left\">a</span>", "<span style=\"position:absolute\">a</span>", "<div>a</div>",
        ]
        var wrong: [String] = []
        for sibling in siblings {
            for text in ["<div>cat\(sibling)</div>", "<div>\(sibling)cat</div>"] {
                await rig.rig.show(text)
                let found = await rig.rig.find("cat")
                guard found == MarkdownFindResult(count: 1, current: 0, error: nil) else { wrong.append("instrument fault: \(text.debugDescription) gave \(found), expected 1 match, current 0"); continue }
                wrong += try await rig.verify(needle: "cat", count: 1, reference: reference) { _ in .current }.map { "\(text.debugDescription): \($0)" }
            }
        }
        #expect(wrong.isEmpty, "clause 6.12: expected #FFC800 behind \"cat\" beside each sibling, got \(wrong)")
    }

    // clear-clause: markdown-view#6.12, markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.12: a search that is active while another document, or a new version, is shown paints its matches", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func paintFollowsDocument() async throws {
        let rig = await PaintRig.make()
        defer { rig.close() }
        let reference = try await rig.reference(for: "cat")
        let log = rig.rig.recordFindResults()
        await rig.rig.show("plain cat text")
        let first = await rig.rig.find("cat")
        try #require(first == MarkdownFindResult(count: 1, current: 0, error: nil), "instrument fault: expected 1 match, current 0, got \(first)")
        var wrong: [String] = []
        for text in ["- cat\n  - dog", "- cat\n  - a\n  - cat", "<div>cat<div>a</div></div>\n\n1. x cat\n   - cat", "plain cat text"] {
            let before = log.results.count
            await rig.rig.show(text)
            guard log.results.count > before, let result = log.results.last, result.count > 0, let current = result.current else {
                wrong.append("instrument fault: showing \(text.debugDescription) with a search active gave results \(log.results.dropFirst(before)), expected matches (6.8)")
                continue
            }
            wrong += try await rig.verify(needle: "cat", count: result.count, reference: reference) { $0 == current ? .current : .pale }.map { "\(text.debugDescription): \($0)" }
        }
        #expect(wrong.isEmpty, "clause 6.12 (with 6.8): expected every match of the active search painted in each document shown after it, got \(wrong)")
    }

    // clear-clause: markdown-view#6.12, markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.12: the colours are the same in dark appearance", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func darkAppearance() async throws {
        let rig = await PaintRig.make(dark: true)
        defer { rig.close() }
        let reference = try await rig.reference(for: "cat")
        let wrong = try await paintsAll(rig, reference, text: "- cat\n  - cat\n    - cat", needle: "cat")
        #expect(wrong.isEmpty, "clause 6.12: expected #FFC800 behind the first cat and the pale colour behind the others in a dark window, got \(wrong)")
    }

    // clear-clause: markdown-view#6.12, markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.12: a pale match is painted over the background of its own element: a code block, inline code, a table cell, in light and dark", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func paleOverOwnBackground() async throws {
        var wrong: [String] = []
        for dark in [false, true] {
            let rig = await PaintRig.make(dark: dark)
            defer { rig.close() }
            let reference = try await rig.reference(for: "cat")
            let text = "- cat\n  ```\n  cat\n  ```\n  - `cat` x\n\n| a |\n|---|\n| cat |"
            wrong += try await paintsAll(rig, reference, text: text, needle: "cat", note: dark ? "dark: " : "light: ")
        }
        #expect(wrong.isEmpty, "clause 6.12: expected #FFC800 behind the first cat and rgba(255, 200, 0, 0.35) over each element's own background behind the others, got \(wrong)")
    }

    // clear-clause: markdown-view#6.12
    // clear-needs: display
    @Test("markdown-view#6.12: property: in generated nested documents, every match is painted, whatever holds its text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func everyMatchPainted() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PaintRig.make()
        defer { rig.close() }
        let reference = try await rig.reference(for: "cat")
        let start = ContinuousClock.now
        var nests = 0, documents = 0
        var wrong: [String] = []
        // Limit: 20 documents of 5 nests (100 nests); stops early only after 100 nests, to stay within the time limit.
        while documents < 20, ContinuousClock.now - start < .seconds(30) || nests < 100 {
            let generated = PaintGenerator.document(&rng, count: 5)
            nests += generated.nests
            documents += 1
            wrong += try await paintsAll(rig, reference, text: generated.text, needle: "cat", note: "seed \(seed), document \(documents): ")
            if wrong.count >= 5 { break }
        }
        #expect(wrong.isEmpty, "clause 6.12: seed \(seed): expected every match painted, got \(wrong)")
        #expect(nests >= 100 || !wrong.isEmpty, "clause 6.12: seed \(seed): only \(nests) nests were checked within the time, expected at least 100")
    }
}

/// What the layout probe returns for one rendering.
nonisolated struct LayoutProbe: Decodable {
    struct Rendering: Decodable {
        let boxes: [[Cell]]
        let text: String
        let texts: [Run]
        let height: Double
    }
    /// A non-blank text node and where its text lies.
    struct Run: Decodable {
        let t: String
        let rects: [[Double]]
    }
    /// A tag name or a number.
    struct Cell: Decodable, CustomStringConvertible {
        let name: String
        let number: Double?
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let n = try? c.decode(Double.self) { number = n; name = "" } else { number = nil; name = try c.decode(String.self) }
        }
        var description: String { number.map { String(format: "%.1f", $0) } ?? name }
    }
    let shown: Rendering
    let raw: Rendering
}

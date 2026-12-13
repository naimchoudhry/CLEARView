import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

// markdown-view#4.4: each heading of a shown document that has no id gets one, as GitHub gives it.

@Suite("markdown-view: heading ids")
struct HeadingIDTests {
    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: example: the heading texts of the clause give the ids the-clear-command, check-pr, worktree-auditor, whats-new, café and 151--december-2026",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func exampleIDs() async {
        let cases: [(markdown: String, id: String)] = [
            ("# The CLEAR Command", "the-clear-command"), ("## check-pr", "check-pr"), ("### worktree auditor", "worktree-auditor"),
            ("## What's new?", "whats-new"), ("## Café", "café"), ("## 1.5.1 — December 2026", "151--december-2026"),
        ]
        let rig = await PageRig.make()
        await rig.show(cases.map(\.markdown).joined(separator: "\n\n"), at: "a.md")
        let expected = cases.map(\.id)
        let got = await rig.headings(untilIDs: expected)
        #expect(got.map(\.id) == expected, "clause 4.4: expected the ids \(expected), got \(got.map(\.id)) (texts \(got.map(\.text)))")
    }

    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: example: three headings Options get options, options-1 and options-2",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func duplicateIDs() async {
        let rig = await PageRig.make()
        await rig.show("## Options\n\n## Options\n\n## Options", at: "a.md")
        let expected = ["options", "options-1", "options-2"]
        let got = await rig.headings(untilIDs: expected)
        #expect(got.map(\.id) == expected, "clause 4.4: expected the ids \(expected), got \(got.map(\.id))")
    }

    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: example and must not: a heading that has an id keeps it",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func givenIDStays() async {
        let rig = await PageRig.make()
        await rig.show("<h2 id=\"x\">Y</h2>", at: "a.md")
        let got = await rig.headings(untilIDs: ["x"])
        #expect(got.map(\.id) == ["x"], "clause 4.4: expected the id x, got \(got.map(\.id))")
        #expect(got.map(\.text) == ["Y"], "clause 4.4: expected the heading's text Y, got \(got.map(\.text))")
    }

    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: every heading level h1 to h6 gets an id, and the text of a heading is not changed",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func everyLevelAndTextUnchanged() async {
        let rig = await PageRig.make()
        let texts = ["Alpha one", "Beta two", "Gamma three", "Delta four", "Epsilon five", "Zeta six"]
        await rig.show(texts.enumerated().map { String(repeating: "#", count: $0.offset + 1) + " " + $0.element }.joined(separator: "\n\n"), at: "a.md")
        let expected = ["alpha-one", "beta-two", "gamma-three", "delta-four", "epsilon-five", "zeta-six"]
        let got = await rig.headings(untilIDs: expected)
        #expect(got.map(\.id) == expected, "clause 4.4: expected the ids \(expected) for h1 to h6, got \(got.map(\.id))")
        #expect(got.map(\.text) == texts, "clause 4.4: expected the texts \(texts) unchanged, got \(got.map(\.text))")
    }

    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: the ids exist by the time show returns, with no waiting",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func idsExistWhenShowReturns() async {
        let rig = await PageRig.make()
        await rig.show("# The CLEAR Command\n\n## Options\n\n## Options", at: "a.md")
        let got = await rig.headings()
        let expected = ["the-clear-command", "options", "options-1"]
        #expect(got.map(\.id) == expected, "clause 4.4: expected the ids \(expected) as soon as show returned, got \(got.map(\.id))")
    }

    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: only the ids it makes are counted: a heading with the document's own id options, then two headings Options, get options, options and options-1",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func countsOnlyMadeIDs() async {
        let rig = await PageRig.make()
        await rig.show("<h2 id=\"options\">Given</h2>\n\n## Options\n\n## Options", at: "a.md")
        let got = await rig.headings()
        let expected = ["options", "options", "options-1"]
        #expect(got.map(\.id) == expected, "clause 4.4: expected the ids \(expected), got \(got.map(\.id))")
        #expect(got.map(\.text) == ["Given", "Options", "Options"], "clause 4.4: expected the texts unchanged, got \(got.map(\.text))")
    }

    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: ids are worked out again for each document shown: showing another document starts the counts afresh",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func countsRestartPerDocument() async {
        let rig = await PageRig.make()
        await rig.show("## Options\n\n## Options", at: "a.md")
        _ = await rig.headings(untilIDs: ["options", "options-1"])
        await rig.show("## Options\n\n## Options", at: "b.md")
        let got = await rig.headings(untilIDs: ["options", "options-1"])
        #expect(got.map(\.id) == ["options", "options-1"], "clause 4.4: expected the ids options and options-1 for the second document, got \(got.map(\.id))")
    }

    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: property: for 120 generated documents every heading's id is the oracle's, and no heading's text changes",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func idsAgreeWithOracle() async {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let words = ["options", "Options", "Usage", "check", "pr", "check-pr", "café", "Über", "Straße", "tags", "worktree", "CLEAR", "Back", "to", "top", "v2x", "snake_case", "Alpha"]
        let ends = ["", "", "", "?", "!", ".", ":", ",", " (x)", " & more"]
        let rig = await PageRig.make()
        var texts: [String] = []
        var markdown: [String] = []
        for _ in 0..<120 {
            let count = Int.random(in: 1...4, using: &rng)
            let text = (0..<count).map { _ in words.randomElement(using: &rng)! }.joined(separator: " ") + ends.randomElement(using: &rng)!
            texts.append(text)
            markdown.append(String(repeating: "#", count: Int.random(in: 1...6, using: &rng)) + " " + text)
        }
        await rig.show(markdown.joined(separator: "\n\n"), at: "a.md")
        let first = await rig.headings()
        let expected = HeadingIDOracle.ids(forHeadingTexts: first.map(\.text))
        let got = await rig.headings(untilIDs: expected)
        #expect(got.count == texts.count, "clause 4.4: CLEAR_SEED=\(seed): expected \(texts.count) headings, got \(got.count)")
        #expect(got.map(\.text) == texts, "clause 4.4: CLEAR_SEED=\(seed): expected the headings' texts unchanged, first difference at \(Array(zip(got.map(\.text), texts)).firstIndex { $0 != $1 }.map(String.init) ?? "none")")
        let oracle = HeadingIDOracle.ids(forHeadingTexts: got.map(\.text))
        for (index, heading) in got.enumerated() {
            #expect(heading.id == oracle[index], "clause 4.4: CLEAR_SEED=\(seed): heading \(index) \(heading.text.debugDescription): expected the id \(oracle[index].debugDescription), got \(heading.id.debugDescription)")
        }
    }

    // clear-clause: markdown-view#4.4
    // clear-needs: display
    @Test("markdown-view#4.4: fuzz: random heading texts never break the page: every heading is shown, with its text, and a heading's id is never changed afterwards",
          .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func headingFuzz() async {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let pieces = ["a", "B", "é", " ", "  ", "-", "_", "1", "!", "?", "*x*", "`c`", "<b>b</b>", "&amp;", "[l](#a)", "😀", "—", "ß", "İ", "\u{00A0}", "\t"]
        let rig = await PageRig.make()
        for round in 0..<10 {
            let lines = (0..<20).map { _ in "## " + (0..<Int.random(in: 1...6, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined() + "x" }
            await rig.show(lines.joined(separator: "\n\n"), at: "doc\(round).md")
            let first = await rig.headings()
            #expect(first.count == lines.count, "clause 4.4: CLEAR_SEED=\(seed), round \(round): expected \(lines.count) headings, got \(first.count)")
            try? await Task.sleep(for: .milliseconds(100))
            let second = await rig.headings()
            #expect(first == second, "clause 4.4: CLEAR_SEED=\(seed), round \(round): expected the headings' ids and texts not to change after a moment")
        }
    }
}

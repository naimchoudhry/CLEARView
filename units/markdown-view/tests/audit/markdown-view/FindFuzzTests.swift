import AppKit
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: finding, fuzz")
@MainActor struct FindFuzzTests {
    // A seed replays a run only with the same generators: change them and earlier seeds no longer reproduce (the
    // case of seed 923833504439697159, round 259, is kept as a test of its own in FindMatchingTests).
    static let documentPieces = [
        "cat", "Cat dog", "# head", "- a\n- b", "> quote", "| a | b |\n|---|---|\n| 1 | 2 |", "```swift\nlet cat = 1\n```", "```\nx\n```",
        "<div>x<noscript>hidden</noscript>y</div>", "<details><summary>s</summary>inside</details>", "<span style=\"display:none\">h</span>vis",
        "<template>t</template>", "😀 emoji", "été ÉCOLE", "a_b_c", "**x** *y* `z`", "[l](https://example.com/q)", "<br>", "---", "1. one\n2. two",
        "<div><input type=\"text\" value=\"v\"><button>b</button></div>", "&amp; &lt;b&gt;", "\\*", "text with   spaces", "", "\n\n\n",
    ]
    static let queryPieces = ["c", "cat", "(", ")", "[", "]", "{", "}", "*", "+", "?", "|", "^", "$", "\\", ".", "\\d", "\\b", "\\p{L}", "(?<n>c)", "(?:", "x*", "😀", "é", "É", "\n", " ", "-", "\\u{1F600}", "[a-", "a{2,1}", "\\k<n>", "(?=c)"]

    static func randomDocument(_ rng: inout SplitMix64) -> String {
        (0..<Int.random(in: 0...6, using: &rng)).map { _ in documentPieces.randomElement(using: &rng)! }.joined(separator: "\n\n")
    }

    static func randomQuery(_ rng: inout SplitMix64) -> String {
        (0..<Int.random(in: 0...4, using: &rng)).map { _ in queryPieces.randomElement(using: &rng)! }.joined()
    }

    /// Whether JavaScript accepts `query` on its own, without a mode's brackets around it, as a regular expression
    /// with the flags of 6.5.
    static func jsAccepts(_ rig: PageRig, _ query: String) async throws -> Bool {
        try await rig.value("try { new RegExp(\(PageRig.literal(query)), 'mu'); return true; } catch (e) { return false; }", as: Bool.self)
    }

    /// The error JavaScript gives for `query` on its own, as a regular expression with the flags of 6.5; nil when it
    /// is valid.
    static func jsError(_ rig: PageRig, _ query: String) async throws -> String? {
        try await rig.value("try { new RegExp(\(PageRig.literal(query)), 'mu'); return null; } catch (e) { return e.message; }", as: String?.self)
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: fuzz, random queries, options and documents never crash and never break a clause of Requirement 6", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func fuzz() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        var rounds = 0
        var documents = 0
        let deadline = ContinuousClock.now + .seconds(40)
        while documents < 60 && ContinuousClock.now < deadline {
            documents += 1
            let doc = Self.randomDocument(&rng)
            await rig.show(doc, at: "a.md")
            let html = try await rig.innerHTML()
            let text = try await rig.searchedText()
            for _ in 0..<5 {
                rounds += 1
                let search = MarkdownFindSearch(query: Self.randomQuery(&rng), matchCase: Bool.random(using: &rng), usesRegularExpression: Bool.random(using: &rng), mode: MarkdownFindMode.allCases.randomElement(using: &rng)!)
                let context = "(seed \(seed), round \(rounds), document \(doc.debugDescription), search \(search))"
                let logged = log.results.count
                let result = await rig.page.find(search)
                #expect(log.results.count == logged + 1 && log.results.last == result, "clause 6.11 \(context): expected the result \(result) reported once, got \(log.results.suffix(2))")
                if search.query.isEmpty {
                    #expect(result == .none, "clause 6.7 \(context): expected .none for an empty query, got \(result)")
                }
                let all = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
                let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
                #expect(result.count >= 0 && result.count == all.count, "clause 6.9 \(context): expected \(result.count) ranges in find, got \(all.count)")
                #expect(current.count <= 1, "clause 6.9 \(context): expected at most 1 range in find-current, got \(current)")
                if let c = result.current {
                    #expect(c >= 0 && c < result.count, "clause 6.1 \(context): expected current within 0..<\(result.count), got \(result)")
                    #expect(c < all.count && current == [all[c]], "clause 6.9 \(context): expected find-current over match \(c), got \(current) of \(all)")
                } else {
                    #expect(current.isEmpty, "clause 6.9 \(context): expected no find-current range without a current match, got \(current)")
                }
                if let error = result.error {
                    #expect(search.usesRegularExpression && !search.query.isEmpty, "clause 6.5 \(context): expected no error unless a regular expression is on, got \(result)")
                    #expect(error.hasPrefix("Invalid regular expression") && result.count == 0 && result.current == nil && all.isEmpty, "clause 6.5 \(context): expected \"Invalid regular expression\" with no matches, got \(result), highlights \(all)")
                }
                if search.usesRegularExpression && !search.query.isEmpty {
                    let valid = try await Self.jsAccepts(rig, search.query)
                    #expect((result.error == nil) == valid, "clause 6.5 \(context): expected an error exactly when JavaScript rejects the expression (accepts: \(valid)), got \(result)")
                }
                #expect(all.allSatisfy { $0.start >= 0 && $0.end > $0.start && $0.end <= text.utf16.count }, "clause 6.3 \(context): expected non-empty ranges inside the text \(text.debugDescription), got \(all)")
                for pair in zip(all, all.dropFirst()) {
                    #expect(pair.0.end <= pair.1.start, "clause 6.3 \(context): expected matches not to overlap, got \(pair.0) and \(pair.1)")
                }
                let units = Array(text.utf16)
                for m in all where m.start >= 0 && m.end <= units.count && m.end > m.start {
                    let before = FindOracle.wordBefore(units, m.start)
                    let after = FindOracle.wordAt(units, m.end)
                    switch search.mode {
                    case .contains: break
                    case .startsWith: #expect(!before, "clause 6.4 \(context): expected no word character before \(m)")
                    case .endsWith: #expect(!after, "clause 6.4 \(context): expected no word character after \(m)")
                    case .wholeWord: #expect(!before && !after, "clause 6.4 \(context): expected no word character around \(m)")
                    }
                    if !search.usesRegularExpression && !search.query.contains("\n") {
                        let slice = String(decoding: units[m.start..<m.end], as: UTF16.self)
                        let same = search.matchCase ? slice == search.query : slice.lowercased() == search.query.lowercased()
                        #expect(same, "clause 6.3 \(context): expected the match text to be the query \(search.query.debugDescription), got \(slice.debugDescription)")
                    }
                }
                let after = try await rig.innerHTML()
                #expect(after == html, "clause 6.9 \(context): expected #document's markup unchanged by finding")
                if let c = result.current, result.count > 1 {
                    let other = (c + 1) % result.count
                    let selected = await rig.page.selectMatch(other)
                    #expect(selected.current == other && selected.count == result.count && log.results.last == selected, "clause 6.6 \(context): expected current \(other) after selectMatch, got \(selected)")
                }
                if Int.random(in: 0..<6, using: &rng) == 0 {
                    let ended = await rig.page.find(nil)
                    #expect(ended == .none, "clause 6.7 \(context): expected .none, got \(ended)")
                    let remaining = try await rig.highlightRanges(MarkdownPageNames.findHighlight).count + (try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight).count)
                    #expect(remaining == 0, "clause 6.7 \(context): expected no highlights after find(nil), got \(remaining) ranges")
                }
            }
        }
        #expect(rounds > 0, "instrument fault: the fuzz made no round (seed \(seed))")
    }
}

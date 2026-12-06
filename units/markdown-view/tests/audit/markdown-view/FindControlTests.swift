import AppKit
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: finding, selecting a match, ending a search, highlights")
@MainActor struct FindControlTests {
    // MARK: 6.6

    // clear-clause: markdown-view#6.6
    // clear-needs: display
    @Test("markdown-view#6.6: selectMatch(2) makes match 2 current; indexes 3 and -1 change nothing", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func selectAndOutOfRange() async throws {
        let rig = await PageRig.make()
        await rig.show("cat cat cat")
        let first = await rig.find("cat")
        try #require(first == MarkdownFindResult(count: 3, current: 0, error: nil), "instrument fault: expected 3 matches, current 0, got \(first)")
        let selected = await rig.page.selectMatch(2)
        #expect(selected == MarkdownFindResult(count: 3, current: 2, error: nil), "clause 6.6: expected 3 matches, current 2, got \(selected)")
        for index in [3, -1] {
            let r = await rig.page.selectMatch(index)
            #expect(r == selected, "clause 6.6: expected selectMatch(\(index)) to return \(selected), got \(r)")
        }
    }

    // clear-clause: markdown-view#6.6
    // clear-needs: display
    @Test("markdown-view#6.6: with no search, selectMatch(0) gives 0 matches and no current match", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func selectWithoutSearch() async throws {
        let rig = await PageRig.make()
        await rig.show("cat cat cat")
        let r = await rig.page.selectMatch(0)
        #expect(r.count == 0 && r.current == nil, "clause 6.6: expected 0 matches and no current match, got \(r)")
    }

    // clear-clause: markdown-view#6.6, markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.6: selectMatch moves the current highlight, and an index with no match leaves it where it was", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func highlightMoves() async throws {
        let rig = await PageRig.make()
        await rig.show("cat cat cat")
        _ = await rig.find("cat")
        let all = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        try #require(all.count == 3, "instrument fault: expected 3 highlighted ranges, got \(all)")
        _ = await rig.page.selectMatch(1)
        var current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(current == [all[1]], "clause 6.6: expected find-current over \(all[1]), got \(current)")
        _ = await rig.page.selectMatch(7)
        current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(current == [all[1]], "clause 6.6: expected find-current to stay over \(all[1]) after an index with no match, got \(current)")
    }

    // clear-clause: markdown-view#6.6, markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.6: selectMatch reveals the match, as far as the page scrolls, and an index with no match doesn't scroll", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func selectReveals() async throws {
        let rig = await PageRig.make()
        try await rig.resize(height: 600)
        await rig.show(PageRig.numberedParagraphs(200))
        await rig.run("window.scrollTo(0, 0);")
        let found = await rig.find("p1")
        try #require(found.count == 111, "instrument fault: expected 111 matches of \"p1\", got \(found)")
        // Matches: p1, p10–p19, p100–p199. Index 60 is p149, with room below it to scroll it a third of the way down.
        let middle = await rig.page.selectMatch(60)
        #expect(middle.current == 60, "clause 6.6: expected current 60, got \(middle)")
        await pause(150)
        let rect = try await rig.textRect(ofParagraph: "p149")
        #expect(abs(rect.top - 200) <= 1, "clause 6.6: expected the match p149 with its top at 200, a third of the way down the view, got \(rect.top)")
        // The last match, p199, is too near the end of the page (2.1's bottom padding is 40% of the view's height) for
        // its top to reach 200: the page scrolls as far as it goes (6.1).
        let below = try await rig.textRect(ofParagraph: "p199")
        let scroll = try await rig.scrollY()
        let reach = try await rig.value("return document.scrollingElement.scrollHeight - window.innerHeight", as: Double.self)
        let wanted = min(max(0, scroll + below.top - 200), reach)
        let last = await rig.page.selectMatch(found.count - 1)
        #expect(last.current == found.count - 1, "clause 6.6: expected current \(found.count - 1), got \(last)")
        await pause(150)
        let reached = try await rig.scrollY()
        #expect(abs(reached - wanted) <= 1, "clause 6.6: expected window.scrollY \(wanted) (the match p199's top at 200, as far as the page scrolls: at most \(reach)), got \(reached)")
        await rig.run("window.scrollTo(0, 3000);")
        await pause(100)
        let before = try await rig.scrollY()
        _ = await rig.page.selectMatch(found.count)
        let after = try await rig.scrollY()
        #expect(after == before, "clause 6.6: expected no scroll for an index with no match (scrollY \(before)), got \(after)")
    }

    // clear-clause: markdown-view#6.6
    // clear-needs: display
    @Test("markdown-view#6.6: property, selectMatch(i) makes match i current when it exists and changes nothing otherwise", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func selectProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<20 {
            await rig.show(FindGenerator.document(&rng) + "\n\ncat cat dog cat x x")
            let text = try await rig.searchedText()
            let query = ["cat", "x", "a", "e"].randomElement(using: &rng)!
            let matches = FindOracle.literal(text, query: query, matchCase: false, mode: .contains)
            var last = await rig.find(query)
            for step in 0..<8 {
                let index = Int.random(in: -2...(matches.count + 2), using: &rng)
                let result = await rig.page.selectMatch(index)
                let valid = index >= 0 && index < matches.count
                let expected = valid ? MarkdownFindResult(count: matches.count, current: index, error: nil) : last
                #expect(result == expected, "clause 6.6 (seed \(seed), round \(round), step \(step)): expected \(expected) after selectMatch(\(index)) of \(matches.count) matches, got \(result)")
                let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
                if let c = expected.current {
                    #expect(current.map { [$0.start, $0.end] } == [[matches[c].start, matches[c].end]], "clause 6.6 (seed \(seed), round \(round), step \(step)): expected find-current over match \(c), got \(current)")
                }
                last = result
            }
        }
    }

    // MARK: 6.7

    // clear-clause: markdown-view#6.7
    // clear-needs: display
    @Test("markdown-view#6.7: find(nil) after a search gives .none and clears both highlights", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func findNil() async throws {
        let rig = await PageRig.make()
        await rig.show("cat")
        let first = await rig.find("cat")
        try #require(first.count == 1, "instrument fault: expected 1 match, got \(first)")
        let r = await rig.page.find(nil)
        #expect(r == .none, "clause 6.7: expected .none, got \(r)")
        let find = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(find.isEmpty && current.isEmpty, "clause 6.7: expected no ranges in find and find-current, got \(find) and \(current)")
    }

    // clear-clause: markdown-view#6.7
    // clear-needs: display
    @Test("markdown-view#6.7: an empty query with Regular Expression on gives .none", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func emptyQuery() async throws {
        let rig = await PageRig.make()
        await rig.show("cat")
        let r = await rig.find("", regex: true)
        #expect(r == .none, "clause 6.7: expected .none, got \(r)")
    }

    // clear-clause: markdown-view#6.7
    // clear-needs: display
    @Test("markdown-view#6.7: an empty query ends an active search, whatever the options", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func emptyQueryEndsSearch() async throws {
        let rig = await PageRig.make()
        await rig.show("cat cat")
        for mode in MarkdownFindMode.allCases {
            for (matchCase, regex) in [(false, false), (true, false), (false, true), (true, true)] {
                let first = await rig.find("cat")
                try #require(first.count == 2, "instrument fault: expected 2 matches, got \(first)")
                let r = await rig.find("", matchCase: matchCase, regex: regex, mode: mode)
                #expect(r == .none, "clause 6.7: expected .none for an empty query (matchCase \(matchCase), regex \(regex), mode \(mode)), got \(r)")
                let ranges = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
                #expect(ranges.isEmpty, "clause 6.7: expected the find highlight empty after an empty query, got \(ranges)")
            }
        }
    }

    // clear-clause: markdown-view#6.7
    // clear-needs: display
    @Test("markdown-view#6.7: find(nil) after an invalid expression and after no match gives .none", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func findNilAfterError() async throws {
        let rig = await PageRig.make()
        await rig.show("cat")
        for query in ["(", "dog"] {
            _ = await rig.find(query, regex: true)
            let r = await rig.page.find(nil)
            #expect(r == .none, "clause 6.7: expected .none after find(nil) following \(query.debugDescription), got \(r)")
        }
    }

    // MARK: 6.9

    // clear-clause: markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.9: \"cat cat cat\": find holds 3 ranges of \"cat\", find-current the first, then the second after selectMatch(1)", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func highlights() async throws {
        let rig = await PageRig.make()
        await rig.show("cat cat cat")
        _ = await rig.find("cat")
        let all = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        try #require(all.map { $0.text } == ["cat", "cat", "cat"], "clause 6.9: expected 3 ranges each \"cat\", got \(all)")
        #expect(all.map { $0.start } == [0, 4, 8], "clause 6.9: expected ranges at 0, 4, 8, got \(all)")
        var current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(current == [all[0]], "clause 6.9: expected find-current to hold the first range \(all[0]), got \(current)")
        _ = await rig.page.selectMatch(1)
        current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(current == [all[1]], "clause 6.9: expected find-current to hold the second range \(all[1]), got \(current)")
    }

    /// `#document`'s child nodes: an element's tag name, or "text" for a text node.
    static func children(_ rig: PageRig) async throws -> [String] {
        try await rig.value("return [...document.getElementById('document').childNodes].map(n => n.nodeType === 1 ? n.tagName : n.nodeType === 3 ? 'text' : '#' + n.nodeType)", as: [String].self)
    }

    // clear-clause: markdown-view#6.9, markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.9: a match of a \"\\n\" added before a block runs from the end of the text before it to the start of the text after it, or the end of #document", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func addedBreakRanges() async throws {
        let rig = await PageRig.make()
        // Two paragraphs, "a" and "b": "\n" → from the end of the text "a" to the start of the text "b".
        await rig.show("a\n\nb")
        let text = try await rig.searchedText()
        try #require(text == "a\nb", "instrument fault: the searched text is \(text.debugDescription)")
        let kids = try await Self.children(rig)
        try #require(kids == ["P", "P"], "instrument fault: #document holds \(kids), not just the two paragraphs, so the \"\\n\" isn't one added before a block")
        let between = await rig.find("\\n", regex: true)
        #expect(between.count == 1 && between.error == nil, "clause 6.9: expected 1 match of \\n between two paragraphs, got \(between)")
        let inner = try await rig.highlightBoundaries(MarkdownPageNames.findHighlight)
        #expect(inner == [["text \"a\" at 1", "text \"b\" at 0"]], "clause 6.9: expected one range from the end of the text \"a\" to the start of the text \"b\", got \(inner)")
        // "a" then a rule: "a\n" → its range ends at the end of #document, as no text follows the "\n".
        await rig.show("a\n\n---")
        let ruled = try await rig.searchedText()
        try #require(ruled == "a\n", "instrument fault: the searched text is \(ruled.debugDescription)")
        let ruledKids = try await Self.children(rig)
        try #require(ruledKids == ["P", "HR"], "instrument fault: #document holds \(ruledKids), not just a paragraph and a rule")
        let children = try await rig.value("return document.getElementById('document').childNodes.length", as: Int.self)
        let last = await rig.find("a\\n", regex: true)
        #expect(last.count == 1 && last.error == nil, "clause 6.9: expected 1 match of a\\n before a rule, got \(last)")
        let trailing = try await rig.highlightBoundaries(MarkdownPageNames.findHighlight)
        #expect(trailing.map { $0.last } == ["#document at \(children)"], "clause 6.9: expected one range ending at the end of #document (#document at \(children)), got \(trailing)")
        let offsets = try await rig.highlightRanges(MarkdownPageNames.findHighlight).map { [$0.start, $0.end] }
        #expect(offsets == [[0, 2]], "clause 6.9: expected the match over [0, 2] of the searched text \"a\\n\", got \(offsets)")
    }

    // clear-clause: markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.9: must not, drawing the highlights doesn't change #document's markup or text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func markupUnchanged() async throws {
        let rig = await PageRig.make()
        await rig.show("# cat\n\nsome **cat** and cat\n\n```swift\nlet cat = 1\n```")
        let html = try await rig.innerHTML()
        let text = await rig.documentText()
        let nodes = try await rig.value("return document.getElementById('document').querySelectorAll('*').length", as: Int.self)
        for search in [MarkdownFindSearch(query: "cat"), MarkdownFindSearch(query: "c.t", usesRegularExpression: true), MarkdownFindSearch(query: "let", mode: .wholeWord)] {
            let r = await rig.page.find(search)
            try #require(r.count > 0, "instrument fault: expected matches for \(search.query), got \(r)")
            _ = await rig.page.selectMatch(1)
            let after = try await rig.innerHTML()
            #expect(after == html, "clause 6.9: expected #document's innerHTML unchanged by a find for \(search.query), got \(after.debugDescription) instead of \(html.debugDescription)")
            #expect(await rig.documentText() == text, "clause 6.9: expected #document's text unchanged by a find for \(search.query)")
            let n = try await rig.value("return document.getElementById('document').querySelectorAll('*').length", as: Int.self)
            #expect(n == nodes, "clause 6.9: expected \(nodes) elements in #document, got \(n)")
        }
        _ = await rig.page.find(nil)
        #expect(try await rig.innerHTML() == html, "clause 6.9: expected #document's innerHTML unchanged after the search ended")
    }

    // clear-clause: markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.9: must not, find-current never holds more than one range, and it is one of find's", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func oneCurrent() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<60 {
            await rig.show(FindGenerator.document(&rng) + "\n\ncat dog cat")
            let text = try await rig.searchedText()
            let result = await rig.find(FindGenerator.query(in: text, &rng), matchCase: Bool.random(using: &rng))
            for _ in 0..<3 { _ = await rig.page.selectMatch(Int.random(in: 0...max(0, result.count), using: &rng)) }
            let all = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
            let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
            #expect(current.count <= 1, "clause 6.9 (seed \(seed), round \(round)): expected at most 1 range in find-current, got \(current)")
            #expect(current.allSatisfy { all.contains($0) }, "clause 6.9 (seed \(seed), round \(round)): expected find-current \(current) among find's \(all)")
            #expect(all.count == result.count, "clause 6.9 (seed \(seed), round \(round)): expected \(result.count) ranges in find, got \(all.count)")
        }
    }

    // clear-clause: markdown-view#6.9
    // clear-needs: display
    @Test("markdown-view#6.9: with no match, neither highlight holds a range", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func noMatchNoHighlight() async throws {
        let rig = await PageRig.make()
        await rig.show("cat cat")
        _ = await rig.find("cat")
        _ = await rig.find("dog")
        let all = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(all.isEmpty && current.isEmpty, "clause 6.9: expected no ranges after a find with no match, got find \(all) and find-current \(current)")
    }

    // clear-clause: markdown-view#6.9
    // clear-needs: app
    @Test("markdown-view#6.9: the matches are pale yellow, the current one strong yellow with dark text, drawn above the syntax colours, in light and dark appearance", .disabled("NOT RUN: needs app: in the running app, find \"let\" in a swift code block; the matches show pale yellow (rgba(255, 200, 0, 0.35)) and the current one strong yellow (#FFC800) with dark text (#1F2328), over the syntax colour of \"let\", in light and in dark appearance"), .timeLimit(.minutes(1)))
    func colours() async throws {}
}

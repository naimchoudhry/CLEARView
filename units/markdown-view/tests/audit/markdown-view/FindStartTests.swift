import AppKit
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: finding, the first match and revealing it")
@MainActor struct FindStartTests {
    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: \"cat car cat cot cat\", query \"cat\" gives 3 matches, current 0, no error", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func threeMatches() async throws {
        let rig = await PageRig.make()
        await rig.show("cat car cat cot cat")
        let result = await rig.find("cat")
        let expected = MarkdownFindResult(count: 3, current: 0, error: nil)
        #expect(result == expected, "clause 6.1: expected \(expected), got \(result)")
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: the current match is the first at or after the selection's start", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func currentFromSelection() async throws {
        let rig = await PageRig.make()
        await rig.show("cat car cat cot cat")
        for (offset, expected) in [(4, 1), (17, 0)] {
            await rig.run("const n = document.querySelector('#document p').firstChild; getSelection().setBaseAndExtent(n, \(offset), n, \(min(offset + 2, 19)));")
            let selected = try await rig.value("return getSelection().rangeCount", as: Int.self)
            try #require(selected == 1, "instrument fault: the selection was not set (rangeCount \(selected))")
            let result = await rig.find("cat")
            #expect(result.current == expected, "clause 6.1: expected current \(expected) with the selection starting at offset \(offset), got \(result)")
            #expect(result.count == 3, "clause 6.1: expected 3 matches, got \(result)")
        }
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: property, the current match is the first at or after the selection's start", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func currentProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<120 {
            let text = (0..<Int.random(in: 3...12, using: &rng)).map { _ in ["cat", "car", "cot", "dog", "Cat"].randomElement(using: &rng)! }.joined(separator: " ")
            await rig.show(text)
            let offset = Int.random(in: 0...text.utf16.count, using: &rng)
            await rig.run("const n = document.querySelector('#document p').firstChild; getSelection().setBaseAndExtent(n, \(offset), n, \(min(offset + 1, text.utf16.count)));")
            let query = ["cat", "ca", "o", "d"].randomElement(using: &rng)!
            let matches = FindOracle.literal(text, query: query, matchCase: false, mode: .contains)
            let expected = FindOracle.currentIndex(matches, selectionStart: offset)
            let result = await rig.find(query)
            #expect(result.current == expected && result.count == matches.count, "clause 6.1 (seed \(seed), round \(round)): expected \(matches.count) matches, current \(String(describing: expected)) for \(query.debugDescription) in \(text.debugDescription) with the selection at \(offset), got \(result)")
            let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
            if let expected { #expect(current.map { $0.start } == [matches[expected].start], "clause 6.1 (seed \(seed), round \(round)): expected find-current at \(matches[expected].start), got \(current)") }
        }
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: query \"dog\" gives 0 matches, no current match, no error", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func noMatches() async throws {
        let rig = await PageRig.make()
        await rig.show("cat car cat cot cat")
        let result = await rig.find("dog")
        #expect(result == MarkdownFindResult(count: 0, current: nil, error: nil), "clause 6.1: expected 0 matches, current nil, error nil, got \(result)")
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: must not, finding doesn't select the match or change the selection", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func doesNotSelect() async throws {
        let rig = await PageRig.make()
        await rig.show("cat car cat cot cat")
        _ = await rig.find("cat")
        var selected = try await rig.value("return getSelection().toString()", as: String.self)
        #expect(selected == "", "clause 6.1: expected nothing selected after a find, got \(selected.debugDescription)")
        await rig.run("const n = document.querySelector('#document p').firstChild; getSelection().setBaseAndExtent(n, 8, n, 11);")
        _ = await rig.find("cot")
        selected = try await rig.value("return getSelection().toString()", as: String.self)
        #expect(selected == "cat", "clause 6.1: expected the selection \"cat\" to stay after a find for \"cot\", got \(selected.debugDescription)")
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: a match below the view is revealed with its top a third of the way down", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func revealBelow() async throws {
        let rig = await PageRig.make()
        try await rig.resize(height: 600)
        await rig.show(PageRig.numberedParagraphs(200))
        await rig.run("window.scrollTo(0, 0);")
        let before = try await rig.scrollY()
        try #require(before == 0, "instrument fault: expected scrollY 0, got \(before)")
        let result = await rig.find("p150")
        #expect(result == MarkdownFindResult(count: 1, current: 0, error: nil), "clause 6.1: expected 1 match, current 0, got \(result)")
        let top = try await rig.value("""
            const p = [...document.querySelectorAll('#document > p')].find(e => e.textContent === 'p150');
            const r = document.createRange(); r.selectNodeContents(p); return r.getBoundingClientRect().top;
            """, as: Double.self)
        #expect(abs(top - 200) <= 1, "clause 6.1: expected the match's top 200 (+-1) from the view's top, got \(top)")
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: a match more than 40 px inside the view doesn't scroll the page", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func noScrollInside() async throws {
        let rig = await PageRig.make()
        try await rig.resize(height: 600)
        await rig.show(PageRig.numberedParagraphs(200))
        await rig.run("window.scrollTo(0, 0);")
        let result = await rig.find("p3")
        try #require(result.count > 0, "instrument fault: \"p3\" found nothing")
        let after = try await rig.scrollY()
        #expect(after == 0, "clause 6.1: expected window.scrollY to stay 0 for the match p3, got \(after)")
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: boundary, a match 36 px from the top or bottom scrolls, 44 px doesn't", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func edgeLimit() async throws {
        let rig = await PageRig.make()
        try await rig.resize(height: 600)
        await rig.show(PageRig.numberedParagraphs(200))
        for (name, fromTop, distance, scrolls) in [("top 44", true, 44.0, false), ("top 36", true, 36.0, true), ("bottom 44", false, 44.0, false), ("bottom 36", false, 36.0, true)] {
            _ = await rig.page.find(nil)
            if fromTop { try await rig.place(paragraph: "p100", top: distance) } else { try await rig.place(paragraph: "p100", bottomFromEnd: distance) }
            let placed = try await rig.scrollY()
            let result = await rig.find("p100")
            try #require(result.count == 1, "instrument fault: \"p100\" found \(result)")
            await pause(150)
            let after = try await rig.scrollY()
            let rect = try await rig.textRect(ofParagraph: "p100")
            if scrolls {
                #expect(abs(rect.top - 200) <= 1, "clause 6.1 (\(name)): expected the match's top at 200 after revealing, got \(rect.top)")
            } else {
                #expect(after == placed, "clause 6.1 (\(name)): expected no scroll (scrollY \(placed)), got \(after)")
            }
        }
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: a match above the view is revealed", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func revealAbove() async throws {
        let rig = await PageRig.make()
        try await rig.resize(height: 600)
        await rig.show(PageRig.numberedParagraphs(200))
        await rig.run("window.scrollTo(0, 6000);")
        await pause(150)
        let result = await rig.find("p20")
        try #require(result.count > 0, "instrument fault: \"p20\" found nothing")
        await pause(150)
        let rect = try await rig.textRect(ofParagraph: "p20")
        #expect(abs(rect.top - 200) <= 1, "clause 6.1: expected the match p20's top at 200 after revealing it from above the view, got \(rect.top)")
    }

    // clear-clause: markdown-view#6.1
    // clear-needs: display
    @Test("markdown-view#6.1: the page scrolls only as far as it can", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func scrollsAsFarAsPossible() async throws {
        let rig = await PageRig.make()
        try await rig.resize(height: 600)
        await rig.show(PageRig.numberedParagraphs(200))
        await rig.run("window.scrollTo(0, 0);")
        _ = await rig.find("p1")
        await pause(150)
        let y = try await rig.scrollY()
        #expect(y == 0, "clause 6.1: expected window.scrollY 0 for a match at the very top, got \(y)")
        await rig.run("window.scrollTo(0, 0);")
        _ = await rig.find("p200")
        await pause(150)
        let rect = try await rig.textRect(ofParagraph: "p200")
        let room = try await rig.value("return document.documentElement.scrollHeight - window.innerHeight - window.scrollY", as: Double.self)
        #expect(abs(rect.top - 200) <= 1 || room <= 1, "clause 6.1: expected the match p200 at 200 or the page scrolled to its end, got top \(rect.top) with \(room) left to scroll")
    }
}

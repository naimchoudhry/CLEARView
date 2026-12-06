import AppKit
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@MainActor private func count(_ rig: PageRig, _ query: String, matchCase: Bool = false, regex: Bool = false, mode: MarkdownFindMode = .contains) async -> MarkdownFindResult {
    await rig.find(query, matchCase: matchCase, regex: regex, mode: mode)
}

/// Checks a result and the highlights against the oracle's matches.
@MainActor private func check(_ rig: PageRig, _ result: MarkdownFindResult, _ expected: [FindOracle.Match], _ clause: String, _ context: String) async throws {
    #expect(result.error == nil, "clause \(clause) \(context): expected no error, got \(result)")
    #expect(result.count == expected.count, "clause \(clause) \(context): expected \(expected.count) matches \(expected.map { [$0.start, $0.end] }), got \(result)")
    #expect(result.current == (expected.isEmpty ? nil : 0), "clause \(clause) \(context): expected current \(expected.isEmpty ? "nil" : "0"), got \(result)")
    let ranges = try await rig.highlightRanges(MarkdownPageNames.findHighlight).map { [$0.start, $0.end] }
    #expect(ranges == expected.map { [$0.start, $0.end] }, "clause \(clause) \(context): expected the find highlight over \(expected.map { [$0.start, $0.end] }), got \(ranges)")
}

@Suite("markdown-view: finding, what matches")
@MainActor struct FindMatchingTests {
    // MARK: 6.2 the searched text

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: \"some **bold** text\", query \"bold text\" gives 1 match", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func acrossFormatting() async throws {
        let rig = await PageRig.make()
        await rig.show("some **bold** text")
        let r = await count(rig, "bold text")
        #expect(r.count == 1, "clause 6.2: expected 1 match across the formatting boundary, got \(r)")
    }

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: two paragraphs: \"end start\" gives 0 matches, regular expression \"end\\nstart\" gives 1", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func acrossBlocks() async throws {
        let rig = await PageRig.make()
        await rig.show("end\n\nstart")
        let literal = await count(rig, "end start")
        #expect(literal.count == 0, "clause 6.2: expected 0 matches for \"end start\" across two paragraphs, got \(literal)")
        let regex = await count(rig, "end\\nstart", regex: true)
        #expect(regex.count == 1, "clause 6.2: expected 1 match for the regular expression end\\nstart, got \(regex)")
    }

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: the address of a link isn't searched", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func linkAddress() async throws {
        let rig = await PageRig.make()
        await rig.show("[docs](https://example.com)")
        let r = await count(rig, "example")
        #expect(r.count == 0, "clause 6.2: expected 0 matches for text only in a link's address, got \(r)")
        let shown = await count(rig, "docs")
        #expect(shown.count == 1, "clause 6.2: expected 1 match for the link's text, got \(shown)")
    }

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: text inside noscript isn't searched", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func noscript() async throws {
        let rig = await PageRig.make()
        await rig.show("<div><noscript>secret</noscript>shown</div>")
        let hidden = await count(rig, "secret")
        #expect(hidden.count == 0, "clause 6.2: expected 0 matches for text inside noscript, got \(hidden)")
        let shown = await count(rig, "shown")
        #expect(shown.count == 1, "clause 6.2: expected 1 match for \"shown\", got \(shown)")
    }

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: text inside template isn't searched", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func template() async throws {
        let rig = await PageRig.make()
        await rig.show("<template>\nsecret\n</template>\n\nshown")
        let hidden = await count(rig, "secret")
        #expect(hidden.count == 0, "clause 6.2: expected 0 matches for text inside template, got \(hidden)")
        let shown = await count(rig, "shown")
        #expect(shown.count == 1, "clause 6.2: expected 1 match for \"shown\", got \(shown)")
    }

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: text inside a closed details is searched; its match is counted and stays hidden", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func closedDetails() async throws {
        let rig = await PageRig.make()
        await rig.show("<details>\n<summary>Title</summary>\n\nhidden words\n\n</details>")
        let closed = try await rig.value("const d = document.querySelector('#document details'); return d ? !d.open : false", as: Bool.self)
        try #require(closed, "instrument fault: expected a closed details element in the shown document")
        let r = await count(rig, "hidden")
        #expect(r.count == 1, "clause 6.2: expected 1 match for text inside a closed details, got \(r)")
        #expect(r.error == nil, "clause 6.2: expected no error, got \(r)")
        let ranges = try await rig.highlightRanges(MarkdownPageNames.findHighlight).map { $0.text }
        #expect(ranges == ["hidden"], "clause 6.2: expected the find highlight to hold the match \"hidden\", got \(ranges)")
        let stillClosed = try await rig.value("const d = document.querySelector('#document details'); return d ? !d.open : false", as: Bool.self)
        #expect(stillClosed, "clause 6.2: expected the details element to stay closed (the match stays hidden until it is shown), but it was opened")
    }

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: each table cell is a block: \"a b\" gives 0 matches", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func tableCells() async throws {
        let rig = await PageRig.make()
        await rig.show("| a | b |\n|---|---|\n| 1 | 2 |")
        let r = await count(rig, "a b")
        #expect(r.count == 0, "clause 6.2: expected 0 matches for \"a b\" across two cells, got \(r)")
    }

    // clear-clause: markdown-view#6.2, markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.2: a literal query holding \"\\n\" matches across two blocks, as the searched text has \"\\n\" between them", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func literalBreakAcrossBlocks() async throws {
        let rig = await PageRig.make()
        await rig.show("end\n\nstart")
        let text = try await rig.searchedText()
        try #require(text == "end\nstart", "instrument fault: the searched text is \(text.debugDescription)")
        let r = await count(rig, "end\nstart")
        #expect(r.count == 1 && r.error == nil, "clause 6.2: expected 1 match for the literal query \"end\\nstart\" across two paragraphs, got \(r)")
        let ranges = try await rig.highlightRanges(MarkdownPageNames.findHighlight).map { [$0.start, $0.end] }
        #expect(ranges == [[0, 9]], "clause 6.2: expected the match over [0, 9] of the searched text, got \(ranges)")
    }

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: must not, a literal query with no \"\\n\" never matches across two blocks, whatever the blocks", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func notAcrossBlocks() async throws {
        let rig = await PageRig.make()
        let cases: [(String, String)] = [
            ("one\n\ntwo", "one two"), ("# one\n\ntwo", "one two"), ("- one\n- two", "one two"), ("> one\n\ntwo", "one two"),
            ("one\n\n---\n\ntwo", "one two"), ("one  \ntwo", "one two"), ("<div>one</div><div>two</div>", "onetwo"),
            ("```\none\n```\n\ntwo", "one two"), ("| one | two |\n|---|---|\n| 1 | 2 |", "onetwo"),
        ]
        for (doc, query) in cases {
            await rig.show(doc)
            let r = await count(rig, query)
            #expect(r.count == 0, "clause 6.2: expected 0 matches for \(query.debugDescription) across blocks of \(doc.debugDescription), got \(r)")
        }
    }

    // clear-clause: markdown-view#6.2
    // clear-needs: display
    @Test("markdown-view#6.2: must not, inline formatting never separates text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func formattingDoesNotSeparate() async throws {
        let rig = await PageRig.make()
        for (doc, query) in [("a**b**c", "abc"), ("*x* y", "x y"), ("`code` text", "code text"), ("pre [link](https://e.com) post", "pre link post"), ("one<br>two", "one two")] {
            await rig.show(doc)
            let r = await count(rig, query)
            let expected = doc.contains("<br>") ? 0 : 1
            #expect(r.count == expected, "clause 6.2: expected \(expected) matches for \(query.debugDescription) in \(doc.debugDescription), got \(r)")
        }
    }

    // clear-clause: markdown-view#6.2, markdown-view#6.3, markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.2: property, literal queries over random documents (also across blocks) agree with the oracle on the searched text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func searchedTextProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<120 {
            let doc = FindGenerator.document(&rng)
            await rig.show(doc)
            let text = try await rig.searchedText()
            let query = FindGenerator.query(in: text, &rng)
            let matchCase = Bool.random(using: &rng)
            let expected = FindOracle.literal(text, query: query, matchCase: matchCase, mode: .contains)
            let result = await count(rig, query, matchCase: matchCase)
            try await check(rig, result, expected, "6.2", "(seed \(seed), round \(round), document \(doc.debugDescription), searched text \(text.debugDescription), query \(query.debugDescription), matchCase \(matchCase))")
        }
    }

    // MARK: 6.3 literal matching and case

    // clear-clause: markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.3: \"Cat cAT cat\", query \"cat\" gives 3 matches, with Match Case on 1", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func matchCase() async throws {
        let rig = await PageRig.make()
        await rig.show("Cat cAT cat")
        let off = await count(rig, "cat")
        #expect(off.count == 3, "clause 6.3: expected 3 matches ignoring case, got \(off)")
        let on = await count(rig, "cat", matchCase: true)
        #expect(on.count == 1, "clause 6.3: expected 1 match with Match Case on, got \(on)")
    }

    // clear-clause: markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.3: characters stand for themselves: \".\", \"(x)\" and \"$\" are plain", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func characters() async throws {
        let rig = await PageRig.make()
        for (doc, query, expected) in [("a.b axb", "a.b", 1), ("f(x)", "(x)", 1), ("a$b", "$", 1)] {
            await rig.show(doc)
            let r = await count(rig, query)
            #expect(r.count == expected && r.error == nil, "clause 6.3: expected \(expected) match for \(query.debugDescription) in \(doc.debugDescription), got \(r)")
        }
    }

    // clear-clause: markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.3: \"ÉCOLE école\", query \"école\" gives 2 matches, with Match Case on 1", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func accents() async throws {
        let rig = await PageRig.make()
        await rig.show("ÉCOLE école")
        let off = await count(rig, "école")
        #expect(off.count == 2, "clause 6.3: expected 2 matches ignoring case, got \(off)")
        let on = await count(rig, "école", matchCase: true)
        #expect(on.count == 1, "clause 6.3: expected 1 match with Match Case on, got \(on)")
    }

    // clear-clause: markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.3: \"aaaa\", query \"aa\" gives 2 matches (they don't overlap)", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func nonOverlapping() async throws {
        let rig = await PageRig.make()
        await rig.show("aaaa")
        let r = await count(rig, "aa")
        #expect(r.count == 2, "clause 6.3: expected 2 matches, got \(r)")
        let ranges = try await rig.highlightRanges(MarkdownPageNames.findHighlight).map { [$0.start, $0.end] }
        #expect(ranges == [[0, 2], [2, 4]], "clause 6.3: expected matches at [[0, 2], [2, 4]] from the start, got \(ranges)")
    }

    // clear-clause: markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.3: property, literal queries (with regular expression characters) and Match Case agree with the oracle", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func literalProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        let specials = Array(".*+?()[]{}|^$\\-")
        for round in 0..<120 {
            let pool = Array("abAB éÉñ12_") + specials
            let text = String((0..<Int.random(in: 1...40, using: &rng)).map { _ in pool.randomElement(using: &rng)! })
            // One paragraph of plain words: the text is shown as written, whatever Markdown makes of it, so the
            // searched text is read back from the page.
            await rig.show("<div>" + text.replacingOccurrences(of: "&", with: "") + "</div>")
            let shown = try await rig.searchedText()
            let query = String((0..<Int.random(in: 1...3, using: &rng)).map { _ in pool.randomElement(using: &rng)! })
            let matchCase = Bool.random(using: &rng)
            let expected = FindOracle.literal(shown, query: query, matchCase: matchCase, mode: .contains)
            let result = await count(rig, query, matchCase: matchCase)
            try await check(rig, result, expected, "6.3", "(seed \(seed), round \(round), text \(shown.debugDescription), query \(query.debugDescription), matchCase \(matchCase))")
        }
    }

    // clear-clause: markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.3: must not, no match is ever empty and none overlap", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func neverEmpty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<100 {
            await rig.show(FindGenerator.document(&rng))
            let pattern = FindGenerator.pattern(&rng)
            let regex = Bool.random(using: &rng)
            let result = await count(rig, regex ? pattern : "a", regex: regex)
            let ranges = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
            #expect(ranges.count == result.count, "clause 6.3 (seed \(seed), round \(round)): expected \(result.count) ranges, got \(ranges.count)")
            #expect(ranges.allSatisfy { $0.end > $0.start }, "clause 6.3 (seed \(seed), round \(round), pattern \(pattern.debugDescription)): expected no empty match, got \(ranges)")
            for pair in zip(ranges, ranges.dropFirst()) {
                #expect(pair.0.end <= pair.1.start, "clause 6.3 (seed \(seed), round \(round), pattern \(pattern.debugDescription)): expected no overlap, got \(pair.0) and \(pair.1)")
            }
        }
    }

    // MARK: 6.4 modes

    // clear-clause: markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.4: \"cat concat cats _cat\", query \"cat\": Contains 4, Starts With 2, Ends With 3, Whole Word 1", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func fourModes() async throws {
        let rig = await PageRig.make()
        await rig.show("cat concat cats _cat")
        let text = try await rig.searchedText()
        try #require(text == "cat concat cats _cat", "instrument fault: the searched text is \(text.debugDescription)")
        for (mode, expected) in [(MarkdownFindMode.contains, 4), (.startsWith, 2), (.endsWith, 3), (.wholeWord, 1)] {
            let r = await count(rig, "cat", mode: mode)
            #expect(r.count == expected, "clause 6.4: expected \(expected) matches in mode \(mode), got \(r)")
        }
    }

    // clear-clause: markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.4: \"été2 été\", query \"été\", Whole Word gives 1 match", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func numbersAreWordCharacters() async throws {
        let rig = await PageRig.make()
        await rig.show("été2 été")
        let r = await count(rig, "été", mode: .wholeWord)
        #expect(r.count == 1, "clause 6.4: expected 1 match, got \(r)")
    }

    // clear-clause: markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.4: \"x-ray\", query \"x\", Whole Word gives 1 match", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func hyphenIsNotAWordCharacter() async throws {
        let rig = await PageRig.make()
        await rig.show("x-ray")
        let r = await count(rig, "x", mode: .wholeWord)
        #expect(r.count == 1, "clause 6.4: expected 1 match, got \(r)")
    }

    // clear-clause: markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.4: \"ab12 ab\", regular expression \"ab\\d*\", Whole Word gives 2 matches", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func modeAroundRegularExpression() async throws {
        let rig = await PageRig.make()
        await rig.show("ab12 ab")
        let r = await count(rig, "ab\\d*", regex: true, mode: .wholeWord)
        #expect(r.count == 2, "clause 6.4: expected 2 matches, got \(r)")
        let starts = await count(rig, "b\\d*", regex: true, mode: .startsWith)
        #expect(starts.count == 0, "clause 6.4: expected 0 matches for b\\d* in mode Starts With (a letter comes before each), got \(starts)")
    }

    // clear-clause: markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.4: \"aaa\", query \"aa\": Starts With 1 match at offset 0, Ends With 1 at offset 1, Whole Word 0", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func modeIsPartOfTheSearch() async throws {
        let rig = await PageRig.make()
        await rig.show("aaa")
        let text = try await rig.searchedText()
        try #require(text == "aaa", "instrument fault: the searched text is \(text.debugDescription)")
        for (mode, expected) in [(MarkdownFindMode.startsWith, [[0, 2]]), (.endsWith, [[1, 3]]), (.wholeWord, [])] {
            let r = await count(rig, "aa", mode: mode)
            #expect(r.count == expected.count && r.error == nil, "clause 6.4: expected \(expected.count) matches in mode \(mode), got \(r)")
            let ranges = try await rig.highlightRanges(MarkdownPageNames.findHighlight).map { [$0.start, $0.end] }
            #expect(ranges == expected, "clause 6.4: expected the matches \(expected) in mode \(mode), got \(ranges)")
        }
    }

    // clear-clause: markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.4: with a regular expression, where the longest match fails the mode a shorter one that meets it is found", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func shorterMatch() async throws {
        let rig = await PageRig.make()
        // Ends With: "ab -" has the word character "x" after it; "ab " has "-", which isn't one.
        await rig.show("ab -x")
        let ends = await count(rig, "ab[ -]*", regex: true, mode: .endsWith)
        let endRanges = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        #expect(ends.count == 1 && endRanges.map { $0.text } == ["ab "], "clause 6.4: expected 1 match \"ab \" in mode Ends With, got \(ends), highlights \(endRanges)")
        // Whole Word: "ab12" has "x" after it, "ab1" has "2", "ab" has "1": none meets the mode, so the search goes
        // on to the later "ab1".
        await rig.show("ab12x ab1")
        let whole = await count(rig, "ab\\d*", regex: true, mode: .wholeWord)
        let wholeRanges = try await rig.highlightRanges(MarkdownPageNames.findHighlight).map { [$0.start, $0.end] }
        #expect(whole.count == 1 && wholeRanges == [[6, 9]], "clause 6.4: expected 1 match over [6, 9] in mode Whole Word, got \(whole), highlights \(wholeRanges)")
    }

    // clear-clause: markdown-view#6.4, markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.4: property, the four modes agree with the oracle (literal queries, overlapping ones included)", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func modesProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<150 {
            // Repeated letters make queries such as "aa" and "aba" that can overlap themselves, where a candidate
            // that fails the mode leaves room for a later one.
            let pool = Array("aaabAB éÉñ12_-.")
            let text = String((0..<Int.random(in: 1...40, using: &rng)).map { _ in pool.randomElement(using: &rng)! })
            await rig.show("<div>" + text + "</div>")
            let shown = try await rig.searchedText()
            let matchCase = Bool.random(using: &rng)
            let query = String((0..<Int.random(in: 1...3, using: &rng)).map { _ in pool.randomElement(using: &rng)! })
            let mode = MarkdownFindMode.allCases.randomElement(using: &rng)!
            let expected = FindOracle.literal(shown, query: query, matchCase: matchCase, mode: mode)
            let result = await count(rig, query, matchCase: matchCase, mode: mode)
            try await check(rig, result, expected, "6.4", "(seed \(seed), round \(round), text \(shown.debugDescription), query \(query.debugDescription), matchCase \(matchCase), mode \(mode))")
        }
    }

    // clear-clause: markdown-view#6.4, markdown-view#6.5
    // clear-needs: display
    @Test("markdown-view#6.4: property, the modes look around the whole regular expression and agree with the oracle", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func modesRegexProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<150 {
            let pool = Array("aabAB é12_-. ")
            let text = String((0..<Int.random(in: 1...40, using: &rng)).map { _ in pool.randomElement(using: &rng)! })
            await rig.show("<div>" + text + "</div>")
            let shown = try await rig.searchedText()
            let pattern = FindGenerator.modePattern(&rng)
            let matchCase = Bool.random(using: &rng)
            let mode = MarkdownFindMode.allCases.randomElement(using: &rng)!
            guard let expected = FindOracle.regex(shown, pattern: pattern, matchCase: matchCase, mode: mode) else {
                Issue.record("instrument fault: the oracle rejects the generated pattern \(pattern.debugDescription) (seed \(seed), round \(round))")
                continue
            }
            let result = await count(rig, pattern, matchCase: matchCase, regex: true, mode: mode)
            try await check(rig, result, expected, "6.4", "(seed \(seed), round \(round), text \(shown.debugDescription), pattern \(pattern.debugDescription), matchCase \(matchCase), mode \(mode))")
        }
    }

    // MARK: 6.5 regular expressions

    // clear-clause: markdown-view#6.5
    // clear-needs: display
    @Test("markdown-view#6.5: \"a1 b22\", regular expression \"[a-z]\\d+\" gives 2 matches", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func regexBasic() async throws {
        let rig = await PageRig.make()
        await rig.show("a1 b22")
        let r = await count(rig, "[a-z]\\d+", regex: true)
        #expect(r.count == 2 && r.error == nil, "clause 6.5: expected 2 matches, got \(r)")
    }

    // clear-clause: markdown-view#6.5
    // clear-needs: display
    @Test("markdown-view#6.5: two paragraphs \"cat\" and \"dog cat\": \"^cat\" gives 1 match, \"cat$\" gives 2", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func anchors() async throws {
        let rig = await PageRig.make()
        await rig.show("cat\n\ndog cat")
        let start = await count(rig, "^cat", regex: true)
        #expect(start.count == 1, "clause 6.5: expected 1 match for ^cat, got \(start)")
        let end = await count(rig, "cat$", regex: true)
        #expect(end.count == 2, "clause 6.5: expected 2 matches for cat$, got \(end)")
    }

    // clear-clause: markdown-view#6.5
    // clear-needs: display
    @Test("markdown-view#6.5: an invalid regular expression gives no matches and JavaScript's error; with it off, \"(\" is a plain query", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func invalid() async throws {
        let rig = await PageRig.make()
        await rig.show("f(x)")
        let on = await count(rig, "(", regex: true)
        #expect(on.count == 0 && on.current == nil, "clause 6.5: expected 0 matches and no current match, got \(on)")
        #expect(on.error?.hasPrefix("Invalid regular expression") == true, "clause 6.5: expected an error starting \"Invalid regular expression\", got \(String(describing: on.error))")
        let off = await count(rig, "(")
        #expect(off.count == 1 && off.error == nil, "clause 6.5: expected 1 match with Regular Expression off, got \(off)")
    }

    // clear-clause: markdown-view#6.5
    // clear-needs: display
    @Test("markdown-view#6.5: an invalid regular expression removes the highlights", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func invalidRemovesHighlights() async throws {
        let rig = await PageRig.make()
        await rig.show("cat cat (")
        _ = await count(rig, "cat")
        let before = try await rig.highlightRanges(MarkdownPageNames.findHighlight).count
        try #require(before == 2, "instrument fault: expected 2 highlighted ranges, got \(before)")
        let r = await count(rig, "(", regex: true)
        #expect(r.error != nil, "clause 6.5: expected an error, got \(r)")
        let find = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(find.isEmpty && current.isEmpty, "clause 6.5: expected no highlights after an invalid expression, got find \(find), find-current \(current)")
    }

    // clear-clause: markdown-view#6.5, markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.5: query \")(\" with Ends With gives 0 matches, no current match and an error starting \"Invalid regular expression\"", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func invalidOnItsOwn() async throws {
        let rig = await PageRig.make()
        await rig.show("cat a)(b ()")
        let first = await count(rig, "cat")
        try #require(first.count == 1, "instrument fault: expected 1 match of \"cat\" before the invalid query, got \(first)")
        let r = await count(rig, ")(", regex: true, mode: .endsWith)
        #expect(r.count == 0 && r.current == nil, "clause 6.5: expected 0 matches and no current match for \")(\" with Ends With, got \(r)")
        #expect(r.error?.hasPrefix("Invalid regular expression") == true, "clause 6.5: expected an error starting \"Invalid regular expression\" for \")(\" with Ends With (the mode's brackets don't make it valid), got \(String(describing: r.error))")
        let find = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(find.isEmpty && current.isEmpty, "clause 6.5: expected the highlights removed, got find \(find), find-current \(current)")
    }

    // clear-clause: markdown-view#6.5, markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.5: regression, \"[}c\" is invalid in every mode (fuzz seed 923833504439697159, round 259: Ends With gave matches)", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func invalidInEveryMode() async throws {
        let rig = await PageRig.make()
        // The fuzz round's document, and one with "}" and "c" to match if the mode's brackets closed the class.
        for doc in ["\n\n\n\n\n> quote", "c }c cat"] {
            await rig.show(doc, at: "a.md")
            for mode in MarkdownFindMode.allCases {
                for matchCase in [false, true] {
                    let r = await count(rig, "[}c", matchCase: matchCase, regex: true, mode: mode)
                    #expect(r.count == 0 && r.current == nil && r.error?.hasPrefix("Invalid regular expression") == true, "clause 6.5: expected no matches and an error starting \"Invalid regular expression\" for \"[}c\" in \(doc.debugDescription), mode \(mode), matchCase \(matchCase), got \(r)")
                    let find = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
                    #expect(find.isEmpty, "clause 6.5: expected no highlights for \"[}c\" in mode \(mode), got \(find)")
                }
            }
        }
    }

    // clear-clause: markdown-view#6.5, markdown-view#6.4
    // clear-needs: display
    @Test("markdown-view#6.5: property, in every mode a query is an error exactly when JavaScript rejects it on its own, with JavaScript's error for it", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func validOnItsOwnProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        await rig.show("cat (c) [a] {2} a|b c? x-ray _c\n\n}c ]c c)( ab12", at: "a.md")
        var rejected = 0
        for round in 0..<150 {
            let query = FindGenerator.bracketQuery(&rng)
            let mode = MarkdownFindMode.allCases.randomElement(using: &rng)!
            let matchCase = Bool.random(using: &rng)
            let error = try await FindFuzzTests.jsError(rig, query)
            let r = await count(rig, query, matchCase: matchCase, regex: true, mode: mode)
            let context = "(seed \(seed), round \(round), query \(query.debugDescription), mode \(mode), matchCase \(matchCase), JavaScript's error for it alone: \(error ?? "none"))"
            if let error {
                rejected += 1
                #expect(r.count == 0 && r.current == nil && r.error == error, "clause 6.5 \(context): expected no matches, no current match and the error \(error.debugDescription), got \(r)")
                #expect(r.error?.hasPrefix("Invalid regular expression") == true, "clause 6.5 \(context): expected an error starting \"Invalid regular expression\", got \(r)")
                let find = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
                #expect(find.isEmpty, "clause 6.5 \(context): expected no highlights, got \(find)")
            } else {
                #expect(r.error == nil, "clause 6.5 \(context): expected no error, got \(r)")
            }
        }
        #expect(rejected >= 20, "instrument fault: only \(rejected) of 150 generated queries were invalid (seed \(seed))")
    }

    // clear-clause: markdown-view#6.5
    // clear-needs: display
    @Test("markdown-view#6.5: \"axxb\", regular expression \"x*\" gives 1 match, whose text is \"xx\"", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func emptyMatchesSkipped() async throws {
        let rig = await PageRig.make()
        await rig.show("axxb")
        let r = await count(rig, "x*", regex: true)
        #expect(r.count == 1, "clause 6.5: expected 1 match, got \(r)")
        let ranges = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        #expect(ranges.map { $0.text } == ["xx"], "clause 6.5: expected the match text \"xx\", got \(ranges.map { $0.text })")
    }

    // clear-clause: markdown-view#6.5
    // clear-needs: display
    @Test("markdown-view#6.5: the u flag: \\p{L}+ and \\u{1F600} are read as Unicode escapes", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func unicodeFlag() async throws {
        let rig = await PageRig.make()
        await rig.show("été 😀 x")
        let letters = await count(rig, "\\p{L}+", regex: true)
        #expect(letters.count == 2 && letters.error == nil, "clause 6.5: expected 2 matches for \\p{L}+ (the u flag), got \(letters)")
        let emoji = await count(rig, "\\u{1F600}", regex: true)
        #expect(emoji.count == 1 && emoji.error == nil, "clause 6.5: expected 1 match for \\u{1F600} (the u flag), got \(emoji)")
    }

    // clear-clause: markdown-view#6.5, markdown-view#6.3
    // clear-needs: display
    @Test("markdown-view#6.5: property, random regular expressions agree with the oracle, Match Case on and off", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func regexProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<150 {
            let doc = FindGenerator.document(&rng)
            await rig.show(doc)
            let text = try await rig.searchedText()
            let pattern = FindGenerator.pattern(&rng)
            let matchCase = Bool.random(using: &rng)
            guard let expected = FindOracle.regex(text, pattern: pattern, matchCase: matchCase, mode: .contains) else { continue }
            let result = await count(rig, pattern, matchCase: matchCase, regex: true)
            try await check(rig, result, expected, "6.5", "(seed \(seed), round \(round), searched text \(text.debugDescription), pattern \(pattern.debugDescription), matchCase \(matchCase))")
        }
    }
}

import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#8.2-8.5: matching", .timeLimit(.minutes(1)))
struct SearchMatchingTests {

    // MARK: 8.2

    // clear-clause: project-files#8.2
    @Test("project-files#8.2: example, Cat cAT cat, Match Case off and on")
    func example82a() async throws {
        try await expectHits("8.2", query("cat"), files: [("a.md", "Cat cAT cat")], expected: [Hit("a.md", 1, "Cat cAT cat", [0..<3, 4..<7, 8..<11])])
        try await expectHits("8.2", query("cat", matchCase: true), files: [("a.md", "Cat cAT cat")], expected: [Hit("a.md", 1, "Cat cAT cat", [8..<11])])
    }

    // clear-clause: project-files#8.2
    @Test("project-files#8.2: example, a.b and (x) stand for themselves")
    func example82b() async throws {
        try await expectHits("8.2", query("a.b"), files: [("a.md", "a.b axb")], expected: [Hit("a.md", 1, "a.b axb", [0..<3])])
        try await expectHits("8.2", query("(x)"), files: [("a.md", "f(x)")], expected: [Hit("a.md", 1, "f(x)", [1..<4])])
    }

    // clear-clause: project-files#8.2
    @Test("project-files#8.2: example, ÉCOLE école")
    func example82c() async throws {
        try await expectHits("8.2", query("école"), files: [("a.md", "ÉCOLE école")], expected: [Hit("a.md", 1, "ÉCOLE école", [0..<5, 6..<11])])
        try await expectHits("8.2", query("école", matchCase: true), files: [("a.md", "ÉCOLE école")], expected: [Hit("a.md", 1, "ÉCOLE école", [6..<11])])
    }

    // clear-clause: project-files#8.2
    @Test("project-files#8.2: Match Case off finds the other case of the query as well, Match Case on only the same case")
    func caseBothWays() async throws {
        try await expectHits("8.2", query("CaT"), files: [("a.md", "cat CAT cAt")], expected: [Hit("a.md", 1, "cat CAT cAt", [0..<3, 4..<7, 8..<11])])
        try await expectHits("8.2", query("CaT", matchCase: true), files: [("a.md", "cat CAT cAt CaT")], expected: [Hit("a.md", 1, "cat CAT cAt CaT", [12..<15])])
        try await expectHits("8.2", query("CaT", matchCase: true), files: [("a.md", "cat CAT")], expected: [])
    }

    // clear-clause: project-files#8.2
    @Test("project-files#8.2: Must, with Regular Expression off every character stands for itself (metacharacters, backslash, brackets)")
    func literalMetacharacters() async throws {
        try await expectHits("8.2", query("a*"), files: [("a.md", "aaa a*")], expected: [Hit("a.md", 1, "aaa a*", [4..<6])])
        try await expectHits("8.2", query("[ab]"), files: [("a.md", "a [ab] b")], expected: [Hit("a.md", 1, "a [ab] b", [2..<6])])
        try await expectHits("8.2", query("\\d"), files: [("a.md", "1 \\d")], expected: [Hit("a.md", 1, "1 \\d", [2..<4])])
        try await expectHits("8.2", query("^a$"), files: [("a.md", "a\n^a$")], expected: [Hit("a.md", 2, "^a$", [0..<3])])
        try await expectHits("8.2", query("a|b"), files: [("a.md", "a b a|b")], expected: [Hit("a.md", 1, "a b a|b", [4..<7])])
    }

    // clear-clause: project-files#8.2
    @Test("project-files#8.2: property, literal queries with every option agree with the oracle")
    func propertyLiteral() async throws {
        let seed = AuditSeed.current()
        let failures = try await propertyMismatches(seed: seed, regex: false, modes: [.contains], matchCases: [false, true])
        #expect(failures.isEmpty, "clause 8.2: CLEAR_SEED=\(seed), \(failures.count) mismatches, first: \(failures.prefix(3))")
    }

    // MARK: 8.3

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: example, cat concat cats _cat in the four modes")
    func example83a() async throws {
        let text = "cat concat cats _cat"
        let expected: [(ProjectSearchMode, [Range<Int>])] = [
            (.contains, [0..<3, 7..<10, 11..<14, 17..<20]),
            (.startsWith, [0..<3, 11..<14]),
            (.endsWith, [0..<3, 7..<10, 17..<20]),
            (.wholeWord, [0..<3]),
        ]
        for (mode, ranges) in expected {
            try await expectHits("8.3 (\(mode))", query("cat", mode: mode), files: [("a.md", text)], expected: [Hit("a.md", 1, text, ranges)])
        }
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: example, a number is a word character (été2 été)")
    func example83b() async throws {
        try await expectHits("8.3", query("été", mode: .wholeWord), files: [("a.md", "été2 été")], expected: [Hit("a.md", 1, "été2 été", [5..<8])])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: example, - is not a word character (x-ray)")
    func example83c() async throws {
        try await expectHits("8.3", query("x", mode: .wholeWord), files: [("a.md", "x-ray")], expected: [Hit("a.md", 1, "x-ray", [0..<1])])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: example, ab\\d* as a regular expression, Whole Word")
    func example83d() async throws {
        try await expectHits("8.3", query("ab\\d*", regex: true, mode: .wholeWord), files: [("a.md", "ab12 ab")], expected: [Hit("a.md", 1, "ab12 ab", [0..<4, 5..<7])])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: example, aaa searched for aa: Starts With [0..<2], Ends With [1..<3], Whole Word no match")
    func example83e() async throws {
        try await expectHits("8.3 (startsWith)", query("aa", mode: .startsWith), files: [("a.md", "aaa")], expected: [Hit("a.md", 1, "aaa", [0..<2])])
        try await expectHits("8.3 (endsWith)", query("aa", mode: .endsWith), files: [("a.md", "aaa")], expected: [Hit("a.md", 1, "aaa", [1..<3])])
        try await expectHits("8.3 (wholeWord)", query("aa", mode: .wholeWord), files: [("a.md", "aaa")], expected: [])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: example, abc searched for \\w\\w as a regular expression, Ends With")
    func example83f() async throws {
        try await expectHits("8.3", query("\\w\\w", regex: true, mode: .endsWith), files: [("a.md", "abc")], expected: [Hit("a.md", 1, "abc", [1..<3])])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: Must, the mode is part of the search: where the query's text fails it, the search goes on to a later, shorter or other match")
    func searchGoesOn() async throws {
        // Later: a literal that overlaps itself, the first place it is found failing the mode.
        try await expectHits("8.3", query("aba", mode: .endsWith), files: [("a.md", "ababa")], expected: [Hit("a.md", 1, "ababa", [2..<5])])
        try await expectHits("8.3", query("a-a", mode: .startsWith), files: [("a.md", "xa-a-a")], expected: [Hit("a.md", 1, "xa-a-a", [3..<6])])
        try await expectHits("8.3", query("a a", mode: .wholeWord), files: [("a.md", "xa a a")], expected: [Hit("a.md", 1, "xa a a", [3..<6])])
        try await expectHits("8.3", query("AA", mode: .endsWith), files: [("a.md", "aAa")], expected: [Hit("a.md", 1, "aAa", [1..<3])])
        try await expectHits("8.3", query("aa", regex: true, mode: .endsWith), files: [("a.md", "aaa")], expected: [Hit("a.md", 1, "aaa", [1..<3])])
        // Shorter: x- fails Ends With before r, and x, before -, doesn't.
        try await expectHits("8.3", query("x-?", regex: true, mode: .endsWith), files: [("a.md", "x-ray")], expected: [Hit("a.md", 1, "x-ray", [0..<1])])
        // Another branch: ab fails Whole Word in abc, so abc is tried.
        try await expectHits("8.3", query("ab|abc", regex: true, mode: .wholeWord), files: [("a.md", "abc")], expected: [Hit("a.md", 1, "abc", [0..<3])])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: the mode goes around the query as a lookbehind and a lookahead do, so the query's own groups keep their numbers")
    func modeKeepsTheQuerysGroups() async throws {
        let expected: [(ProjectSearchMode, [Range<Int>])] = [
            (.contains, [0..<2, 3..<5]),
            (.startsWith, [0..<2, 3..<5]),
            (.endsWith, [0..<2, 4..<6]),
            (.wholeWord, [0..<2]),
        ]
        for (mode, ranges) in expected {
            try await expectHits("8.3 (\(mode))", query("(a)\\1", regex: true, mode: mode), files: [("a.md", "aa aaa")], expected: [Hit("a.md", 1, "aa aaa", ranges)])
        }
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: a word character is a letter or a number of any kind or script, or _; marks, other connectors, joiners and symbols are not, whatever Match Case")
    func wordCharacters() async throws {
        // Letters: modifier, titlecase, other (Arabic); numbers: other (²), letter (Roman twelve), a decimal digit outside the BMP.
        let word = ["\u{02B0}", "\u{01C5}", "\u{0627}", "\u{00B2}", "\u{216B}", "\u{1D7D9}"]
        // Marks: two non-spacing (U+0345 folds to a letter, ι), a spacing one, an enclosing one; a connector other than _;
        // the zero-width joiner; an emoji.
        let notWord = ["\u{0301}", "\u{0345}", "\u{0903}", "\u{20DD}", "\u{203F}", "\u{200D}", "\u{1F600}"]
        let pieces = word.map { ($0, false) } + notWord.map { ($0, true) }
        for matchCase in [false, true] {
            try await expectHits("8.3 (matchCase \(matchCase))", query("cafe", matchCase: matchCase, mode: .wholeWord), files: [("a.md", "cafe\u{0301}")],
                                 expected: [Hit("a.md", 1, "cafe\u{0301}", [0..<4])])
            var after = "", before = ""
            var afterExpected: [Range<Int>] = [], beforeExpected: [Range<Int>] = []
            for (piece, found) in pieces {
                if !after.isEmpty { after += " "; before += " " }
                let a = after.utf16.count
                after += "cat" + piece
                if found { afterExpected.append(a..<a + 3) }
                before += piece
                let b = before.utf16.count
                before += "cat"
                if found { beforeExpected.append(b..<b + 3) }
            }
            try await expectHits("8.3 (endsWith, matchCase \(matchCase))", query("cat", matchCase: matchCase, mode: .endsWith), files: [("a.md", after)],
                                 expected: [Hit("a.md", 1, after, afterExpected)])
            try await expectHits("8.3 (startsWith, matchCase \(matchCase))", query("cat", matchCase: matchCase, mode: .startsWith), files: [("a.md", before)],
                                 expected: [Hit("a.md", 1, before, beforeExpected)])
        }
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: Starts With finds no match that has a word character (letter of any script, digit, _) just before it")
    func startsWithMustNot() async throws {
        let pieces: [(prefix: String, keep: Bool)] = [("日", false), ("Б", false), ("3", false), ("_", false), ("٣", false), ("a", false),
                                                     ("-", true), ("(", true), ("", true)]
        var text = ""
        var expected: [Range<Int>] = []
        for piece in pieces {
            if !text.isEmpty { text += " " }
            text += piece.prefix
            let start = text.utf16.count
            text += "cat"
            if piece.keep { expected.append(start..<start + 3) }
        }
        try await expectHits("8.3", query("cat", mode: .startsWith), files: [("a.md", text)], expected: [Hit("a.md", 1, text, expected)])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: Ends With finds no match that has a word character just after it")
    func endsWithMustNot() async throws {
        let pieces: [(suffix: String, keep: Bool)] = [("日", false), ("Б", false), ("3", false), ("_", false), ("٣", false), ("s", false),
                                                     ("-", true), (")", true), ("", true)]
        var text = ""
        var expected: [Range<Int>] = []
        for piece in pieces {
            if !text.isEmpty { text += " " }
            let start = text.utf16.count
            text += "cat" + piece.suffix
            if piece.keep { expected.append(start..<start + 3) }
        }
        try await expectHits("8.3", query("cat", mode: .endsWith), files: [("a.md", text)], expected: [Hit("a.md", 1, text, expected)])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: Whole Word needs both sides free, at the line's start and end too, and not across lines")
    func wholeWordEdges() async throws {
        try await expectHits("8.3", query("cat", mode: .wholeWord), files: [("a.md", "cat\ncat dog\ndog cat\nconcat\ncats")],
                             expected: [Hit("a.md", 1, "cat", [0..<3]), Hit("a.md", 2, "cat dog", [0..<3]), Hit("a.md", 3, "dog cat", [4..<7])])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: the mode applies around the whole regular expression, not to one branch")
    func modeAroundWholePattern() async throws {
        try await expectHits("8.3", query("a|b", regex: true, mode: .wholeWord), files: [("a.md", "ab a")], expected: [Hit("a.md", 1, "ab a", [3..<4])])
        try await expectHits("8.3", query("a|bc", regex: true, mode: .startsWith), files: [("a.md", "xbc a")], expected: [Hit("a.md", 1, "xbc a", [4..<5])])
        try await expectHits("8.3", query("ab|b", regex: true, mode: .endsWith), files: [("a.md", "abc b")], expected: [Hit("a.md", 1, "abc b", [4..<5])])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: a mode combines with Match Case")
    func modeWithMatchCase() async throws {
        try await expectHits("8.3", query("Cat", matchCase: true, mode: .wholeWord), files: [("a.md", "cat Cat Cats")], expected: [Hit("a.md", 1, "cat Cat Cats", [4..<7])])
        try await expectHits("8.3", query("CAT", mode: .wholeWord), files: [("a.md", "cat Cat Cats")], expected: [Hit("a.md", 1, "cat Cat Cats", [0..<3, 4..<7])])
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: property, literal queries in every mode agree with the oracle")
    func propertyModes() async throws {
        let seed = AuditSeed.current()
        let failures = try await propertyMismatches(seed: seed, regex: false, modes: ProjectSearchMode.allCases, matchCases: [false, true])
        #expect(failures.isEmpty, "clause 8.3: CLEAR_SEED=\(seed), \(failures.count) mismatches, first: \(failures.prefix(3))")
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: property, regular-expression queries in every mode agree with the oracle")
    func propertyRegexModes() async throws {
        let seed = AuditSeed.current()
        let failures = try await propertyMismatches(seed: seed, regex: true, modes: ProjectSearchMode.allCases, matchCases: [false, true])
        #expect(failures.isEmpty, "clause 8.3: CLEAR_SEED=\(seed), \(failures.count) mismatches, first: \(failures.prefix(3))")
    }

    // clear-clause: project-files#8.3
    @Test("project-files#8.3: property, where the query's text fails the mode the search goes on: overlapping literals and backtracking patterns in dense text agree with the oracle")
    func propertySearchGoesOn() async throws {
        let seed = AuditSeed.current()
        let literal = try await propertyMismatches(seed: seed, count: 100, regex: false, modes: ProjectSearchMode.allCases, matchCases: [false, true],
                                                   queries: SearchGen.overlappingLiterals, makeText: SearchGen.runOnText)
        let regex = try await propertyMismatches(seed: seed, count: 100, regex: true, modes: ProjectSearchMode.allCases, matchCases: [false, true],
                                                 queries: SearchGen.backtrackingPatterns,
                                                 makeText: { g, _ in SearchGen.text(&g, pieces: SearchGen.densePieces, maxPieces: 24) })
        let failures = literal + regex
        #expect(failures.isEmpty, "clause 8.3: CLEAR_SEED=\(seed), \(failures.count) mismatches, first: \(failures.prefix(3))")
    }

    // MARK: 8.4

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: example, ^ and $ match at each line's start and end")
    func example84a() async throws {
        try await expectHits("8.4", query("^cat", regex: true), files: [("a.md", "cat\ndog cat")], expected: [Hit("a.md", 1, "cat", [0..<3])])
        try await expectHits("8.4", query("cat$", regex: true), files: [("a.md", "cat\ndog cat")],
                             expected: [Hit("a.md", 1, "cat", [0..<3]), Hit("a.md", 2, "dog cat", [4..<7])])
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: example, [a-z]\\d+")
    func example84b() async throws {
        try await expectHits("8.4", query("[a-z]\\d+", regex: true), files: [("a.md", "a1 b22")], expected: [Hit("a.md", 1, "a1 b22", [0..<2, 3..<6])])
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: example, ( throws .invalidPattern with Regular Expression on, and is searched for as written with it off")
    func example84c() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "f(x)\nplain")])
        let answer = try #require(await searchBounded(query("(", regex: true), listed), "clause 8.4: no answer within 10 s")
        #expect(answer.failure == .invalidPattern, "clause 8.4: expected .invalidPattern, got \(answer)")
        try await expectHits("8.4", query("("), files: [("a.md", "f(x)\nplain")], expected: [Hit("a.md", 1, "f(x)", [1..<2])])
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: example, CAT with Match Case off finds cat, with Match Case on it doesn't (regular expression)")
    func example84d() async throws {
        try await expectHits("8.4", query("CAT", regex: true), files: [("a.md", "cat")], expected: [Hit("a.md", 1, "cat", [0..<3])])
        try await expectHits("8.4", query("CAT", matchCase: true, regex: true), files: [("a.md", "cat")], expected: [])
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: example, )( with Ends With throws .invalidPattern (the mode's brackets don't make it valid)")
    func example84e() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", ")(\na)(b")])
        let answer = try #require(await searchBounded(query(")(", regex: true, mode: .endsWith), listed), "clause 8.4: no answer within 10 s")
        #expect(answer.failure == .invalidPattern, "clause 8.4: expected .invalidPattern, got \(answer)")
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: example, (?x)a #b in a b: Contains finds [0..<1], Starts With throws .invalidPattern")
    func example84f() async throws {
        try await expectHits("8.4", query("(?x)a #b", regex: true), files: [("a.md", "a b")], expected: [Hit("a.md", 1, "a b", [0..<1])])
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "a b")])
        let answer = try #require(await searchBounded(query("(?x)a #b", regex: true, mode: .startsWith), listed), "clause 8.4: no answer within 10 s")
        #expect(answer.failure == .invalidPattern, "clause 8.4: expected .invalidPattern, got \(answer)")
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: Must, a query valid on its own but not with the mode around it throws .invalidPattern in every mode but Contains, which searches it")
    func validAloneButNotWithTheMode() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "a b")])
        // A free-spacing comment, or a \Q quote with no \E, runs to the end of the pattern and takes in the mode's closing
        // bracket, in Ends With and Whole Word as in Starts With (the example's reason).
        for pattern in ["(?x)a #b", "(?x)a#", "\\Qa", "a\\Q"] {
            #expect(SearchOracle.isValidPattern(pattern), "instrument fault: \(pattern) is not valid for NSRegularExpression on its own")
            for matchCase in [false, true] {
                for mode in ProjectSearchMode.allCases {
                    let q = query(pattern, matchCase: matchCase, regex: true, mode: mode)
                    let answer = try #require(await searchBounded(q, listed), "clause 8.4: no answer within 10 s for \(q)")
                    if mode == .contains {
                        let expected = [Hit("a.md", 1, "a b", [0..<1])]
                        #expect(answer.success.map(flattenResults) == expected, "clause 8.4: \(q): expected \(expected), got \(answer)")
                    } else {
                        #expect(answer.failure == .invalidPattern, "clause 8.4: \(q): expected .invalidPattern, got \(answer)")
                    }
                }
            }
        }
    }

    // clear-clause: project-files#8.4, project-files#8.7
    @Test("project-files#8.4: an invalid query throws .invalidPattern even with no file to search, or none that can be read")
    func invalidWithoutFiles() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let missing = [projectFile(sandbox, "gone.md")]
        for q in [query("(", regex: true), query(")(", regex: true, mode: .endsWith), query("(?x)a #b", regex: true, mode: .wholeWord)] {
            for files in [[], missing] {
                let answer = try #require(await searchBounded(q, files), "clause 8.4: no answer within 10 s for \(q)")
                #expect(answer.failure == .invalidPattern, "clause 8.4: \(q) with \(files.count) files, none readable: expected .invalidPattern, got \(answer)")
            }
        }
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: every invalid pattern throws .invalidPattern, in every mode and Match Case setting")
    func invalidPatterns() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "cat (x) [y] a* )( )(1 a)(b"), ("b.md", "cat")])
        // `)(`, `)(1` and `a)(b` are valid with a mode's brackets around them, but not on their own.
        for pattern in ["(", ")", "[", "*", "+a", "a{2,1}", "\\", "(?<n", "[b-a]", "(?z)", "a**", ")(", ")(1", "a)(b"] {
            #expect(!SearchOracle.isValidPattern(pattern), "instrument fault: \(pattern) is valid for NSRegularExpression")
            for mode in ProjectSearchMode.allCases {
                for matchCase in [false, true] {
                    let q = query(pattern, matchCase: matchCase, regex: true, mode: mode)
                    let answer = try #require(await searchBounded(q, listed), "clause 8.4: no answer within 10 s for \(pattern)")
                    #expect(answer.failure == .invalidPattern, "clause 8.4: \(q): expected .invalidPattern, got \(answer)")
                }
            }
        }
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: Must, the query is an ICU regular expression: inline flags, lookahead, classes and alternation work")
    func icuFeatures() async throws {
        try await expectHits("8.4", query("(?i)A", matchCase: true, regex: true), files: [("a.md", "a A b")], expected: [Hit("a.md", 1, "a A b", [0..<1, 2..<3])])
        try await expectHits("8.4", query("a(?=b)", regex: true), files: [("a.md", "ab ac")], expected: [Hit("a.md", 1, "ab ac", [0..<1])])
        // The F of eF is an uppercase letter too, and Contains finds it inside a word.
        try await expectHits("8.4", query("\\p{Lu}\\w*", matchCase: true, regex: true), files: [("a.md", "ab Cd eF")], expected: [Hit("a.md", 1, "ab Cd eF", [3..<5, 7..<8])])
        try await expectHits("8.4", query("cat|dog", regex: true), files: [("a.md", "a dog, a cat")], expected: [Hit("a.md", 1, "a dog, a cat", [2..<5, 9..<12])])
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: Must, each line is searched on its own: ^ and $ never match at a line break inside the text, nothing spans lines")
    func linesOnTheirOwn() async throws {
        try await expectHits("8.4", query("^$", regex: true), files: [("a.md", "a\n\nb")], expected: [])
        try await expectHits("8.4", query("a$\\nb", regex: true), files: [("a.md", "a\nb")], expected: [])
        try await expectHits("8.4", query("a\\s+b", regex: true), files: [("a.md", "a\nb\r\na\r\nb\rb a b")], expected: [Hit("a.md", 5, "b a b", [2..<5])])
        try await expectHits("8.4", query("b$", regex: true), files: [("a.md", "ab\r\nab\rab")],
                             expected: [Hit("a.md", 1, "ab", [1..<2]), Hit("a.md", 2, "ab", [1..<2]), Hit("a.md", 3, "ab", [1..<2])])
        try await expectHits("8.4", query("^a", regex: true), files: [("a.md", "ab\r\nab\rab\nba")],
                             expected: [Hit("a.md", 1, "ab", [0..<1]), Hit("a.md", 2, "ab", [0..<1]), Hit("a.md", 3, "ab", [0..<1])])
    }

    // clear-clause: project-files#8.4
    @Test("project-files#8.4: property, regular-expression queries agree with the oracle on generated files")
    func propertyRegex() async throws {
        let seed = AuditSeed.current()
        let failures = try await propertyMismatches(seed: seed, regex: true, modes: [.contains], matchCases: [false, true])
        #expect(failures.isEmpty, "clause 8.4: CLEAR_SEED=\(seed), \(failures.count) mismatches, first: \(failures.prefix(3))")
    }

    // MARK: 8.5

    // clear-clause: project-files#8.5
    @Test("project-files#8.5: example, aaaa searched for aa")
    func example85a() async throws {
        try await expectHits("8.5", query("aa"), files: [("a.md", "aaaa")], expected: [Hit("a.md", 1, "aaaa", [0..<2, 2..<4])])
    }

    // clear-clause: project-files#8.5
    @Test("project-files#8.5: example, x* finds the xx of axxb and nothing in ab")
    func example85b() async throws {
        try await expectHits("8.5", query("x*", regex: true), files: [("a.md", "axxb")], expected: [Hit("a.md", 1, "axxb", [1..<3])])
        try await expectHits("8.5", query("x*", regex: true), files: [("a.md", "ab")], expected: [])
    }

    // clear-clause: project-files#8.5
    @Test("project-files#8.5: Must not, no empty match: patterns that can only match nothing give no result")
    func noEmptyMatches() async throws {
        for pattern in ["^", "$", "(?=a)", "\\b", "x*", "(?:)", "\\B", "a??"] {
            for mode in ProjectSearchMode.allCases {
                try await expectHits("8.5 (\(pattern), \(mode))", query(pattern, regex: true, mode: mode), files: [("a.md", "zzz\n\nq q")], expected: [])
            }
        }
        try await expectHits("8.5", query("a?", regex: true), files: [("a.md", "bab")], expected: [Hit("a.md", 1, "bab", [1..<2])])
    }

    // clear-clause: project-files#8.5
    @Test("project-files#8.5: matches are found from the line's start and never overlap: aaa searched for aa gives [0..<2] only")
    func fromTheStartNoOverlap() async throws {
        try await expectHits("8.5", query("aa"), files: [("a.md", "aaa")], expected: [Hit("a.md", 1, "aaa", [0..<2])])
        try await expectHits("8.5", query("aba"), files: [("a.md", "ababa")], expected: [Hit("a.md", 1, "ababa", [0..<3])])
        try await expectHits("8.5", query("a+", regex: true), files: [("a.md", "aaa b aa")], expected: [Hit("a.md", 1, "aaa b aa", [0..<3, 6..<8])])
        try await expectHits("8.5", query("aa", regex: true), files: [("a.md", "aaaaa")], expected: [Hit("a.md", 1, "aaaaa", [0..<2, 2..<4])])
    }

    // clear-clause: project-files#8.5
    @Test("project-files#8.5: property, over generated files and queries in every mode, every match is non-empty, in range and clear of the one before")
    func propertyNonOverlapping() async throws {
        let seed = AuditSeed.current()
        var g = SplitMix64(seed: seed)
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        var violations: [String] = []
        for iteration in 0..<150 {
            let regex = g.chance(50)
            let q = ProjectSearchQuery(text: regex ? g.pick(SearchGen.patterns) : SearchGen.literal(&g), matchCase: g.chance(50),
                                       usesRegularExpression: regex, mode: g.pick(ProjectSearchMode.allCases))
            let text = SearchGen.text(&g, maxPieces: 30)
            let listed = try writeFiles(sandbox, [("f.md", text)])
            guard let answer = await searchBounded(q, listed), let results = answer.success else { violations.append("iteration \(iteration): no results for \(q)"); continue }
            violations += invariantViolations(results, files: listed, texts: [text], query: q).filter { $0.hasPrefix("8.5") }.map { "iteration \(iteration), \(q): \($0)" }
        }
        #expect(violations.isEmpty, "clause 8.5: CLEAR_SEED=\(seed), \(violations.count) violations, first: \(violations.prefix(3))")
    }
}

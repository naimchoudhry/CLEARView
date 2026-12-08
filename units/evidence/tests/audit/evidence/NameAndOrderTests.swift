import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 1.4: names read as runs of Unicode letters, numbers and `_`, and paths ordered by their UTF-8 bytes.
@Suite("evidence#1.4")
struct NameAndOrderTests {
    /// A letter or number of some script, as Unicode counts them, for building names.
    static let wordPieces: [String] = [
        "a", "Z", "q", "_", "7", "0", "\u{FC}", "\u{EF}", "\u{F6}", "\u{C4}", "\u{3A9}", "\u{3C9}", "\u{416}", "\u{436}", "\u{540D}", "\u{524D}",
        "\u{3042}", "\u{5D0}", "\u{627}", "\u{663}", "\u{FF11}", "\u{FF5A}",
    ]
    /// Characters that are neither letters, numbers nor `_`.
    static let separators: [String] = [" ", "(", "<", ":", ".", ",", "-", "\u{AB}", "\u{BB}", "\u{B7}", "\u{2014}", "\u{20AC}", "\t", "=", ";"]

    func testFile(_ p: Project, _ path: String, spec: String = "a", clause: String = "1.1", name: String, lines: [String]) {
        p.writeLines(path, ["import Testing", ""] + taggedTest(clauses: ["\(spec)#\(clause)"], name: name, function: nil) + lines)
    }

    func testsOf(_ p: Project, spec: String = "a", clause: String = "1.1") async throws -> [EvidenceTest] {
        let s = try #require(try await indexOf(p).spec(spec))
        return try #require(s.clause(clause)).tests
    }

    func project() -> Project {
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL be."])
        return p
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: example: the function of a test is a run of Unicode letters, numbers and _ after func")
    func exampleFunctionNames() async throws {
        let p = project()
        testFile(p, "units/u/tests/audit/a/Unicode.swift", name: "a#1.1: unicode", lines: ["func \u{FC}n\u{EF}c\u{F6}deTest() {}"])
        testFile(p, "units/u/tests/audit/a/Generic.swift", name: "a#1.1: generic", lines: ["func name<T>() {}"])
        testFile(p, "units/u/tests/audit/a/Backticks.swift", name: "a#1.1: backticks", lines: ["func `x`() {}"])
        let tests = try await testsOf(p)
        let byName = Dictionary(uniqueKeysWithValues: tests.map { ($0.name, $0.function) })
        let want: [String: String?] = ["a#1.1: unicode": "\u{FC}n\u{EF}c\u{F6}deTest", "a#1.1: generic": "name", "a#1.1: backticks": nil]
        #expect(tests.count == 3, "clause 1.4: expected 3 tests, got \(tests.count)")
        for (name, function) in want {
            let got: String? = byName[name] ?? nil
            #expect(got == function, "clause 1.4: \(name): expected function \(function.debugDescription), got \(got.debugDescription)")
        }
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: example: the function starts after func and any spaces or tabs that follow it")
    func exampleTabbedFunction() async throws {
        let p = project()
        testFile(p, "units/u/tests/audit/a/Tabbed.swift", name: "a#1.1: tabbed", lines: ["func \t\u{74}abbed() {}"])
        testFile(p, "units/u/tests/audit/a/Mixed.swift", name: "a#1.1: mixed", lines: ["func \t \t\u{3A9}mixed() {}"])
        let byName = Dictionary(uniqueKeysWithValues: try await testsOf(p).map { ($0.name, $0.function) })
        let tabbed: String? = byName["a#1.1: tabbed"] ?? nil, mixed: String? = byName["a#1.1: mixed"] ?? nil
        #expect(tabbed == "tabbed", "clause 1.4: expected function \"tabbed\" for `func`, a space and a tab, then `tabbed()`, got \(tabbed.debugDescription)")
        #expect(mixed == "\u{3A9}mixed", "clause 1.4: expected function \"\u{3A9}mixed\" after a space, a tab, a space and a tab, got \(mixed.debugDescription)")
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: must not take a name in backticks as a test's function")
    func mustNotTakeBackticks() async throws {
        let p = project()
        let lines: [(String, String)] = [
            ("plain", "func `x`() {}"),
            ("spaces", "func `test with spaces`() {}"),
            ("words", "func `unicode \u{FC}n\u{EF}`() {}"),
            ("later", "func `x`() {}\nfunc realOne() {}"),
            ("pretext", "@MainActor func `y`() async {}"),
        ]
        for (name, text) in lines { testFile(p, "units/u/tests/audit/a/\(name).swift", name: "a#1.1: \(name)", lines: text.components(separatedBy: "\n")) }
        let tests = try await testsOf(p)
        #expect(tests.count == lines.count, "clause 1.4: expected \(lines.count) tests, got \(tests.count)")
        for test in tests {
            #expect(test.function == nil, "clause 1.4: \(test.name): expected no function for a name in backticks, got \(test.function.debugDescription)")
        }
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: property: a function is the whole run of letters, numbers and _ after func, whatever the script")
    func propertyFunctionNames() async throws {
        var rng = seededGenerator(14)
        let seed = rng.seed
        let p = project()
        var expected: [String: String] = [:]
        for n in 0..<120 {
            var name = ""
            for _ in 0..<rng.int(1...8) { name += rng.pick(Self.wordPieces) }
            let ending = rng.pick(Self.separators)
            let tail = rng.pick(["", "T>() {}", "x) {}", "1", "\u{FC}"].map { ending == "<" || ending == "(" ? $0 : "" })
            let beforeFunc = rng.pick(["", "public ", "@MainActor ", "private static "])
            let line = "\(beforeFunc)func \(name)\(ending)\(tail)"
            let label = String(format: "a#1.1: n%03d", n)
            testFile(p, "units/u/tests/audit/a/F\(String(format: "%03d", n)).swift", name: label, lines: [line])
            expected[label] = name
        }
        let tests = try await testsOf(p)
        #expect(tests.count == expected.count, "clause 1.4 (seed \(seed)): expected \(expected.count) tests, got \(tests.count)")
        for test in tests {
            #expect(test.function == expected[test.name], "clause 1.4 (seed \(seed)): \(test.name): expected function \(expected[test.name].debugDescription), got \(test.function.debugDescription)")
        }
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: example: a combining mark stays inside a name, and one after a space is a character of its own")
    func exampleCombiningMarks() async throws {
        let p = project()
        testFile(p, "units/u/tests/audit/a/Cafe.swift", name: "a#1.1: cafe", lines: ["func cafe\u{301}\u{B2}\u{2167}() {}"])
        testFile(p, "units/u/tests/audit/a/Spaced.swift", name: "a#1.1: spaced", lines: ["func a \u{301}b() {}"])
        let byName = Dictionary(uniqueKeysWithValues: try await testsOf(p).map { ($0.name, $0.function) })
        let cafe: String? = byName["a#1.1: cafe"] ?? nil, spaced: String? = byName["a#1.1: spaced"] ?? nil
        #expect(cafe == "cafe\u{301}\u{B2}\u{2167}", "clause 1.4: expected function \"cafe\u{301}\u{B2}\u{2167}\" (e then U+0301, \u{B2} a number, \u{2167} a letter), got \(cafe.debugDescription)")
        #expect(spaced == "a", "clause 1.4: expected function \"a\" for `func a`, a space, U+0301 and `b` (the space and U+0301 are one character, neither a letter nor a number), got \(spaced.debugDescription)")
        p.write("units/u/tests/audit/fixtures/A.swift", "struct a {}\n")
        p.write("units/u/tests/audit/fixtures/B.swift", "struct b {}\n")
        p.write("units/u/tests/audit/a/Names.swift", "let v = a \u{301}b\n")
        let f = try await makeReader().file("units/u/tests/audit/a/Names.swift", in: p.root)
        let want = ["units/u/tests/audit/fixtures/A.swift", "units/u/tests/audit/fixtures/B.swift"]
        #expect(f.uses == want, "clause 1.4: expected the names `a` and `b` of `a`, a space, U+0301 and `b` to be used, so \(want), got \(f.uses)")
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: a character is a letter when its first code point is alphabetic and a number when it has a numeric type")
    func lettersAndNumbersByProperty() async throws {
        let p = project()
        // Numbers: superscript two, one half, circled one, Arabic-Indic three. Letters: Roman numeral eight (a letter
        // number), circled small a (Other_Alphabetic), feminine ordinal. Letters with marks that combine with them.
        let pieces = ["\u{B2}", "\u{BD}", "\u{2460}", "\u{663}", "\u{2167}", "\u{24D0}", "\u{AA}", "e\u{301}", "a\u{301}\u{302}", "\u{B2}\u{301}", "\u{2167}\u{20DD}"]
        for (i, piece) in pieces.enumerated() {
            testFile(p, "units/u/tests/audit/a/P\(String(format: "%02d", i)).swift", name: "a#1.1: p\(i)", lines: ["func x\(piece)y<T>() {}"])
        }
        let tests = try await testsOf(p)
        #expect(tests.count == pieces.count, "clause 1.4: expected \(pieces.count) tests, got \(tests.count)")
        for (i, piece) in pieces.enumerated() {
            let got = tests.first { $0.name == "a#1.1: p\(i)" }?.function
            #expect(got == "x\(piece)y", "clause 1.4: expected function \"x\(piece)y\" (the character \(piece.debugDescription) is part of a name), got \(got.debugDescription)")
        }
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: a name ends at a character that is neither a letter, a number nor _, even with a combining mark on it")
    func namesEndAtMarkedSeparators() async throws {
        let p = project()
        let endings = ["(\u{301}c", " \u{301}c", "-\u{301}c", "<\u{301}c", ".\u{301}c", "\u{2212}\u{301}c"]
        for (i, ending) in endings.enumerated() {
            testFile(p, "units/u/tests/audit/a/E\(i).swift", name: "a#1.1: e\(i)", lines: ["func ab\(ending)() {}"])
        }
        let tests = try await testsOf(p)
        for i in endings.indices {
            let got = tests.first { $0.name == "a#1.1: e\(i)" }?.function
            #expect(got == "ab", "clause 1.4: expected function \"ab\" before \(endings[i].debugDescription) (a character that isn't a letter or number, with a mark), got \(got.debugDescription)")
        }
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: a declared name holding marks, numbers and letter numbers is used only as a whole word")
    func wholeWordsWithMarks() async throws {
        let p = project()
        let name = "Cafe\u{301}\u{B2}\u{2167}"
        p.write("units/u/tests/audit/fixtures/Marks.swift", "struct \(name) {}\n")
        let used = ["\(name)()", "(\(name))", "x = \(name) + 1", "\(name)\u{2212}1"]
        let notUsed = ["\(name)x", "x\(name)", "\(name)\u{BD}", "\u{2460}\(name)", "\(name)\u{2167}", "Cafe\u{B2}\u{2167}", "Cafe\u{301}\u{2167}\u{B2}"]
        for (i, text) in used.enumerated() {
            p.write("units/u/tests/audit/a/U\(i).swift", "let v = \(text)\n")
            let f = try await makeReader().file("units/u/tests/audit/a/U\(i).swift", in: p.root)
            #expect(f.uses == ["units/u/tests/audit/fixtures/Marks.swift"], "clause 1.4: expected `\(text)` to use Marks.swift, got \(f.uses)")
        }
        for (i, text) in notUsed.enumerated() {
            p.write("units/u/tests/audit/a/N\(i).swift", "let v = \(text)\n")
            let f = try await makeReader().file("units/u/tests/audit/a/N\(i).swift", in: p.root)
            #expect(f.uses == [], "clause 1.4: expected `\(text)` to use nothing (a different or longer name), got \(f.uses)")
        }
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: example: a name holding a non-ASCII letter is one whole word")
    func exampleFixtureWord() async throws {
        let p = project()
        p.write("units/u/tests/audit/fixtures/Fixture.swift", "struct Fixture\u{C4} {}\n")
        p.write("units/u/tests/audit/a/Uses.swift", "let x = Fixture\u{C4}()\n")
        p.write("units/u/tests/audit/a/Longer.swift", "let x = Fixture\u{C4}b\n")
        let uses = try await makeReader().file("units/u/tests/audit/a/Uses.swift", in: p.root)
        #expect(uses.uses == ["units/u/tests/audit/fixtures/Fixture.swift"], "clause 1.4: expected Uses.swift to use Fixture.swift for `Fixture\u{C4}()`, got \(uses.uses)")
        let longer = try await makeReader().file("units/u/tests/audit/a/Longer.swift", in: p.root)
        #expect(longer.uses == [], "clause 1.4: expected Longer.swift, holding only `Fixture\u{C4}b`, to use nothing, got \(longer.uses)")
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: a letter or number next to a name makes it part of a longer name, in any script")
    func neighbouringLettersAndNumbers() async throws {
        let p = project()
        p.write("units/u/tests/audit/fixtures/Names.swift", "struct Name\u{C4} {}\nstruct \u{540D}\u{524D} {}\nstruct Plain {}\n")
        let longer = ["\u{FC}Name\u{C4}", "Name\u{C4}\u{FC}", "Name\u{C4}\u{663}", "\u{3A9}\u{540D}\u{524D}", "\u{540D}\u{524D}\u{3042}", "Plain\u{FF11}", "\u{FF5A}Plain", "Plain\u{416}", "_Plain"]
        for (i, word) in longer.enumerated() {
            p.write("units/u/tests/audit/a/L\(i).swift", "let v = \(word)\n")
            let f = try await makeReader().file("units/u/tests/audit/a/L\(i).swift", in: p.root)
            #expect(f.uses == [], "clause 1.4: expected `\(word)` to use nothing (it is part of a longer name), got \(f.uses)")
        }
        let whole = ["(Name\u{C4})", "\u{AB}\u{540D}\u{524D}\u{BB}", "x = Plain\u{20AC}", "Plain\u{B7}"]
        for (i, text) in whole.enumerated() {
            p.write("units/u/tests/audit/a/W\(i).swift", "let v = \(text)\n")
            let f = try await makeReader().file("units/u/tests/audit/a/W\(i).swift", in: p.root)
            #expect(f.uses == ["units/u/tests/audit/fixtures/Names.swift"], "clause 1.4: expected `\(text)` to use Names.swift (a whole word), got \(f.uses)")
        }
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: property: a declared name is used exactly when the text holds it between characters that are not letters, numbers or _")
    func propertyWholeWords() async throws {
        var rng = seededGenerator(15)
        let seed = rng.seed
        let p = project()
        var names: [String] = []
        var text = ""
        var expectedUses: [String] = []
        for n in 0..<120 {
            var name = "N\(String(format: "%03d", n))"
            for _ in 0..<rng.int(1...4) { name += rng.pick(Self.wordPieces) }
            let declaration = "struct \(name)\(rng.pick([" {}", "<T> {}", ": P {}", "{}"]))"
            let path = "units/u/tests/audit/\(rng.chance(50) ? "fixtures" : "oracles")/D\(String(format: "%03d", n)).swift"
            p.write(path, declaration + "\n")
            names.append(name)
            let whole = rng.chance(50)
            if whole {
                text += "\(rng.pick(Self.separators))\(name)\(rng.pick(Self.separators))\n"
                expectedUses.append(path)
            } else {
                let extra = rng.pick(Self.wordPieces)
                text += rng.chance(50) ? "\(rng.pick(Self.separators))\(extra)\(name)\(rng.pick(Self.separators))\n" : "\(rng.pick(Self.separators))\(name)\(extra)\(rng.pick(Self.separators))\n"
            }
        }
        p.write("units/u/tests/audit/a/Subject.swift", text)
        let f = try await makeReader().file("units/u/tests/audit/a/Subject.swift", in: p.root)
        let want = expectedUses.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
        #expect(f.uses == want, "clause 1.4 (seed \(seed)): expected \(want.count) used files, got \(f.uses.count); missing \(Set(want).subtracting(f.uses).sorted()), extra \(Set(f.uses).subtracting(want).sorted())")
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: example: tests are in the order of their paths' UTF-8 bytes, - before /")
    func examplePathOrder() async throws {
        let p = project()
        testFile(p, "units/u/tests/audit/a/Z.swift", name: "a#1.1: a/Z", lines: ["func z() {}"])
        testFile(p, "units/u/tests/audit/a-b/Y.swift", name: "a#1.1: a-b/Y", lines: ["func y() {}"])
        testFile(p, "units/u/tests/audit/a/A.swift", name: "a#1.1: a/A", lines: ["func a() {}"])
        let got = try await testsOf(p).map(\.name)
        let want = ["a#1.1: a-b/Y", "a#1.1: a/A", "a#1.1: a/Z"]
        #expect(got == want, "clause 1.4: expected \(want) (a-b/Y.swift, a/A.swift, a/Z.swift), got \(got)")
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: paths with other scripts are ordered by UTF-8 bytes, not by case, locale or UTF-16 units")
    func nonASCIIPathOrder() async throws {
        let p = project()
        // UTF-8: B 42, a 61, Omega CE A9, fullwidth z EF BD 9A, emoji F0 9F 98 80. UTF-16 would put the emoji (D83D) first
        // of the last two, and case-insensitive order would put a before B. No two names differ only in case: the
        // volume ignores case in file names.
        let files = ["a", "B", "\u{3A9}", "\u{FF5A}", "\u{1F600}"]
        for file in files { testFile(p, "units/u/tests/audit/a/\(file).swift", name: "a#1.1: \(file)", lines: ["func f() {}"]) }
        let got = try await testsOf(p).map(\.file)
        let want = ["B", "a", "\u{3A9}", "\u{FF5A}", "\u{1F600}"].map { "units/u/tests/audit/a/\($0).swift" }
        #expect(got == want, "clause 1.4: expected \(want) in UTF-8 byte order, got \(got)")
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: property: a clause's tests and a file's uses are in the order of their paths' UTF-8 bytes")
    func propertyPathOrder() async throws {
        var rng = seededGenerator(16)
        let seed = rng.seed
        // Lower case only: the volume may not tell names that differ by case apart.
        let pieces = ["a", "b", "z", "-", "_", ".", "0", "9", "\u{3C9}", "\u{FF5A}", "\u{1F600}", "\u{436}", "\u{540D}"]
        func random(_ count: ClosedRange<Int>, _ rng: inout SplitMix64) -> String { (0..<rng.int(count)).map { _ in rng.pick(pieces) }.joined() }
        let p = project()
        var paths = Set<String>()
        var seen = Set<String>()
        while paths.count < 120 {
            let dir = "d" + random(0...3, &rng), file = "f" + random(0...4, &rng)
            let path = "units/u/tests/audit/\(dir)/\(file).swift"
            guard seen.insert(path.lowercased()).inserted else { continue }
            paths.insert(path)
        }
        let list = Array(paths)
        for (i, path) in list.enumerated() {
            p.writeLines(path, ["import Testing", ""] + taggedTest(clauses: ["a#1.1"], name: "a#1.1: t\(i)", function: "t\(i)"))
        }
        let want = list.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
        let got = try await testsOf(p).map(\.file)
        #expect(got == want, "clause 1.4 (seed \(seed)): expected the tests' files in UTF-8 byte order, first difference at \(zip(got, want).first { $0 != $1 }.debugDescription)")
        // The files a file uses: fixtures and oracles files that all declare the same name.
        let q = project()
        var usedPaths = Set<String>()
        var seenUsed = Set<String>()
        while usedPaths.count < 60 {
            let folder = rng.pick(["fixtures", "oracles"]), file = "u" + random(0...4, &rng)
            let path = "units/u/tests/audit/\(folder)/\(file).swift"
            guard seenUsed.insert(path.lowercased()).inserted else { continue }
            usedPaths.insert(path)
        }
        for path in usedPaths { q.write(path, "struct Shared {}\n") }
        q.write("units/u/tests/audit/a/Subject.swift", "let s = Shared()\n")
        let f = try await makeReader().file("units/u/tests/audit/a/Subject.swift", in: q.root)
        let wantUses = usedPaths.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
        #expect(f.uses == wantUses, "clause 1.4 (seed \(seed)): expected the used files in UTF-8 byte order, first difference at \(zip(f.uses, wantUses).first { $0 != $1 }.debugDescription)")
    }

    // clear-clause: evidence#1.4
    @Test("evidence#1.4: fuzz: random characters in func lines and names never crash the reader or give a function that isn't in the line")
    func fuzzNames() async throws {
        var rng = seededGenerator(17)
        let seed = rng.seed
        let pool = Self.wordPieces + Self.separators + ["`", "\u{1F642}", "\\", "\"", "@", "\u{0}", "\r", "func ", "\u{FEFF}", "\u{2028}"]
        let p = project()
        var lines: [String: String] = [:]
        for n in 0..<150 {
            let junk = (0..<rng.int(0...10)).map { _ in rng.pick(pool) }.joined().replacingOccurrences(of: "\n", with: " ")
            let line = "func " + junk
            let label = String(format: "a#1.1: z%03d", n)
            testFile(p, "units/u/tests/audit/a/Z\(String(format: "%03d", n)).swift", name: label, lines: [line])
            lines[label] = line
            if n % 10 == 0 { p.write("units/u/tests/audit/fixtures/J\(n).swift", "struct J\(n)\(junk) {}\n") }
        }
        let tests = try await testsOf(p)
        #expect(tests.count == lines.count, "clause 1.4 (seed \(seed)): expected \(lines.count) tests, got \(tests.count)")
        for test in tests {
            guard let function = test.function, let line = lines[test.name] else { continue }
            let rest = line.dropFirst("func ".count).drop { $0 == " " || $0 == "\t" }
            #expect(!function.isEmpty && rest.hasPrefix(function), "clause 1.4 (seed \(seed)): \(test.name): expected a function that follows `func ` and any spaces or tabs in \(line.debugDescription), got \(function.debugDescription)")
        }
        for n in stride(from: 0, to: 150, by: 10) {
            _ = try await makeReader().file("units/u/tests/audit/fixtures/J\(n).swift", in: p.root)
        }
    }
}

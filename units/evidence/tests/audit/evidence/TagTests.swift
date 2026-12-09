import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirements 1.2 and 1.3: the audit tests tagged with each clause, and what is read of each.
@Suite("evidence#1.2")
struct TagTests {
    func names(_ clause: EvidenceClause?) -> [String] { (clause?.tests ?? []).map(\.name) }

    func tagged(_ project: Project, _ path: String, _ blocks: [[String]]) {
        project.writeLines(path, ["import Testing", ""] + blocks.flatMap { $0 + [""] })
    }

    // clear-clause: evidence#1.2
    @Test("evidence#1.2: gives each clause the tagged tests of the spec's units, a multi-clause test to each, in path then line order")
    func givesTests() async throws {
        let p = Project()
        p.spec("a", units: "[u, w]", body: ["- [1.1] THE A SHALL one.", "- [1.2] THE A SHALL two.", "- [2.1] THE A SHALL three."])
        // Written out of order on purpose.
        tagged(p, "units/w/tests/audit/a/T001.swift", [taggedTest(clauses: ["a#1.1"], name: "a#1.1: in w")])
        tagged(p, "units/u/tests/audit/a/T002.swift", [
            taggedTest(clauses: ["a#1.1", "a#1.2"], name: "a#1.1: second file, first test", function: "f1"),
            taggedTest(clauses: ["a#1.1"], name: "a#1.1: second file, second test", function: "f2"),
        ])
        tagged(p, "units/u/tests/audit/a/T001.swift", [taggedTest(clauses: ["a#1.1"], name: "a#1.1: first file")])
        tagged(p, "units/u/tests/audit/oracles/T001.swift", [taggedTest(clauses: ["a#2.1", "a#1.1"], name: "a#2.1: in oracles")])
        let a = try #require(try await indexOf(p).spec("a"))
        let one = names(a.clause("1.1")), two = names(a.clause("1.2")), three = names(a.clause("2.1"))
        #expect(one == ["a#1.1: first file", "a#1.1: second file, first test", "a#1.1: second file, second test", "a#2.1: in oracles", "a#1.1: in w"],
                "clause 1.2: expected 1.1's tests in path then line order [first file, second file x2, oracles, w], got \(one)")
        #expect(two == ["a#1.1: second file, first test"], "clause 1.2: expected the multi-clause test given to 1.2 as well, got \(two)")
        #expect(three == ["a#2.1: in oracles"], "clause 1.2: expected 2.1's one test, got \(three)")
    }

    // clear-clause: evidence#1.2
    @Test("evidence#1.2: a clause's tests are in path order across units, whatever order the spec lists its units in")
    func pathOrderAcrossUnitsListedOutOfOrder() async throws {
        let p = Project()
        // The units are listed out of path order, and tests are written out of path order.
        p.spec("s", units: "[w, ux, u]", body: ["- [1.1] THE S SHALL one.", "- [1.2] THE S SHALL two."])
        tagged(p, "units/w/tests/audit/s/ATests.swift", [taggedTest(clauses: ["s#1.1"], name: "s#1.1: in w")])
        tagged(p, "units/ux/tests/audit/s/ATests.swift", [taggedTest(clauses: ["s#1.1", "s#1.2"], name: "s#1.1: in ux")])
        tagged(p, "units/u/tests/audit/s/BTests.swift", [taggedTest(clauses: ["s#1.1"], name: "s#1.1: in u, file B")])
        tagged(p, "units/u/tests/audit/s/ATests.swift", [
            taggedTest(clauses: ["s#1.1"], name: "s#1.1: in u, file A, first", function: "f1"),
            taggedTest(clauses: ["s#1.1", "s#1.2"], name: "s#1.1: in u, file A, second", function: "f2"),
        ])
        let s = try #require(try await indexOf(p).spec("s"))
        #expect(s.units == ["w", "ux", "u"], "instrument fault: expected the units as listed [w, ux, u], got \(s.units)")
        let one = names(s.clause("1.1")), two = names(s.clause("1.2"))
        #expect(one == ["s#1.1: in u, file A, first", "s#1.1: in u, file A, second", "s#1.1: in u, file B", "s#1.1: in ux", "s#1.1: in w"],
                "clause 1.2: expected 1.1's tests in the order of their files' paths across units (u, ux, w) whatever the order of `units`, got \(one)")
        #expect(two == ["s#1.1: in u, file A, second", "s#1.1: in ux"],
                "clause 1.2: expected 1.2's tests in path order (u, then ux), got \(two)")
        // Two units only, listed [w, u], with one test each: the case in the report's words.
        let q = Project()
        q.spec("t", units: "[w, u]", body: ["- [1.1] THE T SHALL one."])
        tagged(q, "units/w/tests/audit/t/ATests.swift", [taggedTest(clauses: ["t#1.1"], name: "t#1.1: in w")])
        tagged(q, "units/u/tests/audit/t/ATests.swift", [taggedTest(clauses: ["t#1.1"], name: "t#1.1: in u")])
        let t = try #require(try await indexOf(q).spec("t"))
        #expect(names(t.clause("1.1")) == ["t#1.1: in u", "t#1.1: in w"], "clause 1.2: expected [in u, in w] with units listed [w, u], got \(names(t.clause("1.1")))")
    }

    // clear-clause: evidence#1.2
    @Test("evidence#1.2: must not give a clause a test from tests/unit, another unit, another spec's ID, or an untested tag")
    func mustNotGive() async throws {
        let p = Project()
        p.spec("a", units: "[u]", body: ["- [1.1] THE A SHALL one.", "- [1.10] THE A SHALL ten."])
        p.spec("b", units: "[u]", body: ["- [1.1] THE B SHALL one."])
        tagged(p, "units/u/tests/audit/a/Good.swift", [taggedTest(clauses: ["a#1.1"], name: "a#1.1: good")])
        tagged(p, "units/u/tests/unit/UTests.swift", [taggedTest(clauses: ["a#1.1"], name: "a#1.1: builder test")])
        tagged(p, "units/v/tests/audit/a/VTests.swift", [taggedTest(clauses: ["a#1.1"], name: "a#1.1: other unit")])
        tagged(p, "units/u/tests/audit/b/BTests.swift", [taggedTest(clauses: ["b#1.1"], name: "b#1.1: b's test")])
        tagged(p, "units/u/tests/audit/a/Near.swift", [taggedTest(clauses: ["a#1.10"], name: "a#1.10: near miss")])
        p.writeLines("units/u/tests/audit/oracles/NoTest.swift", ["// \(Tag.clause) a#1.1", "struct Oracle {}"])
        p.writeLines("units/u/tests/audit/a/Notes.md", ["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: in markdown\")", "func f() {}"])
        let index = try await indexOf(p)
        let a = try #require(index.spec("a")), b = try #require(index.spec("b"))
        #expect(names(a.clause("1.1")) == ["a#1.1: good"], "clause 1.2: expected only [a#1.1: good] (no tests/unit, other unit, b's, no-@Test tag or non-Swift file), got \(names(a.clause("1.1")))")
        #expect(names(a.clause("1.10")) == ["a#1.10: near miss"], "clause 1.2: expected 1.10 to get only its own test, got \(names(a.clause("1.10")))")
        #expect(names(b.clause("1.1")) == ["b#1.1: b's test"], "clause 1.2: expected b#1.1 to get only b's test, got \(names(b.clause("1.1")))")
    }

    // clear-clause: evidence#1.2
    @Test("evidence#1.2: a test must follow its tag within 8 lines, so line 8 counts and line 9 does not")
    func eightLineBoundary() async throws {
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL one.", "- [1.2] THE A SHALL two."])
        func block(_ clause: String, gap: Int) -> [String] {
            ["// \(Tag.clause) a#\(clause)"] + Array(repeating: "// filler", count: gap) + ["\(Tag.test)a#\(clause): gap \(gap)\")", "func f\(gap)() {}"]
        }
        // gap 7 puts @Test on the 8th line after the tag; gap 8 on the 9th.
        p.writeLines("units/u/tests/audit/a/Eight.swift", ["import Testing"] + block("1.1", gap: 7))
        p.writeLines("units/u/tests/audit/a/Nine.swift", ["import Testing"] + block("1.2", gap: 8))
        let a = try #require(try await indexOf(p).spec("a"))
        #expect(names(a.clause("1.1")) == ["a#1.1: gap 7"], "clause 1.2: expected @Test on the 8th line after the tag to count, got \(names(a.clause("1.1")))")
        #expect(names(a.clause("1.2")) == [], "clause 1.2: expected @Test on the 9th line after the tag not to count, got \(names(a.clause("1.2")))")
    }

    // clear-clause: evidence#1.2
    @Test("evidence#1.2: example: tests of a, shared tags, other folders, tests/unit and another unit")
    func exampleTwo() async throws {
        let p = Project()
        p.spec("a", units: "[u]", body: ["- [1.1] THE A SHALL one.", "- [1.2] THE A SHALL two.", "- [2.1] THE A SHALL three."])
        p.writeLines("units/u/tests/audit/a/ATests.swift", [
            "import Testing", "",
            "// \(Tag.clause) a#1.1, a#2.1", "\(Tag.test)a#1.1: one\")", "func one() {}", "", "", "",
            "// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: two\")", "func two() {}",
        ])
        p.writeLines("units/u/tests/audit/oracles/O.swift", ["// \(Tag.clause) a#1.2", "struct O {}", "", "", "", "", "", "", "", "", "", "", "@Test"])
        p.writeLines("units/u/tests/unit/UTests.swift", taggedTest(clauses: ["a#1.2"], name: "a#1.2: unit"))
        p.writeLines("units/v/tests/audit/a/VTests.swift", taggedTest(clauses: ["a#1.2"], name: "a#1.2: v"))
        p.writeLines("units/u/tests/audit/b/BTests.swift", taggedTest(clauses: ["b#1.1"], name: "b#1.1: b"))
        let a = try #require(try await indexOf(p).spec("a"))
        #expect(names(a.clause("1.1")) == ["a#1.1: one", "a#1.1: two"], "clause 1.2: expected 1.1 to have [a#1.1: one, a#1.1: two] in that order, got \(names(a.clause("1.1")))")
        #expect(names(a.clause("1.2")) == [], "clause 1.2: expected 1.2 to have no tests, got \(names(a.clause("1.2")))")
        #expect(names(a.clause("2.1")) == ["a#1.1: one"], "clause 1.2: expected 2.1 to have [a#1.1: one], got \(names(a.clause("2.1")))")
        #expect(a.clause("1.1")?.tests.map(\.line) == [3, 9], "clause 1.2: expected the tags at lines [3, 9], got \(String(describing: a.clause("1.1")?.tests.map(\.line)))")
    }

    // clear-clause: evidence#1.2
    @Test("evidence#1.2: example: a test in another spec's folder that cites a#2.1 counts for it")
    func exampleOtherSpecFolder() async throws {
        let p = Project()
        p.spec("a", units: "[u]", body: ["- [2.1] THE A SHALL be."])
        tagged(p, "units/u/tests/audit/c/CTests.swift", [taggedTest(clauses: ["a#2.1"], name: "a#2.1: from c's folder")])
        let a = try #require(try await indexOf(p).spec("a"))
        #expect(names(a.clause("2.1")) == ["a#2.1: from c's folder"], "clause 1.2: expected 2.1 to have the test in folder c, got \(names(a.clause("2.1")))")
    }

    // clear-clause: evidence#1.2, evidence#1.3
    @Test("evidence#1.2: property: generated test files give each clause what the oracle finds")
    func propertyTags() async throws {
        var rng = seededGenerator(12)
        let seed = rng.seed
        let p = Project()
        var counter = 0
        struct Case { let spec: String; let units: [String]; let files: [String: String] }
        var cases: [Case] = []
        for n in 0..<110 {
            let spec = String(format: "p%03d", n), other = String(format: "q%03d", n)
            let units = rng.chance(40) ? ["u\(n)", "v\(n)"] : ["u\(n)"]
            p.spec(spec, units: "[\(units.joined(separator: ", "))]", body: ["- [1.1] THE P SHALL one.", "- [1.2] THE P SHALL two.", "- [2.1] THE P SHALL three."])
            let pool = ["1.1", "1.2", "2.1", "1.10", "3.1"].map { "\(spec)#\($0)" } + ["\(other)#1.1", "\(other)#2.1"]
            var files: [String: String] = [:]
            for unit in units + ["z\(n)"] {
                for _ in 0..<rng.int(0...3) {
                    let folder = rng.pick(["\(spec)", "oracles", "fixtures", "other", "\(spec)/sub", ""])
                    let path = "units/\(unit)/tests/audit/\(folder.isEmpty ? "" : folder + "/")T\(String(format: "%03d", rng.int(0...30))).swift"
                    files[path] = TagGenerator.file(&rng, pool: pool, counter: &counter)
                }
            }
            // One test of the spec is always tagged, so that at least 110 tagged tests are checked whatever the seed.
            files["units/\(units[0])/tests/audit/\(spec)/Forced.swift"] = "import Testing\n\n// \(Tag.clause) \(spec)#1.1\n\(Tag.test)forced\")\nfunc forced() {}\n"
            files["units/\(units[0])/tests/unit/UTests.swift"] = TagGenerator.file(&rng, pool: pool, counter: &counter)
            files["units/\(units[0])/tests/audit/\(spec)/notes.md"] = TagGenerator.file(&rng, pool: pool, counter: &counter)
            for (path, text) in files { p.write(path, text) }
            cases.append(Case(spec: spec, units: units, files: files))
        }
        let index = try await indexOf(p)
        var checkedTests = 0
        for c in cases {
            let spec = try #require(index.spec(c.spec))
            let auditFiles = c.files.keys.filter { path in
                path.hasSuffix(".swift") && c.units.contains { path.hasPrefix("units/\($0)/tests/audit/") }
            }.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
            for clause in spec.clauses {
                var want: [(String, TagOracle.Found)] = []
                for path in auditFiles {
                    for found in TagOracle.scan(c.files[path]!) where found.refs.contains("\(c.spec)#\(clause.id)") { want.append((path, found)) }
                }
                #expect(clause.tests.count == want.count, "clause 1.2 (seed \(seed)): \(c.spec)#\(clause.id) expected \(want.count) tests \(want.map { "\($0.0):\($0.1.line)" }), got \(clause.tests.map { "\($0.file):\($0.line)" })")
                for (test, (path, found)) in zip(clause.tests, want) {
                    checkedTests += 1
                    let here = "\(c.spec)#\(clause.id) \(path):\(found.line)"
                    #expect(test.file == path && test.line == found.line, "clause 1.2 (seed \(seed)): expected the test at \(path):\(found.line), got \(test.file):\(test.line)")
                    #expect(test.name == found.name, "clause 1.3 (seed \(seed)): \(here) expected name \(found.name), got \(test.name)")
                    #expect(test.function == found.function, "clause 1.3 (seed \(seed)): \(here) expected function \(String(describing: found.function)), got \(String(describing: test.function))")
                    #expect(test.needs == found.needs, "clause 1.3 (seed \(seed)): \(here) expected needs \(found.needs), got \(test.needs)")
                    #expect(test.isDisabled == found.isDisabled, "clause 1.3 (seed \(seed)): \(here) expected disabled \(found.isDisabled), got \(test.isDisabled)")
                    #expect(test.comment == found.comment, "clause 1.3 (seed \(seed)): \(here) expected comment \(String(describing: found.comment)), got \(String(describing: test.comment))")
                }
            }
        }
        #expect(checkedTests > 100, "instrument fault (seed \(seed)): the generated project held only \(checkedTests) tagged tests, too few to test the rule")
    }
}

/// Requirement 1.3: what is read of each test.
@Suite("evidence#1.3")
struct TestFieldTests {
    func firstTest(_ p: Project, spec: String = "a", clause: String = "1.1") async throws -> EvidenceTest {
        let s = try #require(try await indexOf(p).spec(spec))
        return try #require(s.clause(clause)?.tests.first, "clause 1.3: expected a test for \(spec)#\(clause)")
    }

    func project(_ lines: [String], file: String = "units/u/tests/audit/a/ATests.swift") -> Project {
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL be."])
        p.writeLines(file, lines)
        return p
    }

    // clear-clause: evidence#1.3
    @Test("evidence#1.3: gives each test its name, file, line, function, needs, disabled flag and comment")
    func fields() async throws {
        let p = project([
            "import Testing",
            "/// First line.",
            "/// Second line.",
            "// \(Tag.clause) a#1.1",
            "// \(Tag.needs) app,display ,  network",
            "\(Tag.test)a#1.1: back\\\\slash and \\\"quote\\\" and \\n\",",
            "    .disabled(\"NOT RUN\"))",
            "func theFunction<T>(_ x: T) {}",
        ])
        let t = try await firstTest(p)
        #expect(t.name == "a#1.1: back\\slash and \"quote\" and n", "clause 1.3: expected name `a#1.1: back\\slash and \"quote\" and n` (each backslash and the character after it read as that character), got \(t.name)")
        #expect(t.file == "units/u/tests/audit/a/ATests.swift", "clause 1.3: expected file units/u/tests/audit/a/ATests.swift, got \(t.file)")
        #expect(t.line == 4, "clause 1.3: expected tag line 4, got \(t.line)")
        #expect(t.function == "theFunction", "clause 1.3: expected function theFunction, got \(String(describing: t.function))")
        #expect(t.needs == ["app", "display", "network"], "clause 1.3: expected needs {app, display, network}, got \(t.needs)")
        #expect(t.isDisabled, "clause 1.3: expected disabled (`.disabled(` after the @Test and before the func)")
        #expect(t.comment == "First line.", "clause 1.3: expected comment \"First line.\", got \(String(describing: t.comment))")
    }

    // clear-clause: evidence#1.3
    @Test("evidence#1.3: must not take a clear- tag or a MARK line as the comment, or a comment a blank line separates")
    func mustNotTakeComment() async throws {
        let cases: [(String, [String])] = [
            ("a MARK line only", ["// MARK: 1.1"]),
            ("a blank line between", ["/// Detached comment.", ""]),
            ("a clear- tag line above (no @Test of its own)", ["// \(Tag.needs) app"]),
            ("a MARK line and nothing else, three slashes", ["/// MARK: 1.1"]),
        ]
        for (label, above) in cases {
            let p = project(["import Testing"] + above + ["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func f() {}"])
            let t = try await firstTest(p)
            #expect(t.comment == nil, "clause 1.3: expected no comment with \(label), got \(String(describing: t.comment))")
        }
    }

    // clear-clause: evidence#1.3
    @Test("evidence#1.3: example: the page test in ATests.swift")
    func examplePage() async throws {
        let p = project([
            "/// Shows the folder's page.",
            "/// Then the next one.",
            "// \(Tag.clause) a#1.1",
            "// \(Tag.needs) app, display",
            "\(Tag.test)a#1.1: the \\\"page\\\" shows\", .disabled(\"NOT RUN: needs app\"))",
            "func pageShowsByHand() {}",
        ])
        let t = try await firstTest(p)
        #expect(t.name == "a#1.1: the \"page\" shows", "clause 1.3: expected name `a#1.1: the \"page\" shows`, got \(t.name)")
        #expect(t.file == "units/u/tests/audit/a/ATests.swift", "clause 1.3: expected file units/u/tests/audit/a/ATests.swift, got \(t.file)")
        #expect(t.line == 3, "clause 1.3: expected line 3, got \(t.line)")
        #expect(t.function == "pageShowsByHand", "clause 1.3: expected function pageShowsByHand, got \(String(describing: t.function))")
        #expect(t.needs == ["app", "display"], "clause 1.3: expected needs {app, display}, got \(t.needs)")
        #expect(t.isDisabled, "clause 1.3: expected disabled, got not")
        #expect(t.comment == "Shows the folder's page.", "clause 1.3: expected comment \"Shows the folder's page.\", got \(String(describing: t.comment))")
    }

    // clear-clause: evidence#1.3
    @Test("evidence#1.3: example: a tag after a blank line or a MARK line has no comment, and no .disabled or clear-needs means none")
    func examplePlain() async throws {
        let blank = project(["// A comment.", "", "// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func f() {}"])
        let t1 = try await firstTest(blank)
        #expect(t1.comment == nil, "clause 1.3: expected no comment after a blank line, got \(String(describing: t1.comment))")
        #expect(!t1.isDisabled, "clause 1.3: expected not disabled without .disabled(, got disabled")
        #expect(t1.needs.isEmpty, "clause 1.3: expected no needs without a clear-needs line, got \(t1.needs)")
        let mark = project(["// MARK: 1.1", "// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func f() {}"])
        let t2 = try await firstTest(mark)
        #expect(t2.comment == nil, "clause 1.3: expected no comment just after a MARK line, got \(String(describing: t2.comment))")
    }

    // clear-clause: evidence#1.3
    @Test("evidence#1.3: the function is the first func within 8 lines after the tag, else none")
    func functionBoundary() async throws {
        func lines(gap: Int) -> [String] {
            ["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")"] + Array(repeating: "// filler", count: gap) + ["func atTheEdge() {}"]
        }
        // The @Test is on line 1 after the tag; gap 6 puts the func on line 8 after it, gap 7 on line 9.
        let eight = try await firstTest(project(lines(gap: 6)))
        #expect(eight.function == "atTheEdge", "clause 1.3: expected a func on the 8th line after the tag to count, got \(String(describing: eight.function))")
        let nine = try await firstTest(project(lines(gap: 7)))
        #expect(nine.function == nil, "clause 1.3: expected a func on the 9th line after the tag to be none, got \(String(describing: nine.function))")
        let firstWins = try await firstTest(project(["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func first() {}", "func second() {}"]))
        #expect(firstWins.function == "first", "clause 1.3: expected the first func, got \(String(describing: firstWins.function))")
    }

    // clear-clause: evidence#1.3
    @Test("evidence#1.3: a function name is letters, digits and _ only, so a backtick-quoted name gives no function")
    func backtickFunctionIsNone() async throws {
        let quoted = try await firstTest(project(["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func `quoted name`() {}"]))
        #expect(quoted.function == nil, "clause 1.3 (delta CV-11-add): expected no function for a backtick-quoted name, got \(String(describing: quoted.function))")
        let plain = try await firstTest(project(["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func plain_name9(_ x: Int) {}"]))
        #expect(plain.function == "plain_name9", "clause 1.3: expected plain_name9 (letters, digits and _), got \(String(describing: plain.function))")
        let stops = try await firstTest(project(["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func name<T>(_ x: T) {}"]))
        #expect(stops.function == "name", "clause 1.3: expected the name to stop at the first other character, got \(String(describing: stops.function))")
    }

    // clear-clause: evidence#1.3
    @Test("evidence#1.3: the needs line counts within 3 lines after the tag, not beyond")
    func needsBoundary() async throws {
        let inside = try await firstTest(project(["// \(Tag.clause) a#1.1", "// x", "// y", "// \(Tag.needs) app", "\(Tag.test)a#1.1: x\")", "func f() {}"]))
        #expect(inside.needs == ["app"], "clause 1.3: expected a needs line 3 lines after the tag to count, got \(inside.needs)")
        let outside = try await firstTest(project(["// \(Tag.clause) a#1.1", "// x", "// y", "// z", "// \(Tag.needs) app", "\(Tag.test)a#1.1: x\")", "func f() {}"]))
        #expect(outside.needs.isEmpty, "clause 1.3: expected a needs line 4 lines after the tag not to count, got \(outside.needs)")
    }

    // clear-clause: evidence#1.3
    @Test("evidence#1.3: .disabled( counts only between the @Test and its func")
    func disabledBoundary() async throws {
        let after = try await firstTest(project(["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func f() {}", "// .disabled(\"later\")"]))
        #expect(!after.isDisabled, "clause 1.3: expected .disabled( after the func not to count, got disabled")
        let before = try await firstTest(project(["// .disabled(\"earlier\")", "// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\")", "func f() {}"]))
        #expect(!before.isDisabled, "clause 1.3: expected .disabled( before the @Test not to count, got disabled")
        let spread = try await firstTest(project(["// \(Tag.clause) a#1.1", "\(Tag.test)a#1.1: x\",", "  .tags(.slow),", "  .disabled(\"NOT RUN\"))", "func f() {}"]))
        #expect(spread.isDisabled, "clause 1.3: expected .disabled( on a later line before the func to count, got not disabled")
    }
}

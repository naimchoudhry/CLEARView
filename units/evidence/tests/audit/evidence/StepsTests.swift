import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 1.5: the steps of a disabled test, the rest of its `.disabled("NOT RUN: needs <needs>: <steps>")` string.
@Suite("evidence#1.5")
struct StepsTests {
    enum Layout { case sameLine, nextLine }

    /// Swift source for a string literal holding `value`.
    static func literal(_ value: String) -> String {
        "\"" + value.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    /// A tagged test whose `.disabled(` holds `argument`, written as source, so that a case can hold what isn't a literal.
    static func block(name: String = "a#1.1: by hand", argument: String?, layout: Layout = .sameLine, comment: [String] = [],
                      needs: [String]? = ["app"]) -> [String] {
        var lines = comment
        lines.append("// \(Tag.clause) a#1.1")
        if let needs { lines.append("// \(Tag.needs) \(needs.joined(separator: ", "))") }
        let escaped = TagGenerator.escaped(name)
        switch (argument, layout) {
        case (nil, _): lines.append("\(Tag.test)\(escaped)\")")
        case (let argument?, .sameLine): lines.append("\(Tag.test)\(escaped)\", .disabled(\(argument)))")
        case (let argument?, .nextLine): lines += ["\(Tag.test)\(escaped)\",", "      .disabled(\(argument)))"]
        }
        lines.append("func byHand() {}")
        return lines
    }

    /// The reader's test for a file holding `lines`.
    func test(_ lines: [String]) async throws -> EvidenceTest {
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL be."])
        p.writeLines("units/u/tests/audit/a/ATests.swift", ["import Testing", ""] + lines)
        let a = try #require(try await indexOf(p).spec("a"))
        return try #require(a.clause("1.1")?.tests.first, "clause 1.5: expected a test for a#1.1")
    }

    func steps(_ argument: String?, layout: Layout = .sameLine) async throws -> String? {
        try await test(Self.block(argument: argument, layout: layout)).steps
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: example: a disabled test whose string is on the line after its @Test and holds escaped quotes has the steps with the quotes read")
    func exampleQuotedSteps() async throws {
        let t = try await test(Self.block(name: "a#1.1: the page shows", argument: "\"NOT RUN: needs app: open a \\\"demo\\\" folder: its page shows\"", layout: .nextLine))
        #expect(t.isDisabled, "instrument fault: expected the test to be disabled")
        #expect(t.steps == "open a \"demo\" folder: its page shows", "clause 1.5: expected the steps `open a \"demo\" folder: its page shows`, got \(String(describing: t.steps))")
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: example: several needs, needs with a parenthesis that holds a colon, and strings with no steps give the steps or none as the clause says")
    func exampleNeedsAndNone() async throws {
        let cases: [(String?, String?)] = [
            ("\"NOT RUN: needs app, display: drag the window to the second display\"", "drag the window to the second display"),
            ("\"NOT RUN: needs app (contract gap: the menu can't be read): open the menu: its items show\"", "open the menu: its items show"),
            ("\"NOT RUN: needs app\"", nil),
            ("\"NOT RUN: needs app: \"", nil),
            ("\"NOT RUN: needs app (open: it shows\"", nil),
            ("\"flaky\"", nil),
        ]
        for (argument, want) in cases {
            let got = try await steps(argument)
            #expect(got == want, "clause 1.5: `.disabled(\(argument ?? ""))`: expected \(String(describing: want)), got \(String(describing: got))")
        }
        let plain = try await test(Self.block(argument: nil))
        #expect(plain.steps == nil, "clause 1.5: a test with no .disabled(: expected no steps, got \(String(describing: plain.steps))")
        #expect(!plain.isDisabled, "instrument fault: expected the test not to be disabled")
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: Must not: a test that isn't disabled has no steps, and none are taken from its @Test string or its comment")
    func mustNotTakeFromNameOrComment() async throws {
        let said = "NOT RUN: needs app: do this: then that"
        let notDisabled = try await test(Self.block(name: said, argument: nil, comment: ["/// \(said)"]))
        #expect(notDisabled.steps == nil, "clause 1.5: a test that isn't disabled, with the steps' words in its name and comment: expected none, got \(String(describing: notDisabled.steps))")
        let flaky = try await test(Self.block(name: said, argument: "\"flaky\"", comment: ["/// \(said)", "/// more"]))
        #expect(flaky.isDisabled && flaky.steps == nil, "clause 1.5: a disabled test with no such string, the steps' words in its name and comment: expected none, got \(String(describing: flaky.steps))")
        let named = try await test(Self.block(name: "a#1.1: needs app: from the name", argument: "\"NOT RUN: needs app\"", comment: ["/// NOT RUN: needs app: from the comment"]))
        #expect(named.steps == nil, "clause 1.5: a disabled test whose string holds no steps: expected none, got \(String(describing: named.steps))")
        let both = try await test(Self.block(name: said, argument: "\"NOT RUN: needs app: from the string\"", comment: ["/// NOT RUN: needs app: from the comment"]))
        #expect(both.steps == "from the string", "clause 1.5: expected the string's steps, not the name's or the comment's, got \(String(describing: both.steps))")
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: the needs end at the first colon and space that no parenthesis left open holds; later ones belong to the steps")
    func needsEndAtFirstColonOutsideParentheses() async throws {
        let cases: [(String, String?)] = [
            ("NOT RUN: needs app: a: b: c", "a: b: c"),
            ("NOT RUN: needs app (a: b): c", "c"),
            ("NOT RUN: needs app (a (b: c): d): e", "e"),
            ("NOT RUN: needs app (a), display (b: c): e: f", "e: f"),
            ("NOT RUN: needs app (a): b (c: d)", "b (c: d)"),
            ("NOT RUN: needs app (a: b", nil),
            ("NOT RUN: needs app (a (b): c", nil),
            ("NOT RUN: needs app (a: b): ", nil),
            ("NOT RUN: needs app:x: y", "y"),
            ("NOT RUN: needs app:", nil),
            ("NOT RUN: needs app (x)", nil),
            ("NOT RUN: needs app, display", nil),
            ("NOT RUN: needs app: x", "x"),
            ("NOT RUN: needs app: x ", "x "),
        ]
        for (value, want) in cases {
            let got = try await steps(Self.literal(value))
            #expect(got == want, "clause 1.5: `\(value)`: expected \(String(describing: want)), got \(String(describing: got))")
        }
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: a string that doesn't start NOT RUN: needs, or isn't the first argument as a literal, gives no steps")
    func otherStringsGiveNone() async throws {
        let none: [String] = [
            "\"NOT RUN: x: y\"", "\"not run: needs app: y\"", "\" NOT RUN: needs app: y\"", "\"NOT RUN:needs app: y\"", "\"NOT RUN: need app: y\"",
            "\"NOT RUN: needs\"", "\"NOT RUN: needs: y\"x", "\"\"", "\"needs app: y\"", "\"NOT RUN\"", "\"Flaky: needs app: y\"",
            "reason", "Self.reason", "someFunction(\"NOT RUN: needs app: y\")",
        ]
        for argument in none {
            let got = try await steps(argument)
            let want = StepsOracle.steps(ofTestLines: Self.block(argument: argument))
            #expect(got == want, "clause 1.5: `.disabled(\(argument))`: expected \(String(describing: want)), got \(String(describing: got))")
        }
        // The first two give none as a person reads the clause too, whatever the oracle says.
        #expect(try await steps("reason") == nil, "clause 1.5: `.disabled(reason)`: expected none")
        #expect(try await steps("\"NOT RUN: x: y\"") == nil, "clause 1.5: `.disabled(\"NOT RUN: x: y\")`: expected none")
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: each backslash and the character after it is read as that character, as 1.3 reads the name")
    func escapesRead() async throws {
        let cases: [(String, String)] = [
            (#"NOT RUN: needs app: a \"q\" b"#, "a \"q\" b"),
            (#"NOT RUN: needs app: back\\slash"#, "back\\slash"),
            (#"NOT RUN: needs app: a\nb"#, "anb"),
            (#"NOT RUN: needs app: ends with a slash \\"#, "ends with a slash \\"),
            (#"NOT RUN: needs app: \u{41}"#, "u{41}"),
            (#"NOT RUN: needs app (a\"b: c): d\\e"#, "d\\e"),
        ]
        for (source, want) in cases {
            let got = try await steps("\"\(source)\"")
            #expect(got == want, "clause 1.5: the string `\(source)`: expected \(want.debugDescription), got \(String(describing: got?.debugDescription))")
        }
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: the steps come from the first argument, on the @Test line or the lines after it, and leave the test's other fields as 1.3 reads them")
    func layoutsAndOtherFields() async throws {
        for layout in [Layout.sameLine, .nextLine] {
            let t = try await test(Self.block(name: "a#1.1: by hand", argument: "\"NOT RUN: needs app, display: check it\"", layout: layout, comment: ["/// Checks it by hand."], needs: ["app", "display"]))
            #expect(t.steps == "check it", "clause 1.5: layout \(layout): expected the steps `check it`, got \(String(describing: t.steps))")
            #expect(t.isDisabled && t.needs == ["app", "display"] && t.function == "byHand" && t.comment == "Checks it by hand.",
                    "clause 1.5: layout \(layout): expected the other fields as 1.3 reads them, got \(t)")
        }
        let trailing = try await steps("\"NOT RUN: needs app: check it\", sourceLocation: SourceLocation.here")
        #expect(trailing == "check it", "clause 1.5: a second argument after the string: expected the steps of the first, got \(String(describing: trailing))")
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: property: generated needs and steps are read back as written, and a string without steps gives none")
    func propertySteps() async throws {
        var rng = seededGenerator(15)
        let seed = rng.seed
        let words = ["app", "display", "network", "app, display", "app (contract gap: the menu can't be read)", "app (a (b: c): d)", "display (x)", "app, network (y: z), display"]
        let stepPool = ["open the demo folder", "a: b", "it's \"quoted\"", "back\\slash", "ends with \\", "(paren: x)", "unbalanced ( here", "ünï ✓ 🙂", "x:y", "line one; line two",
                        "step 1: open; step 2: look", "NOT RUN: needs app: nested", " leading space", "trailing space "]
        var withSteps = 0, without = 0
        for round in 0..<120 {
            let needs = rng.pick(words)
            let choice = rng.int(0...5)
            let stepText = rng.pick(stepPool) + (rng.chance(50) ? " " + rng.pick(stepPool) : "")
            let value: String, want: String?
            switch choice {
            case 0: value = "NOT RUN: needs \(needs)"; want = nil
            case 1: value = "NOT RUN: needs \(needs): "; want = nil
            case 2: value = "NOT RUN: needs \(needs) (open: \(stepText)"; want = nil
            default: value = "NOT RUN: needs \(needs): \(stepText)"; want = stepText
            }
            if want == nil { without += 1 } else { withSteps += 1 }
            let layout = rng.chance(50) ? Layout.sameLine : .nextLine
            let got = try await steps(Self.literal(value), layout: layout)
            #expect(got == want, "clause 1.5 (seed \(seed), round \(round)): `\(value)`: expected \(String(describing: want)), got \(String(describing: got))")
            #expect(StepsOracle.steps(ofString: value) == want, "instrument fault (seed \(seed), round \(round)): the oracle disagrees with the generator on `\(value)`")
        }
        #expect(withSteps > 50 && without > 15, "instrument fault (seed \(seed)): \(withSteps) rounds with steps and \(without) without")
    }

    // clear-clause: evidence#1.5
    @Test("evidence#1.5: fuzz: damaged .disabled( strings never crash the reader, and steps are given only for a disabled test, as the oracle reads them")
    func fuzzSteps() async throws {
        var rng = seededGenerator(150)
        let seed = rng.seed
        let pieces = ["NOT RUN: needs ", "NOT RUN: needs app", ": ", ":", " ", "(", ")", "\\", "\\\"", "\"", "app", "display", "open it", "é", "\u{0}", "🙂", "\n", "\t", "NOT RUN", ", ", "x: y", "\\\\"]
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL be."])
        var files: [(String, [String])] = []
        for n in 0..<100 {
            let body = (0..<rng.int(1...10)).map { _ in rng.pick(pieces) }.joined()
            let argument: String
            switch rng.int(0...3) {
            case 0: argument = Self.literal(body)
            case 1: argument = "\"" + body                           // never closed
            case 2: argument = body                                  // not a literal
            default: argument = Self.literal("NOT RUN: needs app" + (rng.chance(50) ? ": " : "") + body)
            }
            let lines = Self.block(name: "a#1.1: fuzz \(n)", argument: argument.replacingOccurrences(of: "\n", with: " "), layout: rng.chance(50) ? .sameLine : .nextLine)
            let path = "units/u/tests/audit/a/F\(String(format: "%03d", n)).swift"
            p.writeLines(path, ["import Testing", ""] + lines)
            files.append((path, lines))
        }
        let a = try #require(try await indexOf(p).spec("a"))
        let tests = a.clause("1.1")?.tests ?? []
        #expect(tests.count == files.count, "clause 1.5 (seed \(seed)): expected \(files.count) tests, got \(tests.count)")
        for (test, file) in zip(tests, files) {
            let want = StepsOracle.steps(ofTestLines: file.1)
            #expect(test.steps == want, "clause 1.5 (seed \(seed)): \(file.0): expected \(String(describing: want)), got \(String(describing: test.steps)); lines \(file.1)")
            if test.steps != nil { #expect(test.isDisabled, "clause 1.5 (seed \(seed)): \(file.0): expected steps only for a disabled test") }
            #expect(test.steps?.isEmpty != true, "clause 1.5 (seed \(seed)): \(file.0): expected no empty steps, got an empty string")
        }
    }
}

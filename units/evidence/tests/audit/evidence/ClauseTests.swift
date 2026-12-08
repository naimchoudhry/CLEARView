import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 1.1: the specs and their live clauses.
@Suite("evidence#1.1")
struct ClauseTests {
    func clauseList(_ spec: EvidenceSpec?) -> [[String]] { (spec?.clauses ?? []).map { [$0.id, $0.statement] } }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: lists every spec in name order with its path, tier, units and live clauses")
    func listsSpecs() async throws {
        let p = Project()
        p.spec("zeta", tier: 0, units: "[u, v]", body: [
            "- [1.1] THE Z SHALL first.",
            "- [10.12] THE Z SHALL wrap over",
            "  two lines,",
            "    and a third, with gaps.",
            "  - Must not: be shown here.",
            "  more text after the sub-item",
            "- [3.4.5] THE Z SHALL have three numbers.",
            "- [2.1a] THE Z SHALL have a letter.",
            "- [4.1] RETIRED on 2026-12-01",
            "- [4.2] MOVED to other#1.1",
            "- [4.3] SUPERSEDED by 4.4",
            "- [4.4] THE Z SHALL be last.",
        ])
        p.spec("mid", under: "specs/policies", tier: nil, units: "solo", body: ["- [1.1] THE MID SHALL be."])
        p.spec("alpha", under: "specs/deep/er", tier: 1, units: "[v]", body: ["- [1.1] THE ALPHA SHALL be."])
        let index = try await indexOf(p)
        #expect(index.specs.map(\.name) == ["alpha", "mid", "zeta"], "clause 1.1: expected specs alpha, mid, zeta in name order, got \(index.specs.map(\.name))")
        let alpha = try #require(index.spec("alpha")), mid = try #require(index.spec("mid")), zeta = try #require(index.spec("zeta"))
        #expect(alpha.requirementsPath == "specs/deep/er/alpha/requirements.md", "clause 1.1: expected path specs/deep/er/alpha/requirements.md, got \(alpha.requirementsPath)")
        #expect(mid.requirementsPath == "specs/policies/mid/requirements.md", "clause 1.1: expected path specs/policies/mid/requirements.md, got \(mid.requirementsPath)")
        #expect(zeta.requirementsPath == "specs/zeta/requirements.md", "clause 1.1: expected path specs/zeta/requirements.md, got \(zeta.requirementsPath)")
        let tiers: [Int] = [alpha.tier, mid.tier, zeta.tier]
        let expectedTiers: [Int] = [1, 3, 0]
        #expect(tiers == expectedTiers, "clause 1.1: expected tiers [1, 3, 0] (3 when none), got \(tiers)")
        #expect(alpha.units == ["v"], "clause 1.1: expected units [v], got \(alpha.units)")
        #expect(mid.units == ["solo"], "clause 1.1: expected units [solo] from the bare name, got \(mid.units)")
        #expect(zeta.units == ["u", "v"], "clause 1.1: expected units [u, v], got \(zeta.units)")
        let expected = [
            ["1.1", "THE Z SHALL first."],
            ["10.12", "THE Z SHALL wrap over two lines, and a third, with gaps."],
            ["3.4.5", "THE Z SHALL have three numbers."],
            ["2.1a", "THE Z SHALL have a letter."],
            ["4.4", "THE Z SHALL be last."],
        ]
        let got = clauseList(zeta)
        #expect(got == expected, "clause 1.1: expected \(expected) (wrapped lines joined by single spaces, the statement ending at the first sub-item, tombstones left out), got \(got)")
    }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: a statement joins its wrapped lines with single spaces and ends at the first sub-item")
    func statementWrapping() async throws {
        let p = Project()
        p.spec("w", body: [
            "- [1.1] WHEN a file opens, THE B SHALL show",
            "  it.",
            "  - Example: x → y",
            "- [1.2] one",
            "  two",
            "     three",
            "",
            "  after a blank line",
            "- [1.3] solo",
            "  - Must not: a",
            "    continuation",
            "  trailing",
        ])
        let w = try #require(try await indexOf(p).spec("w"))
        #expect(w.clause("1.1")?.statement == "WHEN a file opens, THE B SHALL show it.", "clause 1.1: expected \"WHEN a file opens, THE B SHALL show it.\", got \(w.clause("1.1")?.statement ?? "nil")")
        #expect(w.clause("1.2")?.statement == "one two three", "clause 1.1: expected \"one two three\" (a blank line ends the clause), got \(w.clause("1.2")?.statement ?? "nil")")
        #expect(w.clause("1.3")?.statement == "solo", "clause 1.1: expected \"solo\", got \(w.clause("1.3")?.statement ?? "nil")")
    }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: must not list a folder without requirements.md, a line indented four spaces or more, or a tombstone")
    func mustNotList() async throws {
        let p = Project()
        p.spec("m", body: [
            "- [1.1] THE M SHALL live.",
            "    - [1.2] indented four spaces.",
            "        - [1.3] indented eight spaces.",
            "\t- [1.4] indented by a tab",
            "- [1.5] SUPERSEDED by 1.1 on 2026-12-01",
            "- [1.6] RETIRED on 2026-12-01",
            "- [1.7] MOVED to n#1.1",
            "- [1] one number only.",
            "- [A.1] letters.",
            "- [1.1A] capital letter.",
            "- [1.1ab] two letters.",
            "- [1.] trailing dot.",
            "Not a clause [1.8] THE M SHALL not.",
        ])
        p.write("specs/nofile/notes.md", "- [1.1] THE NOFILE SHALL not be listed.\n")
        p.write("specs/empty/readme.md", "x\n")
        let index = try await indexOf(p)
        #expect(index.specs.map(\.name) == ["m"], "clause 1.1: expected only spec m (no folder without requirements.md), got \(index.specs.map(\.name))")
        let ids = index.spec("m")?.clauses.map(\.id) ?? []
        #expect(ids == ["1.1"], "clause 1.1: expected only clause 1.1 (no 4-space line, tombstone or malformed ID), got \(ids)")
    }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: a clause line indented three spaces counts and one indented four does not")
    func indentBoundary() async throws {
        let p = Project()
        p.spec("i", body: ["   - [1.1] THREE spaces.", "    - [1.2] FOUR spaces.", " - [1.3] ONE space."])
        let ids = try await indexOf(p).spec("i")?.clauses.map(\.id) ?? []
        #expect(ids == ["1.1", "1.3"], "clause 1.1: expected clauses [1.1, 1.3] (three spaces count, four don't), got \(ids)")
    }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: example: specs b and policies/a")
    func exampleTwoSpecs() async throws {
        let p = Project()
        p.spec("b", tier: 2, units: "[u]", body: [
            "- [1.1] WHEN a file opens, THE B SHALL show",
            "  it.",
            "  - Example: x → y",
            "- [1.2] SUPERSEDED by 1.3 on 2026-12-01 (delta CV-1)",
            "- [1.3] THE B SHALL hide it.",
        ])
        p.spec("a", under: "specs/policies", tier: nil, units: "v", body: ["- [1.1] THE A SHALL be."])
        let index = try await indexOf(p)
        #expect(index.specs.map(\.name) == ["a", "b"], "clause 1.1: expected specs [a, b], got \(index.specs.map(\.name))")
        let a = try #require(index.spec("a")), b = try #require(index.spec("b"))
        #expect(a.tier == 3, "clause 1.1: expected a to be Tier 3, got \(a.tier)")
        #expect(a.units == ["v"], "clause 1.1: expected a's units [v], got \(a.units)")
        #expect(clauseList(a) == [["1.1", "THE A SHALL be."]], "clause 1.1: expected a's clause 1.1 \"THE A SHALL be.\", got \(clauseList(a))")
        #expect(b.tier == 2, "clause 1.1: expected b to be Tier 2, got \(b.tier)")
        #expect(b.units == ["u"], "clause 1.1: expected b's units [u], got \(b.units)")
        let expected = [["1.1", "WHEN a file opens, THE B SHALL show it."], ["1.3", "THE B SHALL hide it."]]
        #expect(clauseList(b) == expected, "clause 1.1: expected b's clauses \(expected), got \(clauseList(b))")
    }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: example: a folder without clear/rules.md is not a CLEAR project")
    func exampleNotAProject() async throws {
        let p = Project(rules: false)
        p.spec("a", body: ["- [1.1] THE A SHALL be."])
        let error = await errorOf { () async throws(EvidenceError) -> EvidenceIndex in try await makeReader().index(of: p.root) }
        #expect(error == .notACLEARProject, "clause 1.1: expected notACLEARProject, got \(String(describing: error))")
        p.write("clear/other.md", "x\n")
        let again = await errorOf { () async throws(EvidenceError) -> EvidenceIndex in try await makeReader().index(of: p.root) }
        #expect(again == .notACLEARProject, "clause 1.1: expected notACLEARProject with clear/ but no rules.md, got \(String(describing: again))")
    }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: example: a specs folder holding only notes.md has no spec notes")
    func exampleNotesFolder() async throws {
        let p = Project()
        p.write("specs/notes/notes.md", "- [1.1] THE NOTES SHALL not count.\n")
        p.spec("real", body: ["- [1.1] THE REAL SHALL be."])
        let index = try await indexOf(p)
        #expect(index.spec("notes") == nil, "clause 1.1: expected no spec notes, got \(String(describing: index.spec("notes")))")
        #expect(index.specs.map(\.name) == ["real"], "clause 1.1: expected only [real], got \(index.specs.map(\.name))")
    }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: property: generated requirements files read as the oracle reads them")
    func propertyClauses() async throws {
        var rng = seededGenerator(11)
        let seed = rng.seed
        let p = Project()
        struct Expected { let name: String; let path: String; let tier: Int; let units: [String]; let clauses: [ClauseOracle.Clause] }
        var expected: [Expected] = []
        let words = ["WHEN", "THE", "SHALL", "show", "a", "file", "it,", "x→y", "(see 1.2)", "`code`", "[1.1]", "—", "ünï"]
        for n in 0..<120 {
            let name = String(format: "s%03d", n)
            var body: [String] = []
            var counter = 1
            let count = rng.int(0...8)
            for _ in 0..<count {
                if rng.chance(15) { body.append("### Requirement \(counter)"); body.append("") }
                if rng.chance(10) { body.append("Some prose with - [9.9] inside it.") }
                counter += 1
                var id = "\(counter).\(rng.int(1...20))"
                if rng.chance(15) { id += ".\(rng.int(1...9))" }
                if rng.chance(15) { id += String(UnicodeScalar(UInt8(97 + rng.int(0...25)))) }
                var text = (0..<rng.int(1...6)).map { _ in rng.pick(words) }.joined(separator: " ")
                if rng.chance(25) { text = rng.pick(["SUPERSEDED", "RETIRED", "MOVED"]) + " " + text }
                body.append("\(String(repeating: " ", count: rng.chance(10) ? rng.int(1...3) : 0))- [\(id)] \(text)")
                for _ in 0..<(rng.chance(40) ? rng.int(1...3) : 0) {
                    body.append(String(repeating: " ", count: rng.int(1...6)) + (0..<rng.int(1...5)).map { _ in rng.pick(words) }.joined(separator: " "))
                }
                for _ in 0..<(rng.chance(40) ? rng.int(1...2) : 0) {
                    body.append("  - \(rng.pick(["Must not", "Example", "Decided"])): \(rng.pick(words)) \(rng.pick(words))")
                    if rng.chance(50) { body.append("    wrapped sub-item text") }
                    if rng.chance(30) { body.append("    - [\(counter).99] nested clause lookalike") }
                    if rng.chance(30) { body.append("      deeper \(rng.pick(words))") }
                }
                if rng.chance(30) { body.append("") }
            }
            let tier: Int? = rng.pick([nil, 0, 1, 2, 3])
            let unitNames = (0..<rng.int(1...3)).map { "u\(n)x\($0)" }
            let unitsText = unitNames.count == 1 && rng.chance(50) ? unitNames[0] : "[\(unitNames.joined(separator: ", "))]"
            let parent = rng.pick(["specs", "specs/policies", "specs/a/b"])
            let path = p.spec(name, under: parent, tier: tier, units: unitsText, body: body)
            let text = p.read(path)
            expected.append(Expected(name: name, path: path, tier: tier ?? 3, units: unitNames, clauses: ClauseOracle.clauses(in: text)))
        }
        let index = try await indexOf(p)
        #expect(index.specs.map(\.name) == expected.map(\.name), "clause 1.1 (seed \(seed)): expected specs in name order \(expected.count) of them, got \(index.specs.count)")
        for (spec, want) in zip(index.specs, expected) {
            #expect(spec.requirementsPath == want.path, "clause 1.1 (seed \(seed)): \(want.name) expected path \(want.path), got \(spec.requirementsPath)")
            #expect(spec.tier == want.tier, "clause 1.1 (seed \(seed)): \(want.name) expected tier \(want.tier), got \(spec.tier)")
            #expect(spec.units == want.units, "clause 1.1 (seed \(seed)): \(want.name) expected units \(want.units), got \(spec.units)")
            let got = spec.clauses.map { ClauseOracle.Clause(id: $0.id, statement: $0.statement) }
            #expect(got == want.clauses, "clause 1.1 (seed \(seed)): \(want.name) expected clauses \(want.clauses), got \(got)")
        }
    }
}

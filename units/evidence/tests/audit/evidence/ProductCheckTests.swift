import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 2.5: how a clause's check on the built product stands, from its report row's `product_check`.
@Suite("evidence#2.5")
struct ProductCheckTests {
    /// A project with spec `a` (clauses 1.1 to 1.4) whose newest report holds `rows`.
    func project(_ rows: [[String: Any]], ids: [String] = ["1.1", "1.2", "1.3", "1.4"]) throws -> Project {
        let p = Project()
        p.spec("a", body: ids.map { "- [\($0)] THE A SHALL \($0)." })
        try p.initGit()
        try p.commitRecords(["a/reports/r.json": Records.report(spec: "a", writtenAt: "2026-12-10T10:00:00Z", rawRows: rows)])
        return p
    }

    func row(_ id: String, _ result: String = "PASS", _ notes: String = "", check: Any? = nil, omitCheck: Bool = false) -> [String: Any] {
        var out: [String: Any] = ["id": id, "result": result, "notes": notes]
        if !omitCheck { out["product_check"] = check ?? NSNull() }
        return out
    }

    func check(_ rows: [[String: Any]], _ id: String = "1.1") async throws -> (EvidenceResult?, EvidenceProductCheck?) {
        let a = try #require(try await indexOf(try project(rows)).spec("a"))
        let result = a.clause(id)?.result
        return (result, result?.productCheck)
    }

    // clear-clause: evidence#2.5
    @Test("evidence#2.5: example: a row checked by the auditor, with an observation and a field it doesn't know, gives PASS, its notes, the auditor, no waiting and the observation")
    func exampleObserved() async throws {
        let (result, productCheck) = try await check([row("1.1", "PASS", "observed by the auditor in 1.5 (11)",
            check: ["by": "auditor", "waits": NSNull(), "observation": "specs/a/observed/1.5-11.md", "x": [1]])])
        #expect(result?.outcome == .pass && result?.notes == "observed by the auditor in 1.5 (11)", "clause 2.5: expected 1.1 PASS with those notes, got \(String(describing: result))")
        let want = EvidenceProductCheck(checkedBy: .auditor, waitsFor: nil, observation: "specs/a/observed/1.5-11.md")
        #expect(productCheck == want, "clause 2.5: expected \(want), got \(String(describing: productCheck))")
    }

    // clear-clause: evidence#2.5
    @Test("evidence#2.5: example: waiting for a person, checked by a person, checked by another word, and a product_check that isn't an object, null or missing")
    func exampleOthers() async throws {
        let rows = [
            row("1.1", "NOT RUN", check: ["by": NSNull(), "waits": "person", "observation": NSNull()]),
            row("1.2", check: ["by": "person"]),
            row("1.3", check: ["by": "team"]),
            row("1.4", check: 3),
        ]
        let a = try #require(try await indexOf(try project(rows)).spec("a"))
        let got = ["1.1", "1.2", "1.3", "1.4"].map { a.clause($0)?.result?.productCheck }
        let want: [EvidenceProductCheck?] = [
            EvidenceProductCheck(checkedBy: nil, waitsFor: .person, observation: nil),
            EvidenceProductCheck(checkedBy: .person, waitsFor: nil, observation: nil),
            EvidenceProductCheck(checkedBy: .other("team"), waitsFor: nil, observation: nil),
            nil,
        ]
        #expect(got == want, "clause 2.5: expected \(want), got \(got)")
        let nullOne = try await check([row("1.1", check: nil)])
        #expect(nullOne.0 != nil && nullOne.1 == nil, "clause 2.5: a null product_check: expected the result and no product check, got \(nullOne)")
        let missing = try await check([row("1.1", omitCheck: true)])
        #expect(missing.0 != nil && missing.1 == nil, "clause 2.5: no product_check: expected the result and no product check, got \(missing)")
    }

    // clear-clause: evidence#2.5
    @Test("evidence#2.5: Must not: a report row written before PROC-18, or whose product_check isn't an object, gives a product check, whatever else the row holds")
    func rowsWithoutObject() async throws {
        let values: [(String, Any)] = [("a number", 3), ("a string", "auditor"), ("true", true), ("a list", ["by", "auditor"]), ("a list of an object", [["by": "auditor"]]),
                                       ("null", NSNull()), ("an empty list", [Any]())]
        for (label, value) in values {
            let (result, productCheck) = try await check([row("1.1", "PASS", "n", check: value)])
            #expect(result == EvidenceResult(outcome: .pass, notes: "n"), "clause 2.5: product_check \(label): expected the plain result, got \(String(describing: result))")
            #expect(productCheck == nil, "clause 2.5: product_check \(label): expected none, got \(String(describing: productCheck))")
        }
        var older = row("1.1", "PASS", "n", omitCheck: true)
        older["by"] = "auditor"
        older["waits"] = "person"
        older["observation"] = "specs/a/observed/x.md"
        older["product_checks"] = ["by": "person"]
        let (_, productCheck) = try await check([older])
        #expect(productCheck == nil, "clause 2.5: a row with by, waits and observation beside it and no product_check: expected none, got \(String(describing: productCheck))")
        let plain = try await check([row("1.1", "PASS", "n", omitCheck: true)])
        #expect(plain.0 == EvidenceResult(outcome: .pass, notes: "n"), "clause 2.5: a row with no product_check: expected EvidenceResult(pass, n) with none, got \(String(describing: plain.0))")
    }

    // clear-clause: evidence#2.5
    @Test("evidence#2.5: by and waits are person, auditor or another word kept as written, and no one when null, missing or not a string; observation is read where it is a string")
    func fieldReadings() async throws {
        let words: [(Any, EvidenceChecker?)] = [
            ("person", .person), ("auditor", .auditor), ("team", .other("team")), ("Person", .other("Person")), ("AUDITOR", .other("AUDITOR")),
            (" person", .other(" person")), ("auditor ", .other("auditor ")), ("", .other("")), ("é", .other("é")),
            (NSNull(), nil), (5, nil), (true, nil), (["person"], nil), (["by": "person"], nil), (1.5, nil),
        ]
        for (value, want) in words {
            let both = try await check([row("1.1", check: ["by": value, "waits": value])])
            let expected = EvidenceProductCheck(checkedBy: want, waitsFor: want, observation: nil)
            #expect(both.1 == expected, "clause 2.5: by and waits \(value): expected \(expected), got \(String(describing: both.1))")
        }
        let missing = try await check([row("1.1", check: ["observation": "f.md"])])
        #expect(missing.1 == EvidenceProductCheck(checkedBy: nil, waitsFor: nil, observation: "f.md"), "clause 2.5: no by and no waits: expected no one for each, got \(String(describing: missing.1))")
        let observations: [(Any, String?)] = [("specs/a/observed/1.5-11.md", "specs/a/observed/1.5-11.md"), ("", ""), (" x y ", " x y "), (NSNull(), nil), (5, nil), (true, nil), (["f.md"], nil), (["a": "b"], nil)]
        for (value, want) in observations {
            let got = try await check([row("1.1", check: ["by": "auditor", "observation": value])])
            #expect(got.1?.observation == want, "clause 2.5: observation \(value): expected \(String(describing: want)), got \(String(describing: got.1?.observation))")
        }
    }

    // clear-clause: evidence#2.5
    @Test("evidence#2.5: an empty product_check object, and one holding only fields it doesn't know, is a product check that says no one and no observation")
    func emptyObject() async throws {
        for object in [[String: Any](), ["x": 1], ["by": NSNull(), "waits": NSNull(), "observation": NSNull()], ["extra": ["by": "person"]]] as [[String: Any]] {
            let got = try await check([row("1.1", check: object)])
            #expect(got.1 == EvidenceProductCheck(checkedBy: nil, waitsFor: nil, observation: nil), "clause 2.5: product_check \(object): expected a check with no one and no observation, got \(String(describing: got.1))")
        }
    }

    // clear-clause: evidence#2.5
    @Test("evidence#2.5: each clause of the newest report has its own product check; a clause the report doesn't list, an older report's rows and a clause that isn't live have none")
    func perClauseAndNewestReport() async throws {
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL one.", "- [1.2] THE A SHALL two.", "- [1.3] THE A SHALL three."])
        try p.initGit()
        try p.commitRecords([
            "a/reports/old.json": Records.report(spec: "a", writtenAt: "2026-12-09T10:00:00Z", rawRows: [
                row("1.1", check: ["by": "person"]), row("1.2", check: ["by": "person"]), row("1.3", check: ["by": "person"])]),
            "a/reports/new.json": Records.report(spec: "a", writtenAt: "2026-12-10T10:00:00Z", rawRows: [
                row("1.1", "PASS", "x", check: ["by": "auditor", "observation": "o.md"]), row("1.2", "NOT RUN", "y", check: ["waits": "person"]),
                row("9.9", check: ["by": "person"])]),
        ])
        let a = try #require(try await indexOf(p).spec("a"))
        #expect(a.clause("1.1")?.result?.productCheck == EvidenceProductCheck(checkedBy: .auditor, waitsFor: nil, observation: "o.md"), "clause 2.5: expected 1.1's own check from the newest report, got \(String(describing: a.clause("1.1")?.result))")
        #expect(a.clause("1.2")?.result?.productCheck == EvidenceProductCheck(checkedBy: nil, waitsFor: .person, observation: nil), "clause 2.5: expected 1.2's own check, got \(String(describing: a.clause("1.2")?.result))")
        #expect(a.clause("1.3")?.result == nil, "clause 2.5: expected 1.3, which the newest report doesn't list, to have no result and so no check, got \(String(describing: a.clause("1.3")?.result))")
        #expect(a.clauses.map(\.id) == ["1.1", "1.2", "1.3"], "clause 2.5: expected 9.9, no live clause, left out, got \(a.clauses.map(\.id))")
    }

    static let valuePool: [Any] = ["person", "auditor", "team", "", " person", NSNull(), 5, true, ["person"], ["by": "person"], "specs/a/observed/1.5-11.md", "o.md"]

    /// What 2.5 says a `product_check` value reads as.
    static func oracle(_ value: Any?) -> EvidenceProductCheck? {
        guard let object = value as? [String: Any] else { return nil }
        func checker(_ v: Any?) -> EvidenceChecker? {
            guard let s = v as? String else { return nil }
            return s == "person" ? .person : s == "auditor" ? .auditor : .other(s)
        }
        return EvidenceProductCheck(checkedBy: checker(object["by"]), waitsFor: checker(object["waits"]), observation: object["observation"] as? String)
    }

    // clear-clause: evidence#2.5
    @Test("evidence#2.5: property: generated rows give each clause the product check the clause reads from its row, and the result as before")
    func propertyChecks() async throws {
        var rng = seededGenerator(25)
        let seed = rng.seed
        var objects = 0, none = 0
        for round in 0..<110 {
            let ids = (1...4).map { "1.\($0)" }
            var rows: [[String: Any]] = []
            var want: [String: (EvidenceResult, EvidenceProductCheck?)] = [:]
            for id in ids where rng.chance(80) {
                let result = rng.pick(["PASS", "FAIL", "NOT RUN", "BACKLOG"]), notes = "n \(rng.int(0...99))"
                var value: Any?
                switch rng.int(0...4) {
                case 0: value = nil
                case 1: value = rng.pick([3, "x", NSNull(), [1], true] as [Any])
                default:
                    var object: [String: Any] = [:]
                    for key in ["by", "waits", "observation", "x", "y"] where rng.chance(60) { object[key] = rng.pick(Self.valuePool) }
                    value = object
                }
                rows.append(value == nil ? row(id, result, notes, omitCheck: true) : row(id, result, notes, check: value))
                let outcome: EvidenceOutcome = result == "PASS" ? .pass : result == "FAIL" ? .fail : result == "NOT RUN" ? .notRun : .backlog
                let productCheck = Self.oracle(value)
                if productCheck == nil { none += 1 } else { objects += 1 }
                want[id] = (EvidenceResult(outcome: outcome, notes: notes, productCheck: productCheck), productCheck)
            }
            let a = try #require(try await indexOf(try project(rows)).spec("a"))
            for id in ids {
                let got = a.clause(id)?.result
                #expect(got == want[id]?.0, "clause 2.5 (seed \(seed), round \(round)): \(id): expected \(String(describing: want[id]?.0)), got \(String(describing: got))")
            }
        }
        #expect(objects > 100 && none > 40, "instrument fault (seed \(seed)): \(objects) objects and \(none) rows without one were generated")
    }
}

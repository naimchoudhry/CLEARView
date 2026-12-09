import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 2.3: each spec's newest report.
@Suite("evidence#2.3")
struct ReportTests {
    func project(_ records: [String: String], specs: [String: [String]] = ["a": ["1.1", "2.1"]]) throws -> Project {
        let p = Project()
        for (name, ids) in specs { p.spec(name, body: ids.map { "- [\($0)] THE \(name.uppercased()) SHALL \($0)." }) }
        try p.initGit()
        try p.commitRecords(records)
        return p
    }

    func row(_ id: String, _ result: String, _ notes: String = "") -> Records.Row { Records.Row(id: id, result: result, notes: notes) }

    // clear-clause: evidence#2.3
    @Test("evidence#2.3: example: the newest report of a spec by written_at gives its verdict and its live clauses' results")
    func exampleNewest() async throws {
        let p = try project([
            "a/reports/r1.json": Records.report(spec: "a", verdict: "FAIL", writtenAt: "2026-12-08T10:00:00Z", rows: [row("1.1", "FAIL")]),
            "a/reports/r2.json": Records.report(spec: "a", verdict: "PASS", writtenAt: "2026-12-08T11:00:00Z", rows: [
                row("1.1", "PASS", "checked by hand by Sam on 2026-12-08 (needs app)"), row("9.9", "PASS"),
            ]),
        ])
        let a = try #require(try await indexOf(p).spec("a"))
        #expect(a.report == EvidenceReport(verdict: "PASS", writtenAt: "2026-12-08T11:00:00Z"), "clause 2.3: expected r2's report (PASS, 2026-12-08T11:00:00Z), got \(String(describing: a.report))")
        #expect(a.clause("1.1")?.result == EvidenceResult(outcome: .pass, notes: "checked by hand by Sam on 2026-12-08 (needs app)"),
                "clause 2.3: expected 1.1 PASS with the hand-check notes, got \(String(describing: a.clause("1.1")?.result))")
        #expect(a.clause("2.1")?.result == nil, "clause 2.3: expected 2.1 to have no result, got \(String(describing: a.clause("2.1")?.result))")
        #expect(a.clauses.map(\.id) == ["1.1", "2.1"], "clause 2.3: expected 9.9, no live clause, left out; clauses [1.1, 2.1], got \(a.clauses.map(\.id))")
    }

    // clear-clause: evidence#2.3
    @Test("evidence#2.3: example: a branch with no b/reports/ gives spec b no report")
    func exampleNoReports() async throws {
        let p = try project(["a/reports/r1.json": Records.report(spec: "a", writtenAt: "2026-12-08T10:00:00Z", rows: [row("1.1", "PASS")])],
                            specs: ["a": ["1.1"], "b": ["1.1", "1.2"]])
        let index = try await indexOf(p)
        let b = try #require(index.spec("b"))
        #expect(b.report == nil, "clause 2.3: expected spec b to have no report, got \(String(describing: b.report))")
        #expect(b.clauses.allSatisfy { $0.result == nil }, "clause 2.3: expected no results for b's clauses")
        #expect(index.spec("a")?.clause("1.1")?.result?.outcome == .pass, "clause 2.3: expected spec a's report unaffected, got \(String(describing: index.spec("a")?.clause("1.1")?.result))")
    }

    // clear-clause: evidence#2.3
    @Test("evidence#2.3: PASS, FAIL, NOT RUN and BACKLOG are read as such, any other result as written")
    func outcomes() async throws {
        let ids = ["1.1", "1.2", "1.3", "1.4", "1.5", "1.6"]
        let p = try project(["a/reports/r.json": Records.report(spec: "a", verdict: "FAIL", writtenAt: "2026-12-08T10:00:00Z", rows: [
            row("1.1", "PASS", "n1"), row("1.2", "FAIL", "n2"), row("1.3", "NOT RUN", "n3"), row("1.4", "BACKLOG", "n4"),
            row("1.5", "WAIVED", "n5"), row("1.6", "Needs Review", "n6"),
        ])], specs: ["a": ids])
        let a = try #require(try await indexOf(p).spec("a"))
        let expected: [EvidenceResult] = [
            EvidenceResult(outcome: .pass, notes: "n1"), EvidenceResult(outcome: .fail, notes: "n2"),
            EvidenceResult(outcome: .notRun, notes: "n3"), EvidenceResult(outcome: .backlog, notes: "n4"),
            EvidenceResult(outcome: .other("WAIVED"), notes: "n5"), EvidenceResult(outcome: .other("Needs Review"), notes: "n6"),
        ]
        let got = ids.map { a.clause($0)?.result }
        #expect(got == expected.map { Optional($0) }, "clause 2.3: expected \(expected), got \(got)")
        #expect(a.report?.verdict == "FAIL", "clause 2.3: expected the verdict FAIL as written, got \(String(describing: a.report?.verdict))")
    }

    // clear-clause: evidence#2.3
    @Test("evidence#2.3: only JSON files in the spec's own reports folder count, and a clause the report doesn't list has no result")
    func scope() async throws {
        let p = try project([
            "a/reports/r1.json": Records.report(spec: "a", writtenAt: "2026-12-08T10:00:00Z", rows: [row("1.1", "PASS", "a's")]),
            "a/reports/newer.md": "written_at: 2026-12-09T10:00:00Z\n",
            "a/reports/newer.txt": "{\"written_at\": \"2026-12-09T10:00:00Z\", \"verdict\": \"FAIL\"}",
            "a/other/r9.json": Records.report(spec: "a", verdict: "FAIL", writtenAt: "2026-12-09T10:00:00Z", rows: [row("1.1", "FAIL")]),
            "b/reports/r2.json": Records.report(spec: "b", verdict: "FAIL", writtenAt: "2026-12-09T12:00:00Z", rows: [row("1.1", "FAIL", "b's")]),
        ], specs: ["a": ["1.1", "1.2"], "b": ["1.1"]])
        let index = try await indexOf(p)
        let a = try #require(index.spec("a")), b = try #require(index.spec("b"))
        #expect(a.report == EvidenceReport(verdict: "PASS", writtenAt: "2026-12-08T10:00:00Z"), "clause 2.3: expected a's only JSON report in reports/, got \(String(describing: a.report))")
        #expect(a.clause("1.1")?.result == EvidenceResult(outcome: .pass, notes: "a's"), "clause 2.3: expected a#1.1 PASS \"a's\", got \(String(describing: a.clause("1.1")?.result))")
        #expect(a.clause("1.2")?.result == nil, "clause 2.3: expected a clause the report doesn't list to have no result, got \(String(describing: a.clause("1.2")?.result))")
        #expect(b.report == EvidenceReport(verdict: "FAIL", writtenAt: "2026-12-09T12:00:00Z"), "clause 2.3: expected b's report, got \(String(describing: b.report))")
    }

    // clear-clause: evidence#2.3
    @Test("evidence#2.3: the newest is by written_at, not by file name or order")
    func newestIsByWrittenAt() async throws {
        let p = try project([
            "a/reports/z-oldest.json": Records.report(spec: "a", verdict: "FAIL", writtenAt: "2026-12-01T10:00:00Z", rows: [row("1.1", "FAIL")]),
            "a/reports/m-newest.json": Records.report(spec: "a", verdict: "PASS", writtenAt: "2026-12-09T08:00:00Z", rows: [row("1.1", "PASS")]),
            "a/reports/a-middle.json": Records.report(spec: "a", verdict: "FAIL", writtenAt: "2026-12-05T23:59:59Z", rows: [row("1.1", "FAIL")]),
        ])
        let a = try #require(try await indexOf(p).spec("a"))
        #expect(a.report == EvidenceReport(verdict: "PASS", writtenAt: "2026-12-09T08:00:00Z"), "clause 2.3: expected m-newest.json's report, got \(String(describing: a.report))")
    }

    // clear-clause: evidence#2.3
    @Test("evidence#2.3: property: each of many specs gets its newest report and its live clauses' results")
    func propertyReports() async throws {
        var rng = seededGenerator(23)
        let seed = rng.seed
        let p = Project()
        var records: [String: String] = [:]
        struct Want { let verdict: String; let writtenAt: String; let results: [String: EvidenceResult] }
        var wants: [String: Want] = [:]
        let outcomes: [(String, EvidenceOutcome)] = [("PASS", .pass), ("FAIL", .fail), ("NOT RUN", .notRun), ("BACKLOG", .backlog), ("WAIVED", .other("WAIVED"))]
        for n in 0..<110 {
            let name = String(format: "r%03d", n)
            let live = (1...5).map { "\($0).1" }
            p.spec(name, body: live.map { "- [\($0)] THE R SHALL \($0)." })
            // Every second spec has a report, so that at least 55 do whatever the seed.
            let reportCount = rng.int(n % 2 == 0 ? 1...4 : 0...4)
            var times = Set<Int>()
            while times.count < reportCount { times.insert(rng.int(0...20000)) }
            var newest: (Int, Want)?
            for (k, minutes) in times.enumerated() {
                let at = Records.time(minutes: minutes)
                let verdict = rng.pick(["PASS", "FAIL", "BACKLOG"])
                var rows: [Records.Row] = []
                var results: [String: EvidenceResult] = [:]
                for id in live + ["9.1", "9.2"] where rng.chance(60) {
                    let (text, outcome) = rng.pick(outcomes)
                    let notes = "note \(rng.int(0...999)) for \(id) in \(name)"
                    rows.append(row(id, text, notes))
                    if live.contains(id) { results[id] = EvidenceResult(outcome: outcome, notes: notes) }
                }
                records["\(name)/reports/\(String(format: "%02d", reportCount - k))-\(rng.int(0...99)).json"] = Records.report(spec: name, verdict: verdict, writtenAt: at, rows: rows)
                if newest == nil || minutes > newest!.0 { newest = (minutes, Want(verdict: verdict, writtenAt: at, results: results)) }
            }
            if let newest { wants[name] = newest.1 }
        }
        try p.initGit()
        try p.commitRecords(records)
        let index = try await indexOf(p)
        #expect(index.records == .read, "clause 2.3 (seed \(seed)): expected the records read, got \(index.records)")
        for spec in index.specs {
            let want = wants[spec.name]
            #expect(spec.report == want.map { EvidenceReport(verdict: $0.verdict, writtenAt: $0.writtenAt) }, "clause 2.3 (seed \(seed)): \(spec.name) expected report \(String(describing: want)), got \(String(describing: spec.report))")
            for clause in spec.clauses {
                #expect(clause.result == want?.results[clause.id], "clause 2.3 (seed \(seed)): \(spec.name)#\(clause.id) expected \(String(describing: want?.results[clause.id])), got \(String(describing: clause.result))")
            }
        }
        #expect(wants.count > 50, "instrument fault (seed \(seed)): only \(wants.count) specs had reports")
    }
}

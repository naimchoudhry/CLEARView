import Foundation
import Testing
import EvidenceContract
import Evidence

extension EvidenceGate2 {
    /// The approval of `.current` or `.lapsed`, whichever it is.
    var approval: EvidenceApproval? {
        switch self {
        case .current(let a), .lapsed(let a): return a
        case .none, .notApplicable: return nil
        }
    }
}

/// Requirement 2.4: each spec's newest Gate 2 approval.
@Suite("evidence#2.4")
struct ApprovalTests {
    func project(_ records: [String: String], tiers: [String: Int] = ["a": 2]) throws -> Project {
        let p = Project()
        for (name, tier) in tiers { p.spec(name, tier: tier, body: ["- [1.1] THE \(name.uppercased()) SHALL be."]) }
        try p.initGit()
        try p.commitRecords(records)
        return p
    }

    func approval(_ spec: String, _ ticket: String, by: String = "@sam", at: String, evidence: String = "0123456789ab", gate: String = "gate2-evidence") -> (String, String) {
        (Records.approvalPath(spec: spec, ticket: ticket, at: at, gate: gate), Records.approval(spec: spec, ticket: ticket, by: by, at: at, evidence: evidence))
    }

    func files(_ approvals: [(String, String)]) -> [String: String] { Dictionary(uniqueKeysWithValues: approvals) }

    // clear-clause: evidence#2.4
    @Test("evidence#2.4: example: a's Gate 2 approval is the newest gate2-evidence file, CV-2's, not a later Gate 1 one")
    func exampleNewest() async throws {
        let p = try project(files([
            approval("a", "CV-1", at: "2026-12-01T10:00:00Z"),
            approval("a", "CV-2", by: "@alex", at: "2026-12-02T10:00:00Z", evidence: "feedfacecafe"),
            approval("a", "CV-2", at: "2026-12-03T10:00:00Z", gate: "gate1-spec"),
        ]))
        let a = try #require(try await indexOf(p).spec("a"))
        let want = EvidenceApproval(ticket: "CV-2", by: "@alex", at: "2026-12-02T10:00:00Z", evidenceFingerprint: "feedfacecafe")
        #expect(a.gate2.approval == want, "clause 2.4: expected CV-2's approval \(want), got \(a.gate2)")
    }

    // clear-clause: evidence#2.4
    @Test("evidence#2.4: example: a Tier 3 spec with a Gate 2 approval on the branch doesn't apply")
    func exampleTier3() async throws {
        let p = try project(files([approval("c", "CV-1", at: "2026-12-01T10:00:00Z")]), tiers: ["c": 3])
        let c = try #require(try await indexOf(p).spec("c"))
        #expect(c.gate2 == .notApplicable, "clause 2.4: expected .notApplicable for a Tier 3 spec, got \(c.gate2)")
    }

    // clear-clause: evidence#2.4
    @Test("evidence#2.4: Tiers 0, 1 and 2 have an approval, Tier 3 has none even with no approval file")
    func tiers() async throws {
        let p = try project(files([
            approval("t0", "CV-1", at: "2026-12-01T10:00:00Z"), approval("t1", "CV-1", at: "2026-12-01T10:00:00Z"),
            approval("t2", "CV-1", at: "2026-12-01T10:00:00Z"), approval("t3", "CV-1", at: "2026-12-01T10:00:00Z"),
        ]), tiers: ["t0": 0, "t1": 1, "t2": 2, "t3": 3, "t3b": 3])
        let index = try await indexOf(p)
        for name in ["t0", "t1", "t2"] {
            #expect(index.spec(name)?.gate2.approval?.ticket == "CV-1", "clause 2.4: expected \(name) to have the CV-1 approval, got \(String(describing: index.spec(name)?.gate2))")
        }
        #expect(index.spec("t3")?.gate2 == .notApplicable, "clause 2.4: expected t3 .notApplicable, got \(String(describing: index.spec("t3")?.gate2))")
        #expect(index.spec("t3b")?.gate2 == .notApplicable, "clause 2.4: expected t3b (no approvals) .notApplicable, got \(String(describing: index.spec("t3b")?.gate2))")
    }

    // clear-clause: evidence#2.4
    @Test("evidence#2.4: a spec with no gate2-evidence file has none")
    func noneWithoutFile() async throws {
        let p = try project(files([
            approval("a", "CV-1", at: "2026-12-01T10:00:00Z", gate: "gate1-spec"),
            approval("b", "CV-1", at: "2026-12-01T10:00:00Z"),
        ]), tiers: ["a": 2, "b": 2, "c": 1])
        let index = try await indexOf(p)
        #expect(index.spec("a")?.gate2 == EvidenceGate2.none, "clause 2.4: expected a, with only a Gate 1 approval, to have none, got \(String(describing: index.spec("a")?.gate2))")
        #expect(index.spec("c")?.gate2 == EvidenceGate2.none, "clause 2.4: expected c, with no approvals, to have none, got \(String(describing: index.spec("c")?.gate2))")
        #expect(index.spec("b")?.gate2.approval?.ticket == "CV-1", "clause 2.4: expected b's own approval, got \(String(describing: index.spec("b")?.gate2))")
    }

    // clear-clause: evidence#2.4
    @Test("evidence#2.4: the newest is by the record's at, not by file name or ticket")
    func newestIsByAt() async throws {
        let early = Records.approval(spec: "a", ticket: "CV-9", at: "2026-12-01T10:00:00Z", evidence: "aaaaaaaaaaaa")
        let late = Records.approval(spec: "a", ticket: "CV-1", at: "2026-12-07T10:00:00Z", evidence: "bbbbbbbbbbbb")
        let p = try project([
            "a/approvals/CV-9/gate2-evidence-2026-12-30T100000Z.json": early,   // file name later, record earlier
            "a/approvals/CV-1/gate2-evidence-2026-12-01T100000Z.json": late,    // file name earlier, record later
        ])
        let a = try #require(try await indexOf(p).spec("a"))
        #expect(a.gate2.approval?.ticket == "CV-1" && a.gate2.approval?.at == "2026-12-07T10:00:00Z", "clause 2.4: expected CV-1's approval by `at`, got \(a.gate2)")
        #expect(a.gate2.approval?.evidenceFingerprint == "bbbbbbbbbbbb", "clause 2.4: expected the evidence bbbbbbbbbbbb, got \(String(describing: a.gate2.approval?.evidenceFingerprint))")
    }

    // clear-clause: evidence#2.4
    @Test("evidence#2.4: property: each of many specs gets its newest Gate 2 approval of any ticket")
    func propertyApprovals() async throws {
        var rng = seededGenerator(24)
        let seed = rng.seed
        var records: [String: String] = [:]
        var wants: [String: EvidenceApproval] = [:]
        var tiers: [String: Int] = [:]
        for n in 0..<110 {
            let name = String(format: "g%03d", n)
            let tier = rng.pick([0, 1, 2, 2, 3])
            tiers[name] = tier
            var times = Set<Int>()
            // Every second spec has an approval of the kind that counts (below), so that at least 55 specs have one whatever the seed.
            let forced = n % 2 == 0
            for _ in 0..<rng.int(forced ? 1...5 : 0...5) { times.insert(rng.int(0...30000)) }
            var forcedPending = forced
            var newest: (Int, EvidenceApproval)?
            for minutes in times {
                let at = Records.time(minutes: minutes)
                let ticket = "CV-\(rng.int(1...6))"
                let by = rng.pick(["@sam", "@alex", "@pat"])
                let evidence = String(format: "%012x", rng.int(0...0xffffff))
                var kind = rng.chance(75) ? "gate2-evidence" : rng.pick(["gate1-spec", "gate2-other", "gate3-evidence"])
                if forcedPending { kind = "gate2-evidence"; forcedPending = false }
                let path = Records.approvalPath(spec: name, ticket: ticket, at: at, gate: kind)
                records[path] = Records.approval(spec: name, ticket: ticket, by: by, at: at, evidence: evidence)
                if kind == "gate2-evidence", newest == nil || minutes > newest!.0 {
                    newest = (minutes, EvidenceApproval(ticket: ticket, by: by, at: at, evidenceFingerprint: evidence))
                }
            }
            if let newest { wants[name] = newest.1 }
        }
        let p = try project(records, tiers: tiers)
        let index = try await indexOf(p)
        for spec in index.specs {
            if spec.tier == 3 {
                #expect(spec.gate2 == .notApplicable, "clause 2.4 (seed \(seed)): \(spec.name) is Tier 3: expected .notApplicable, got \(spec.gate2)")
            } else {
                #expect(spec.gate2.approval == wants[spec.name], "clause 2.4 (seed \(seed)): \(spec.name) expected \(String(describing: wants[spec.name])), got \(spec.gate2)")
            }
        }
        #expect(wants.count > 40, "instrument fault (seed \(seed)): only \(wants.count) specs had Gate 2 approvals")
    }
}

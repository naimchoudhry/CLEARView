import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 2.2: reading git's object storage.
@Suite("evidence#2.2")
struct StorageTests {
    /// The two reports the records hold, as the index reads them: a's newest (all PASS) and b's (1.9 FAIL).
    func view(_ p: Project) async throws -> (index: EvidenceIndex, lines: [String]) {
        let index = try await indexOf(p)
        return (index, EvidenceIndexView(index).lines)
    }

    func expectedLines() -> [String] {
        var out: [String] = []
        for (name, failing) in [("a", nil), ("b", "1.9")] as [(String, String?)] {
            out.append("\(name): PASS 2026-12-08T10:00:00Z")
            for id in Big.ids {
                let outcome = id == failing ? "fail" : "pass"
                out.append("\(name)#\(id): \(outcome) Checked clause \(id) by running the audit tests on 2026-12-08 against build 27B52; nothing unexpected.")
            }
        }
        return out
    }

    func expectSame(_ lines: [String], _ context: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let want = expectedLines()
        let differing = zip(lines, want).first { $0 != $1 }
        #expect(lines == want, "clause 2.2: \(context): expected the reports as written (\(want.count) lines), got \(lines.count) lines, first difference \(String(describing: differing))", sourceLocation: sourceLocation)
    }

    // clear-clause: evidence#2.2
    @Test("evidence#2.2: example: the same report before git gc, after it, and after repack with bases named by object name")
    func sameAcrossStorage() async throws {
        let p = try Big.project()
        let looseCount = (try? FileManager.default.contentsOfDirectory(atPath: p.url(".git/objects").path).filter { $0.count == 2 }.count) ?? 0
        #expect(looseCount > 0, "instrument fault: expected loose objects before gc")
        let before = try await view(p)
        #expect(before.index.records == .read, "clause 2.2: expected loose objects to read, got \(before.index.records)")
        expectSame(before.lines, "loose objects")

        try p.git(["gc", "-q"])
        let packs = (try? FileManager.default.contentsOfDirectory(atPath: p.url(".git/objects/pack").path).filter { $0.hasSuffix(".pack") }.count) ?? 0
        #expect(packs == 1, "instrument fault: expected one pack after gc, got \(packs)")
        let afterGC = try await view(p)
        #expect(afterGC.index.records == .read, "clause 2.2: expected a pack to read, got \(afterGC.index.records)")
        expectSame(afterGC.lines, "after git gc")

        try p.git(["-c", "repack.useDeltaBaseOffset=false", "repack", "-adf", "-q"])
        let types = try p.packObjectTypes()
        #expect(types.contains(7), "instrument fault: expected deltas against bases named by object name (pack type 7) after repack -adf, got types \(Set(types).sorted())")
        #expect(!types.contains(6), "instrument fault: expected no offset deltas (pack type 6) after repack with useDeltaBaseOffset=false, got types \(Set(types).sorted())")
        let afterRepack = try await view(p)
        #expect(afterRepack.index.records == .read, "clause 2.2: expected deltas by object name to read, got \(afterRepack.index.records)")
        expectSame(afterRepack.lines, "after repack with deltas against object names")
    }

    // clear-clause: evidence#2.2
    @Test("evidence#2.2: example: two reports differing in one result, stored as a delta of each other by git gc --aggressive, each read as written")
    func deltaByOffset() async throws {
        let p = try Big.project()
        try p.git(["gc", "-q", "--aggressive"])
        let types = try p.packObjectTypes()
        #expect(types.contains(6), "instrument fault: expected an offset delta (pack type 6) after gc --aggressive, got types \(Set(types).sorted())")
        let result = try await view(p)
        #expect(result.index.records == .read, "clause 2.2: expected deltas by offset to read, got \(result.index.records)")
        expectSame(result.lines, "after git gc --aggressive")
    }

    // clear-clause: evidence#2.2
    @Test("evidence#2.2: records spread over a pack and later loose objects, with a longer history, read as written")
    func packAndLoose() async throws {
        let p = try Big.project(records: ["a/reports/r0.json": Big.records["a/reports/r0.json"]!])
        try p.git(["gc", "-q", "--aggressive"])
        try p.commitRecords(["a/reports/r0.json": Big.records["a/reports/r0.json"]!, "a/reports/r1.json": Big.records["a/reports/r1.json"]!])
        try p.git(["repack", "-q"])   // a second pack beside the first
        try p.commitRecords(Big.records)
        let result = try await view(p)
        #expect(result.index.records == .read, "clause 2.2: expected a mix of packs and loose objects to read, got \(result.index.records)")
        expectSame(result.lines, "packs plus loose objects")
    }

    // clear-clause: evidence#2.2
    @Test("evidence#2.2: example: a SHA-256 repository is unreadable, with a reason naming SHA-256")
    func sha256() async throws {
        let p = try Big.project(sha256: true)
        let config = p.read(".git/config")
        #expect(config.contains("objectformat = sha256"), "instrument fault: expected the fixture's config to say objectformat = sha256, got \(config)")
        let index = try await indexOf(p)
        guard let reason = unreadableReason(index.records) else {
            Issue.record("clause 2.2: expected .unreadable for a SHA-256 repository, got \(index.records)")
            return
        }
        let lowered = reason.lowercased()
        #expect(lowered.contains("sha-256") || lowered.contains("sha256"), "clause 2.2: expected the reason to name SHA-256, got \(reason)")
        for spec in index.specs {
            #expect(spec.report == nil && spec.gate2 == .none, "clause 2.2: expected no report and no approval for \(spec.name) when the records are unreadable, got \(String(describing: spec.report)) and \(spec.gate2)")
            #expect(spec.clauses.map(\.id) == Big.ids, "clause 2.2: expected the clauses of \(spec.name) still listed, got \(spec.clauses.map(\.id))")
        }
    }

    // clear-clause: evidence#2.2
    @Test("evidence#2.2: records git can't be read from are unreadable, with a reason")
    func corruptObjects() async throws {
        let p = try Big.project()
        // Damage every object file: the branch's commit is then not readable at all.
        let objects = p.url(".git/objects")
        let walker = FileManager.default.enumerator(at: objects, includingPropertiesForKeys: [.isRegularFileKey])!
        var damaged = 0
        for case let url as URL in (walker.allObjects) where (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
            // Git makes loose objects read-only.
            try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: url.path)
            try Data("not a git object, just text".utf8).write(to: url)
            damaged += 1
        }
        #expect(damaged > 0, "instrument fault: expected object files to damage")
        let index = try await indexOf(p)
        guard let reason = unreadableReason(index.records) else {
            Issue.record("clause 2.2: expected .unreadable when every object is damaged, got \(index.records)")
            return
        }
        #expect(!reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "clause 2.2: expected a reason with the unreadable records, got an empty one")
        #expect(index.spec("a")?.report == nil, "clause 2.2: expected no report from unreadable records, got \(String(describing: index.spec("a")?.report))")
    }
}

import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 2.1: where the records are read from.
@Suite("evidence#2.1")
struct RecordsLocationTests {
    static let report = Records.report(spec: "a", writtenAt: "2026-12-08T10:00:00Z", rows: [
        Records.Row(id: "1.1", result: "PASS", notes: "from the branch"),
    ])
    static let other = Records.report(spec: "a", verdict: "FAIL", writtenAt: "2026-12-08T11:00:00Z", rows: [
        Records.Row(id: "1.1", result: "FAIL", notes: "from somewhere else"),
    ])

    /// A project with spec a, a repository and the records on `clear-records`.
    func repository() throws -> Project {
        let p = Project()
        p.specA()
        try p.initGit()
        try p.commitRecords(["a/reports/r1.json": Self.report])
        return p
    }

    func expectRecordsRead(_ index: EvidenceIndex, _ context: String, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(index.records == .read, "clause 2.1: \(context): expected records .read, got \(index.records)", sourceLocation: sourceLocation)
        let result = index.spec("a")?.clause("1.1")?.result
        #expect(result == EvidenceResult(outcome: .pass, notes: "from the branch"),
                "clause 2.1: \(context): expected 1.1 PASS \"from the branch\", got \(String(describing: result))", sourceLocation: sourceLocation)
    }

    func expectNothingRead(_ index: EvidenceIndex, _ context: String, sourceLocation: SourceLocation = #_sourceLocation) {
        for spec in index.specs {
            #expect(spec.report == nil, "clause 2.1: \(context): expected no report for \(spec.name), got \(String(describing: spec.report))", sourceLocation: sourceLocation)
            #expect(spec.clauses.allSatisfy { $0.result == nil }, "clause 2.1: \(context): expected no clause results for \(spec.name)", sourceLocation: sourceLocation)
            #expect(spec.gate2 == .none, "clause 2.1: \(context): expected no Gate 2 approval for \(spec.name), got \(spec.gate2)", sourceLocation: sourceLocation)
        }
    }

    // clear-clause: evidence#2.1
    @Test("evidence#2.1: reads the records of the clear-records branch named by refs/heads")
    func readsLooseRef() async throws {
        let p = try repository()
        let ref = p.url(".git/refs/heads/clear-records")
        #expect(FileManager.default.fileExists(atPath: ref.path), "instrument fault: expected a loose refs/heads/clear-records in the fixture")
        expectRecordsRead(try await indexOf(p), "loose ref")
    }

    // clear-clause: evidence#2.1
    @Test("evidence#2.1: example: the same after git pack-refs --all, the branch only in packed-refs")
    func readsPackedRef() async throws {
        let p = try repository()
        try p.git(["pack-refs", "--all"])
        #expect(!FileManager.default.fileExists(atPath: p.url(".git/refs/heads/clear-records").path), "instrument fault: the loose ref should be gone after pack-refs --all")
        let packed = p.read(".git/packed-refs")
        #expect(packed.contains("refs/heads/clear-records"), "instrument fault: expected packed-refs to name the branch, got \(packed)")
        expectRecordsRead(try await indexOf(p), "packed ref")
    }

    // clear-clause: evidence#2.1
    @Test("evidence#2.1: a loose ref that is newer than the packed one names the commit")
    func looseBeatsPacked() async throws {
        let p = try repository()
        try p.git(["pack-refs", "--all"])
        try p.commitRecords(["a/reports/r1.json": Self.other])
        #expect(p.read(".git/packed-refs").contains("refs/heads/clear-records"), "instrument fault: packed-refs should still name the branch")
        let index = try await indexOf(p)
        let result = index.spec("a")?.clause("1.1")?.result
        #expect(result == EvidenceResult(outcome: .fail, notes: "from somewhere else"),
                "clause 2.1: expected the loose ref's commit (1.1 FAIL \"from somewhere else\"), got \(String(describing: result))")
    }

    // clear-clause: evidence#2.1
    @Test("evidence#2.1: example: a linked worktree made with git worktree add, opened, gives the records of its repository")
    func readsLinkedWorktree() async throws {
        let main = try repository()
        try main.git(["commit", "-q", "--allow-empty", "-m", "init"])
        let wtURL = FileManager.default.temporaryDirectory.appendingPathComponent("wt-\(UUID().uuidString)")
        try main.git(["worktree", "add", "-q", wtURL.path, "-b", "side"])
        let wt = Project(adopting: wtURL)
        wt.specA()
        defer { _ = try? Git.run(["worktree", "remove", "--force", wtURL.path], in: main.root) }
        let dotGit = wt.read(".git")
        #expect(dotGit.hasPrefix("gitdir: "), "instrument fault: expected the worktree's .git to be a file reading gitdir:, got \(dotGit)")
        expectRecordsRead(try await indexOf(wt), "linked worktree, loose ref")
        try main.git(["pack-refs", "--all"])
        try main.git(["gc", "-q"])
        expectRecordsRead(try await indexOf(wt), "linked worktree, packed refs and objects")
    }

    // clear-clause: evidence#2.1
    @Test("evidence#2.1: a .git file reading gitdir: names the repository's folder")
    func readsGitdirFile() async throws {
        let p = Project()
        p.specA()
        let gitDir = FileManager.default.temporaryDirectory.appendingPathComponent("gitdir-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: gitDir) }
        try p.git(["init", "-q", "-b", "main", "--separate-git-dir", gitDir.path])
        try p.commitRecords(["a/reports/r1.json": Self.report])
        let dotGit = p.read(".git")
        #expect(dotGit.hasPrefix("gitdir: "), "instrument fault: expected .git to be a file reading gitdir:, got \(dotGit)")
        expectRecordsRead(try await indexOf(p), "separate git dir")
    }

    // clear-clause: evidence#2.1
    @Test("evidence#2.1: example: no .git says no repository, a repository without the branch says no records branch")
    func exampleNoRepositoryNoBranch() async throws {
        let none = Project()
        none.specA()
        let noRepo = try await indexOf(none)
        #expect(noRepo.records == .noRepository, "clause 2.1: expected .noRepository for a folder with no .git, got \(noRepo.records)")
        expectNothingRead(noRepo, "no .git")
        #expect(noRepo.spec("a")?.clauses.map(\.id) == ["1.1", "2.1"], "clause 2.1: expected the clauses still listed with no repository")

        let bare = Project()
        bare.specA()
        try bare.initGit()
        try bare.git(["commit", "-q", "--allow-empty", "-m", "init"])
        let noBranch = try await indexOf(bare)
        #expect(noBranch.records == .noRecordsBranch, "clause 2.1: expected .noRecordsBranch for a repository without the branch, got \(noBranch.records)")
        expectNothingRead(noBranch, "no branch")
    }

    // clear-clause: evidence#2.1
    @Test("evidence#2.1: must not read a branch of another name, or a repository whose .git isn't in the opened folder")
    func mustNotReadOthers() async throws {
        // Branches of other names, a tag and a remote-tracking branch, each holding the records.
        let p = Project()
        p.specA()
        try p.initGit()
        let commit = try p.commitRecords(["a/reports/r1.json": Self.report], branch: "clear-records-old")
        try p.commitRecords(["a/reports/r1.json": Self.report], branch: "records")
        try p.commitRecords(["a/reports/r1.json": Self.report], branch: "clear-record")
        try p.git(["tag", "clear-records", commit])
        try p.git(["update-ref", "refs/remotes/origin/clear-records", commit])
        try p.git(["update-ref", "refs/heads/feature/clear-records", commit])
        for packed in [false, true] {
            if packed { try p.git(["pack-refs", "--all"]) }
            let index = try await indexOf(p)
            #expect(index.records == .noRecordsBranch, "clause 2.1: expected .noRecordsBranch with only other branches\(packed ? " (packed)" : ""), got \(index.records)")
            expectNothingRead(index, "other branches\(packed ? " (packed)" : "")")
        }
        // A repository above the opened folder.
        let parent = try repository()
        let child = Project(adopting: parent.url("sub"))
        child.specA()
        let index = try await indexOf(child)
        #expect(index.records == .noRepository, "clause 2.1: expected .noRepository when .git is in the parent of the opened folder, got \(index.records)")
        expectNothingRead(index, "parent repository")
    }
}

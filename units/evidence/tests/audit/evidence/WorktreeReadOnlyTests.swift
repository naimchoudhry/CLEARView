import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 9.1's "must not run git, or write anything" (5.1), for `worktrees(of:)`.
@Suite("evidence#9.1 read only")
struct WorktreeReadOnlyTests {
    /// Takes a snapshot of the sandbox, asks about each folder, and takes another.
    func changes(in box: Sandbox, asking folders: [URL]) async -> (lists: [[Brief]], differences: [String]) {
        let before = FolderSnapshot.take(box.root)
        var lists: [[Brief]] = []
        for folder in folders { lists.append(await briefs(folder)) }
        let after = FolderSnapshot.take(box.root)
        return (lists, after.differences(from: before))
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: must not write anything: every file and date in the checkouts and the repository are as they were, with loose and with packed refs and objects")
    func mustNotWrite() async throws {
        let r = try ExampleRepository()
        try FileManager.default.createDirectory(at: r.box.url("Trash"), withIntermediateDirectories: true)
        try r.box.git(["worktree", "add", "-q", "--detach", "../P-gone"], in: "P")
        try FileManager.default.moveItem(at: r.box.url("P-gone"), to: r.box.url("Trash/P-gone"))
        r.box.write("P/docs/a.md", "x\n")
        let asked = [r.p, r.fix, r.tidy, r.box.url("P/docs"), r.box.url("Trash"), r.box.url("P-gone")]
        let loose = await changes(in: r.box, asking: asked)
        #expect(loose.lists[0].count == 4 && loose.lists[0].contains { $0.isMissing }, "instrument fault: expected four checkouts, one missing, got \(describe(loose.lists[0]))")
        #expect(loose.differences.isEmpty, "clause 9.1: expected nothing changed by listing the worktrees with loose objects, got changes in \(loose.differences)")
        try r.box.git(["gc", "-q", "--aggressive"], in: "P")
        try r.box.git(["pack-refs", "--all"], in: "P")
        let packed = await changes(in: r.box, asking: asked)
        #expect(packed.lists == loose.lists, "clause 9.1: expected the same lists with packed refs and objects, got \(packed.lists.map(describe)) instead of \(loose.lists.map(describe))")
        #expect(packed.differences.isEmpty, "clause 9.1: expected nothing changed by listing the worktrees with packed refs and objects, got changes in \(packed.differences)")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: must not run git found on the path")
    func mustNotRunGitOnPath() async throws {
        let r = try ExampleRepository()
        let bin = FileManager.default.temporaryDirectory.appendingPathComponent("shim-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: bin) }
        let marker = bin.appendingPathComponent("ran")
        let script = "#!/bin/sh\necho \"$0 $@\" >> '\(marker.path)'\nexec /usr/bin/git \"$@\"\n"
        for name in ["git", "gitt"] {
            let file = bin.appendingPathComponent(name)
            try script.write(to: file, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        }
        let oldPath = ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin"
        setenv("PATH", "\(bin.path):\(oldPath)", 1)
        defer { setenv("PATH", oldPath, 1) }
        let list = await briefs(r.p)
        #expect(list == r.three(asked: r.p), "instrument fault: expected the three checkouts with a git shim on the path, got \(describe(list))")
        #expect(!FileManager.default.fileExists(atPath: marker.path), "clause 9.1: expected no program run, but a git on the path ran: \((try? String(contentsOf: marker, encoding: .utf8)) ?? "")")
    }

    // The process-limit check of ReadOnlyTests is left out here on purpose: RLIMIT_NPROC is per process, so lowering it
    // makes every test running beside this one fail to start programs. The two checks below and the one above catch a
    // reader that runs git by name or by path, without touching any other test.

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: must not run git by absolute path either (git's own trace, set in the environment, stays empty)")
    func mustNotRunGitByAbsolutePath() async throws {
        let r = try ExampleRepository()
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("trace-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let traces = ["GIT_TRACE": dir.appendingPathComponent("trace").path, "GIT_TRACE2_EVENT": dir.appendingPathComponent("trace2").path]
        try Git.run(["rev-parse", "--git-dir"], in: r.p, env: traces)
        for (name, path) in traces {
            let size = ((try? FileManager.default.attributesOfItem(atPath: path))?[.size] as? Int) ?? 0
            #expect(size > 0, "instrument fault: expected git to write \(name) at \(path), but it wrote nothing")
            try? FileManager.default.removeItem(atPath: path)
        }
        for (name, path) in traces { setenv(name, path, 1) }
        defer { for name in traces.keys { unsetenv(name) } }
        let list = await briefs(r.p)
        #expect(list == r.three(asked: r.p), "instrument fault: expected the three checkouts with git's trace set, got \(describe(list))")
        for (name, path) in traces {
            #expect(!FileManager.default.fileExists(atPath: path), "clause 9.1: expected no git run (\(name) written), but it holds: \((try? String(contentsOfFile: path, encoding: .utf8)) ?? "")")
        }
    }
}

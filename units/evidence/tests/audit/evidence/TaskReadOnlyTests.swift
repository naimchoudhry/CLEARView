import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 5.1 for `tasks(of:)`: only reading, as ReadOnlyTests checks it for `index(of:)` and `file(_:in:)`.
@Suite("evidence#5.1 tasks")
struct TaskReadOnlyTests {
    /// Big.project (specs a and b, records on `clear-records`, evidence files) with a `main` branch and a list whose
    /// inputs name specs, units, `main` and `clear-records`: read as they are, the list is not out of date, which
    /// shows that the files and the branches were read.
    static func project(sha256: Bool = false, in existing: Project? = nil) throws -> Project {
        let p = try existing ?? Big.project(sha256: sha256)
        p.write("units/u/tests/audit/a/ATests.swift", "import Testing\nlet x = AOracle()\n")
        p.write("units/u/tests/audit/oracles/AOracle.swift", "struct AOracle {}\n")
        p.write("units/u/src/X.swift", "struct X {}\n")
        try writeList(p)
        return p
    }

    static func writeList(_ p: Project) throws {
        let main = try p.commitRecords(["README.md": "main\n"], branch: "main")
        let records = try p.git(["rev-parse", "refs/heads/clear-records"]).trimmingCharacters(in: .whitespacesAndNewlines)
        let paths = ["specs", "units"]
        let fp = TaskInputsOracle.fingerprint(paths: paths, files: p.filesOnDisk())
        p.writeTodo(Tasks.list([TaskModel(id: "x", forWord: "agent", kind: "report")], inputs: Tasks.inputs(paths: paths, fingerprint: fp, refs: ["main": main, "clear-records": records])))
    }

    /// Takes a snapshot, reads the list (and, with `alsoIndex`, the index and every evidence file), and takes another.
    func changes(in p: Project, alsoIndex: Bool = false) async throws -> (result: Result<EvidenceTaskList?, EvidenceError>, differences: [String]) {
        let before = FolderSnapshot.take(p.root)
        let reader = makeReader()
        let result = await p.tasksResult()
        if alsoIndex {
            _ = try await reader.index(of: p.root)
            for path in (FileManager.default.subpaths(atPath: p.root.path) ?? []).sorted() where path.hasSuffix(".swift") && path.contains("/tests/audit/") {
                _ = try await reader.file(path, in: p.root)
            }
        }
        let after = FolderSnapshot.take(p.root)
        return (result, after.differences(from: before))
    }

    func expectFresh(_ result: Result<EvidenceTaskList?, EvidenceError>, _ what: String) {
        guard case .success(let list?) = result else {
            Issue.record("instrument fault: expected the list read \(what), got \(result)")
            return
        }
        #expect(list.tasks.map(\.id) == ["x"], "instrument fault: expected the list's one task \(what), got \(list.tasks.map(\.id))")
        #expect(!list.isOutOfDate, "instrument fault: expected the list not out of date \(what) (so that its files and branches were read), got out of date")
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: tasks(of:) leaves every file and date in the folder and its .git as they were, with loose and with packed refs and objects")
    func tasksExampleNothingChanges() async throws {
        let p = try Self.project()
        let loose = try await changes(in: p)
        expectFresh(loose.result, "with loose refs")
        #expect(loose.differences.isEmpty, "clause 5.1: expected nothing changed by reading the tasks list with loose objects, got changes in \(loose.differences)")
        let both = try await changes(in: p, alsoIndex: true)
        #expect(both.differences.isEmpty, "clause 5.1: expected nothing changed by reading the list, the index and the evidence files, got changes in \(both.differences)")

        try p.git(["gc", "-q", "--aggressive"])
        try p.git(["pack-refs", "--all"])
        let packed = try await changes(in: p)
        expectFresh(packed.result, "with packed refs")
        #expect(packed.differences.isEmpty, "clause 5.1: expected nothing changed by reading the tasks list with packed refs and objects, got changes in \(packed.differences)")
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: tasks(of:) writes nothing when there is no list, no repository, no branch, an unreadable list or repository, or a worktree")
    func tasksWritesNothingElsewhere() async throws {
        let none = Project()
        none.specA()
        let noList = try await changes(in: none)
        #expect(noList.result == .success(nil), "instrument fault: expected no list, got \(noList.result)")
        #expect(noList.differences.isEmpty, "clause 5.1: expected nothing written when there is no clear/todo.json, got changes in \(noList.differences)")

        let noRepo = Project()
        noRepo.specA()
        noRepo.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: ["specs"], fingerprint: "000000000000", refs: ["main": nil, "clear-records": String(repeating: "1", count: 40)])))
        let a = try await changes(in: noRepo)
        #expect(a.differences.isEmpty, "clause 5.1: expected nothing written for a folder with no .git, got changes in \(a.differences)")

        let noBranch = Project()
        noBranch.specA()
        try noBranch.initGit()
        try noBranch.git(["commit", "-q", "--allow-empty", "-m", "init"])
        let main = try noBranch.git(["rev-parse", "refs/heads/main"]).trimmingCharacters(in: .whitespacesAndNewlines)
        noBranch.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: ["specs"], fingerprint: TaskInputsOracle.fingerprint(paths: ["specs"], files: noBranch.filesOnDisk()), refs: ["main": main, "clear-records": nil])))
        let b = try await changes(in: noBranch)
        expectFresh(b.result, "in a repository with no records branch")
        #expect(b.differences.isEmpty, "clause 5.1: expected nothing written for a repository with no records branch, got changes in \(b.differences)")

        let broken = try Self.project()
        broken.writeTodo("{")
        let c = try await changes(in: broken)
        #expect(c.differences.isEmpty, "clause 5.1: expected nothing written when the list can't be read, got changes in \(c.differences)")

        let sha = try Self.project(sha256: true)
        let d = try await changes(in: sha)
        expectFresh(d.result, "in a SHA-256 repository")
        #expect(d.differences.isEmpty, "clause 5.1: expected nothing written for a SHA-256 repository, got changes in \(d.differences)")

        let mainCheckout = try Big.project()
        try mainCheckout.git(["commit", "-q", "--allow-empty", "-m", "init"])
        let wtURL = FileManager.default.temporaryDirectory.appendingPathComponent("wt-\(UUID().uuidString)")
        try mainCheckout.git(["worktree", "add", "-q", wtURL.path, "-b", "side"])
        defer { _ = try? Git.run(["worktree", "remove", "--force", wtURL.path], in: mainCheckout.root) }
        let wt = Project(adopting: wtURL)
        wt.spec("a", body: Big.ids.map { "- [\($0)] THE A SHALL \($0)." })
        let mainCommit = try mainCheckout.git(["rev-parse", "refs/heads/main"]).trimmingCharacters(in: .whitespacesAndNewlines)
        wt.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: ["specs"], fingerprint: TaskInputsOracle.fingerprint(paths: ["specs"], files: wt.filesOnDisk()), refs: ["main": mainCommit, "clear-records": nil])))
        let mainBefore = FolderSnapshot.take(mainCheckout.root)
        let e = try await changes(in: wt)
        #expect(e.differences.isEmpty, "clause 5.1: expected nothing written in a linked worktree, got changes in \(e.differences)")
        let mainAfter = FolderSnapshot.take(mainCheckout.root)
        #expect(mainAfter.differences(from: mainBefore).isEmpty, "clause 5.1: expected nothing written in the worktree's repository, got changes in \(mainAfter.differences(from: mainBefore))")
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: tasks(of:) runs no git found on the path")
    func tasksRunsNoGitOnPath() async throws {
        let p = try Self.project()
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
        let result = try await changes(in: p)
        expectFresh(result.result, "with a git shim on the path")
        #expect(!FileManager.default.fileExists(atPath: marker.path), "clause 5.1: expected no program run, but a git on the path ran: \((try? String(contentsOf: marker, encoding: .utf8)) ?? "")")
    }

    /// Reads the list with this process's process limit at 1, so that no program can start; as ReadOnlyTests does.
    @concurrent
    static func readWithoutSpawning(_ reader: any EvidenceReading, _ root: URL) async -> (result: Result<EvidenceTaskList?, EvidenceError>?, lowered: Bool, spawnBlocked: Bool, restored: Bool) {
        var old = rlimit()
        guard getrlimit(RLIMIT_NPROC, &old) == 0 else { return (nil, false, false, true) }
        var low = old
        low.rlim_cur = 1
        guard setrlimit(RLIMIT_NPROC, &low) == 0 else { return (nil, false, false, true) }
        let probe = Process()
        probe.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        let blocked: Bool
        do { try probe.run(); probe.waitUntilExit(); blocked = false } catch { blocked = true }
        let result: Result<EvidenceTaskList?, EvidenceError>
        do { result = .success(try await reader.tasks(of: root)) } catch { result = .failure(error) }
        var now = rlimit()
        getrlimit(RLIMIT_NPROC, &now)
        var restore = rlimit(rlim_cur: old.rlim_cur, rlim_max: now.rlim_max)
        setrlimit(RLIMIT_NPROC, &restore)
        let back = Process()
        back.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        let restored: Bool
        do { try back.run(); back.waitUntilExit(); restored = true } catch { restored = false }
        return (result, true, blocked, restored)
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: no program can be started and tasks(of:) still reads the list, its files and its branches as it does otherwise")
    func tasksReadsWithNoProgramStartable() async throws {
        let p = try Self.project()
        try p.git(["gc", "-q", "--aggressive"])
        try p.git(["pack-refs", "--all"])
        let reader = makeReader()
        let expected = try await reader.tasks(of: p.root)
        expectFresh(.success(expected), "before the process limit is lowered")
        let result = await Self.readWithoutSpawning(reader, p.root)
        try #require(result.lowered, "instrument fault: couldn't lower the process limit")
        try #require(result.restored, "instrument fault: the process limit couldn't be put back, so no later test can start a program")
        #expect(result.spawnBlocked, "instrument fault: expected starting a program to fail with the process limit at 1, but it started")
        #expect(result.result == .success(expected), "clause 5.1: expected the list unchanged when no program can start (the reader must read files and git's own files), got \(String(describing: result.result))")
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: tasks(of:) runs no git by absolute path either (git's own trace, set in the environment, stays empty)")
    func tasksRunsNoGitByAbsolutePath() async throws {
        let p = try Self.project()
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("trace-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let traces = ["GIT_TRACE": dir.appendingPathComponent("trace").path, "GIT_TRACE2_EVENT": dir.appendingPathComponent("trace2").path]
        // The reference: a git run with these variables writes both files, in this folder.
        try Git.run(["rev-parse", "--git-dir"], in: p.root, env: traces)
        for (name, path) in traces {
            let size = ((try? FileManager.default.attributesOfItem(atPath: path))?[.size] as? Int) ?? 0
            #expect(size > 0, "instrument fault: expected git to write \(name) at \(path), but it wrote nothing")
            try? FileManager.default.removeItem(atPath: path)
        }
        for (name, path) in traces { setenv(name, path, 1) }
        defer { for name in traces.keys { unsetenv(name) } }
        let result = try await changes(in: p)
        expectFresh(result.result, "with git's trace set")
        for (name, path) in traces {
            #expect(!FileManager.default.fileExists(atPath: path), "clause 5.1: expected no git run (\(name) written), but it holds: \((try? String(contentsOfFile: path, encoding: .utf8)) ?? "")")
        }
    }

    // clear-clause: evidence#5.1
    // clear-needs: app
    @Test("evidence#5.1: no program is run in the app when the Tasks section is shown", .disabled("NOT RUN: needs app: with CLEARView open on a project holding clear/todo.json that isn't allowed (viewer-window#16.10: no Allow given for it, or Don't Run This Project's clear chosen), show the Tasks section and read the list, and check in Activity Monitor or `sudo eslogger exec` that CLEARView starts no program, git included, and that the project's files and .git are unchanged; the reader itself runs no program even in an allowed project"))
    func noProgramInAppForTasks() async throws {}
}

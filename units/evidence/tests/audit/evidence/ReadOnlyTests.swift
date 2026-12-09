import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 5.1: only reading.
@Suite("evidence#5.1")
struct ReadOnlyTests {
    /// Every `.swift` file under a `tests/audit` folder, as paths relative to the project.
    func evidenceFiles(_ p: Project) -> [String] {
        let found = (FileManager.default.subpaths(atPath: p.root.path) ?? []).filter { $0.hasSuffix(".swift") && $0.contains("/tests/audit/") }
        return found.sorted()
    }

    func addEvidence(_ p: Project) {
        p.write("units/u/tests/audit/a/ATests.swift", "import Testing\nlet x = AOracle()\n")
        p.write("units/u/tests/audit/oracles/AOracle.swift", "struct AOracle {}\n")
        p.write("units/u/tests/audit/fixtures/notes.md", "# Notes\n")
    }

    /// Takes a snapshot, builds the index and reads each evidence file, and takes another.
    func changes(in p: Project) async throws -> (index: EvidenceIndex, differences: [String], files: Int) {
        let before = FolderSnapshot.take(p.root)
        let reader = makeReader()
        let index = try await reader.index(of: p.root)
        let paths = evidenceFiles(p)
        for path in paths { _ = try await reader.file(path, in: p.root) }
        let after = FolderSnapshot.take(p.root)
        return (index, after.differences(from: before), paths.count)
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: example: building the index and reading each evidence file leaves every file and date in the folder and its .git as they were")
    func exampleNothingChanges() async throws {
        let p = try Big.project()
        addEvidence(p)
        let loose = try await changes(in: p)
        #expect(loose.index.records == .read, "instrument fault: expected the records read, got \(loose.index.records)")
        #expect(loose.files == 2, "instrument fault: expected 2 evidence files to read, got \(loose.files)")
        #expect(loose.differences.isEmpty, "clause 5.1: expected nothing changed with loose objects, got changes in \(loose.differences)")

        try p.git(["gc", "-q", "--aggressive"])
        try p.git(["pack-refs", "--all"])
        let packed = try await changes(in: p)
        #expect(packed.index.records == .read, "instrument fault: expected the packed records read, got \(packed.index.records)")
        #expect(packed.differences.isEmpty, "clause 5.1: expected nothing changed with packed refs and objects, got changes in \(packed.differences)")
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: must write nothing when there is no repository, no branch, an unreadable repository or a worktree")
    func writesNothingElsewhere() async throws {
        let none = Project()
        none.specA()
        addEvidence(none)
        let a = try await changes(in: none)
        #expect(a.differences.isEmpty, "clause 5.1: expected nothing written for a folder with no .git, got changes in \(a.differences)")

        let noBranch = Project()
        noBranch.specA()
        addEvidence(noBranch)
        try noBranch.initGit()
        try noBranch.git(["commit", "-q", "--allow-empty", "-m", "init"])
        let b = try await changes(in: noBranch)
        #expect(b.index.records == .noRecordsBranch, "instrument fault: expected noRecordsBranch, got \(b.index.records)")
        #expect(b.differences.isEmpty, "clause 5.1: expected nothing written for a repository with no records branch, got changes in \(b.differences)")

        let sha = try Big.project(sha256: true)
        addEvidence(sha)
        let c = try await changes(in: sha)
        #expect(c.differences.isEmpty, "clause 5.1: expected nothing written for an unreadable SHA-256 repository, got changes in \(c.differences)")

        let main = try Big.project()
        try main.git(["commit", "-q", "--allow-empty", "-m", "init"])
        let wtURL = FileManager.default.temporaryDirectory.appendingPathComponent("wt-\(UUID().uuidString)")
        try main.git(["worktree", "add", "-q", wtURL.path, "-b", "side"])
        defer { _ = try? Git.run(["worktree", "remove", "--force", wtURL.path], in: main.root) }
        let wt = Project(adopting: wtURL)
        wt.spec("a", body: Big.ids.map { "- [\($0)] THE A SHALL \($0)." })
        addEvidence(wt)
        let mainBefore = FolderSnapshot.take(main.root)
        let d = try await changes(in: wt)
        #expect(d.differences.isEmpty, "clause 5.1: expected nothing written in a linked worktree, got changes in \(d.differences)")
        let mainAfter = FolderSnapshot.take(main.root)
        #expect(mainAfter.differences(from: mainBefore).isEmpty, "clause 5.1: expected nothing written in the worktree's repository, got changes in \(mainAfter.differences(from: mainBefore))")
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: it runs no git found on the path (the program itself isn't observable; see the hand check)")
    func runsNoGitOnPath() async throws {
        let p = try Big.project()
        addEvidence(p)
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
        #expect(result.index.records == .read, "instrument fault: expected the records read, got \(result.index.records)")
        #expect(!FileManager.default.fileExists(atPath: marker.path), "clause 5.1: expected no program run, but a git on the path ran: \((try? String(contentsOf: marker, encoding: .utf8)) ?? "")")
    }

    /// Reads the index and every evidence file with this process's process limit at 1, so that no program (git or any
    /// other, by name or by absolute path) can start: a fork or spawn fails with EAGAIN. Runs off the main actor so that
    /// the limit is lifted without waiting for it.
    @concurrent
    static func readWithoutSpawning(_ reader: any EvidenceReading, _ root: URL) async -> (index: EvidenceIndex?, files: [String: EvidenceFile], lowered: Bool, spawnBlocked: Bool, restored: Bool) {
        var old = rlimit()
        guard getrlimit(RLIMIT_NPROC, &old) == 0 else { return (nil, [:], false, false, true) }
        var low = old
        low.rlim_cur = 1
        guard setrlimit(RLIMIT_NPROC, &low) == 0 else { return (nil, [:], false, false, true) }
        // The reference: a program can't start now.
        let probe = Process()
        probe.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        let blocked: Bool
        do { try probe.run(); probe.waitUntilExit(); blocked = false } catch { blocked = true }
        let index = try? await reader.index(of: root)
        var read: [String: EvidenceFile] = [:]
        for path in (FileManager.default.subpaths(atPath: root.path) ?? []).sorted() where path.hasSuffix(".swift") && path.contains("/tests/audit/") {
            if let file = try? await reader.file(path, in: root) { read[path] = file }
        }
        // Put the limit back. Any setrlimit clamps the hard limit, so the old hard limit can't be set again: set the old
        // soft limit with the hard limit as it reads now.
        var now = rlimit()
        getrlimit(RLIMIT_NPROC, &now)
        var restore = rlimit(rlim_cur: old.rlim_cur, rlim_max: now.rlim_max)
        setrlimit(RLIMIT_NPROC, &restore)
        let back = Process()
        back.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        let restored: Bool
        do { try back.run(); back.waitUntilExit(); restored = true } catch { restored = false }
        return (index, read, true, blocked, restored)
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: no program can be started and the index and every evidence file still read as they do otherwise")
    func readsWithNoProgramStartable() async throws {
        let p = try Big.project()
        addEvidence(p)
        try p.git(["gc", "-q", "--aggressive"])
        let reader = makeReader()
        let expectedIndex = try await reader.index(of: p.root)
        #expect(expectedIndex.records == .read, "instrument fault: expected the records read, got \(expectedIndex.records)")
        var expectedFiles: [String: EvidenceFile] = [:]
        for path in evidenceFiles(p) { expectedFiles[path] = try await reader.file(path, in: p.root) }
        #expect(expectedFiles.count == 2, "instrument fault: expected 2 evidence files, got \(expectedFiles.count)")

        let result = await Self.readWithoutSpawning(reader, p.root)
        try #require(result.lowered, "instrument fault: couldn't lower the process limit")
        try #require(result.restored, "instrument fault: the process limit couldn't be put back, so no later test can start a program")
        #expect(result.spawnBlocked, "instrument fault: expected starting a program to fail with the process limit at 1, but it started")
        #expect(result.index == expectedIndex, "clause 5.1: expected the index unchanged when no program can start (the reader must read git's own files), got \(String(describing: result.index?.records))")
        #expect(result.files == expectedFiles, "clause 5.1: expected every evidence file read unchanged when no program can start, got \(result.files.keys.sorted()) of \(expectedFiles.keys.sorted())")
    }

    // clear-clause: evidence#5.1
    @Test("evidence#5.1: it runs no git by absolute path either (git's own trace, set in the environment, stays empty)")
    func runsNoGitByAbsolutePath() async throws {
        let p = try Big.project()
        addEvidence(p)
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
        #expect(result.index.records == .read, "instrument fault: expected the records read, got \(result.index.records)")
        for (name, path) in traces {
            #expect(!FileManager.default.fileExists(atPath: path), "clause 5.1: expected no git run (\(name) written), but it holds: \((try? String(contentsOfFile: path, encoding: .utf8)) ?? "")")
        }
    }

    // clear-clause: evidence#5.1
    // clear-needs: app
    @Test("evidence#5.1: no program is run in the app", .disabled("NOT RUN: needs app: with CLEARView open on a project with a clear-records branch that isn't allowed (viewer-window#16.10), open the evidence view and every test file, and check in Activity Monitor or `sudo eslogger exec` that CLEARView starts no program, git included; the reader itself runs no program even in an allowed project"))
    func noProgramInApp() async throws {}
}

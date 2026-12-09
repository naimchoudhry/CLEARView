import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 6.2: whether the remaining tasks list is out of date.
@Suite("evidence#6.2")
struct TaskInputsTests {
    static let paths = ["specs", "units/u", "clear/VERSION"]
    static let zeros = String(repeating: "0", count: 40)

    /// A project with spec a, a unit u, `clear/VERSION`, and a repository whose `main` is a commit (its hash given).
    static func base(git: Bool = true) throws -> (project: Project, main: String?) {
        let p = Project()
        p.specA()
        p.write("units/u/src/X.swift", "struct X {}\n")
        p.write("units/u/tests/audit/a/ATests.swift", "import Testing\n")
        p.write("clear/VERSION", "0.3\n")
        guard git else { return (p, nil) }
        try p.initGit()
        let main = try p.commitRecords(["README.md": "main\n"], branch: "main")
        return (p, main)
    }

    /// Writes `clear/todo.json` recording the files as they are now (by the oracle, unless `fingerprint` is given) and `refs`.
    static func record(_ p: Project, paths: [String] = TaskInputsTests.paths, fingerprint: String? = nil, refs: [String: String?]) {
        let fp = fingerprint ?? TaskInputsOracle.fingerprint(paths: paths, files: p.filesOnDisk())
        p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: paths, fingerprint: fp, refs: refs)))
    }

    static func outOfDate(_ p: Project) async throws -> Bool { try await p.list().isOutOfDate }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: example: files as they are, main as it is and no clear-records branch is not out of date")
    func exampleNotOutOfDate() async throws {
        let (p, main) = try Self.base()
        Self.record(p, refs: ["main": main, "clear-records": nil])
        let list = try await p.list()
        #expect(!list.isOutOfDate, "clause 6.2: expected a list not out of date when its files, its main and its absent clear-records are as recorded, got out of date")
        #expect(list.tasks.map(\.id) == ["x"], "clause 6.2: expected the list's tasks as written whatever it says of its age, got \(list.tasks.map(\.id))")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: example: one byte of a spec, a file added under units/u, clear/VERSION removed, main moved or a clear-records branch made, each makes it out of date")
    func exampleEachMakesOutOfDate() async throws {
        let edits: [(String, (Project) throws -> Void)] = [
            ("one byte of specs/a/requirements.md changing", { $0.write("specs/a/requirements.md", $0.read("specs/a/requirements.md").replacingOccurrences(of: "SHALL be", with: "SHALL bf")) }),
            ("a file added under units/u", { $0.write("units/u/src/New.swift", "struct New {}\n") }),
            ("clear/VERSION removed", { $0.remove("clear/VERSION") }),
            ("main moved to another commit", { try $0.commitRecords(["moved": "1\n"], branch: "main") }),
            ("a clear-records branch made", { try $0.commitRecords(["a/reports/r1.json": "{}\n"]) }),
        ]
        for (label, edit) in edits {
            let (p, main) = try Self.base()
            Self.record(p, refs: ["main": main, "clear-records": nil])
            let before = try await Self.outOfDate(p)
            #expect(!before, "instrument fault: expected the list not out of date before \(label), got out of date")
            try edit(p)
            let after = try await Self.outOfDate(p)
            #expect(after, "clause 6.2: expected the list out of date after \(label), got not out of date")
        }
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: example: changes under .build, to a .DS_Store, or a file added under units/v leave it not out of date")
    func exampleNoEffect() async throws {
        let (p, main) = try Self.base()
        p.write("units/u/.build/x", "built 1\n")
        p.write("specs/a/.DS_Store", "junk 1")
        Self.record(p, refs: ["main": main, "clear-records": nil])
        let edits: [(String, () -> Void)] = [
            ("units/u/.build/x changing", { p.write("units/u/.build/x", "built 2, longer\n") }),
            ("specs/a/.DS_Store changing", { p.write("specs/a/.DS_Store", "junk 2, longer") }),
            ("a file added under units/v", { p.write("units/v/src/V.swift", "struct V {}\n") }),
            ("a file added under units/u/.build", { p.write("units/u/.build/deep/y/z.o", "new") }),
            ("a .DS_Store added under units/u", { p.write("units/u/src/.DS_Store", "new") }),
            ("a file added under an xcuserdata folder under specs", { p.write("specs/a/xcuserdata/me.xcuserdatad/s", "new") }),
        ]
        for (label, edit) in edits {
            edit()
            let now = try await Self.outOfDate(p)
            #expect(!now, "clause 6.2: expected the list not out of date after \(label), got out of date")
        }
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: a list with no inputs is out of date")
    func noInputs() async throws {
        let (p, _) = try Self.base()
        p.writeTodo(Tasks.list([TaskModel(id: "x")]))
        let list = try await p.list()
        #expect(list.isOutOfDate, "clause 6.2: expected a list without inputs out of date, got not out of date")
        #expect(list.tasks.map(\.id) == ["x"], "clause 6.2: expected the tasks as written, got \(list.tasks.map(\.id))")
        let bare = Project(rules: true)
        bare.writeTodo(Tasks.list([]))
        let empty = try await bare.list()
        #expect(empty.isOutOfDate, "clause 6.2: expected an empty list without inputs, in a folder without a repository, out of date, got not out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: the fingerprint is 3.1's: the files of 3.1's first Example, named by their folders, give f255d488f6eb")
    func fingerprintIsThreeOnes() async throws {
        let files = FingerprintTests.example.mapValues { Data($0.utf8) }
        let folders = ["units/u/tests/audit/a", "units/u/tests/audit/oracles", "units/u/tests/audit/fixtures"]
        let reference = TaskInputsOracle.fingerprint(paths: folders, files: files.merging(["units/u/tests/audit/a/.DS_Store": Data("junk".utf8)]) { $1 })
        guard reference == "f255d488f6eb" else {
            Issue.record("instrument fault: the oracle gave \(reference) for 3.1's example, not f255d488f6eb")
            return
        }
        let p = Project()
        for (path, text) in FingerprintTests.example.merging(FingerprintTests.noise, uniquingKeysWith: { $1 }) { p.write(path, text) }
        p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: folders, fingerprint: "f255d488f6eb", refs: [:])))
        let same = try await Self.outOfDate(p)
        #expect(!same, "clause 6.2: expected not out of date for the fingerprint f255d488f6eb of 3.1's example files, got out of date")
        // The same files named one by one.
        p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: Array(files.keys).sorted(), fingerprint: "f255d488f6eb", refs: [:])))
        let named = try await Self.outOfDate(p)
        #expect(!named, "clause 6.2: expected not out of date when the three files are named one by one, got out of date")
        p.write("units/u/tests/audit/oracles/AOracle.swift", "struct BOracle {}\n")
        let changed = try await Self.outOfDate(p)
        #expect(changed, "clause 6.2: expected out of date after one byte of AOracle.swift changed, got not out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: with no file the fingerprint is empty, and only then")
    func emptyFingerprint() async throws {
        let (p, _) = try Self.base(git: false)
        func state(paths: [String], fingerprint: String) async throws -> Bool {
            p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: paths, fingerprint: fingerprint, refs: [:])))
            return try await Self.outOfDate(p)
        }
        let nothing = try await state(paths: [], fingerprint: "empty")
        #expect(!nothing, "clause 6.2: expected no paths with the fingerprint empty not out of date, got out of date")
        let nowhere = try await state(paths: ["nope", "specs/none/x.md", "units/v"], fingerprint: "empty")
        #expect(!nowhere, "clause 6.2: expected paths naming no file with the fingerprint empty not out of date, got out of date")
        let onlyJunk = try await state(paths: ["units/u/.build", "specs/.DS_Store"], fingerprint: "empty")
        #expect(!onlyJunk, "clause 6.2: expected paths naming only .build, .DS_Store files with the fingerprint empty not out of date, got out of date")
        p.write("units/u/.build/x", "x")
        p.write("specs/.DS_Store", "x")
        let junk = try await state(paths: ["units/u", "specs"], fingerprint: TaskInputsOracle.fingerprint(paths: ["units/u", "specs"], files: p.filesOnDisk()))
        #expect(!junk, "clause 6.2: expected the fingerprint of the files without .build and .DS_Store not out of date, got out of date")
        let wrongEmpty = try await state(paths: ["units/u"], fingerprint: "empty")
        #expect(wrongEmpty, "clause 6.2: expected out of date when the files exist and the fingerprint is empty, got not out of date")
        let wrongNone = try await state(paths: [], fingerprint: "000000000000")
        #expect(wrongNone, "clause 6.2: expected out of date when no file is named and the fingerprint isn't empty, got not out of date")
        let wrongOther = try await state(paths: ["nope"], fingerprint: "f255d488f6eb")
        #expect(wrongOther, "clause 6.2: expected out of date when no file exists and the fingerprint isn't empty, got not out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: each file counts once, whether it is named, named twice or under two folders; the path of a file counts as well as its bytes")
    func eachFileOnceAndPathsCount() async throws {
        let (p, _) = try Self.base(git: false)
        p.write("specs/a/notes.md", "notes\n")
        let overlapping = ["specs", "specs/a", "specs/a/notes.md", "specs/a/notes.md", "specs", "units/u/src"]
        let once = TaskInputsOracle.fingerprint(paths: ["specs", "units/u/src"], files: p.filesOnDisk())
        #expect(once == TaskInputsOracle.fingerprint(paths: overlapping, files: p.filesOnDisk()), "instrument fault: the oracle counted a file twice")
        p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: overlapping, fingerprint: once, refs: [:])))
        let same = try await Self.outOfDate(p)
        #expect(!same, "clause 6.2: expected not out of date with each file counted once over overlapping paths, got out of date")

        // The same bytes under another name make another fingerprint.
        let bytes = Data("notes\n".utf8)
        p.remove("specs/a/notes.md")
        p.write("specs/a/other.md", "notes\n")
        let renamed = try await Self.outOfDate(p)
        #expect(renamed, "clause 6.2: expected out of date after a file was renamed (same bytes, another path), got not out of date")
        #expect(TaskInputsOracle.fingerprint(paths: ["specs"], files: ["specs/a/other.md": bytes]) != TaskInputsOracle.fingerprint(paths: ["specs"], files: ["specs/a/notes.md": bytes]),
                "instrument fault: the oracle ignores the path")
        // Two files swapping their bytes.
        let swap = Project()
        swap.write("d/a.txt", "one\n")
        swap.write("d/b.txt", "two\n")
        let fp = TaskInputsOracle.fingerprint(paths: ["d"], files: swap.filesOnDisk())
        swap.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: ["d"], fingerprint: fp, refs: [:])))
        let before = try await Self.outOfDate(swap)
        swap.write("d/a.txt", "two\n")
        swap.write("d/b.txt", "one\n")
        let after = try await Self.outOfDate(swap)
        #expect(!before && after, "clause 6.2: expected not out of date, then out of date after two files swapped their bytes; got out of date \(before), then \(after)")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: a path names a folder only whole: units/u doesn't cover units/ux, and the lines are in the order of their paths' bytes")
    func wholeNamesAndByteOrder() async throws {
        let p = Project()
        for path in ["units/u/b.txt", "units/u/B.txt", "units/u/a-b.txt", "units/u/a.b.txt", "units/u/a/x.txt", "units/u/10.txt", "units/u/2.txt", "units/ux/x.txt", "units/u.txt", "units/v/y.txt"] {
            p.write(path, "bytes of \(path)\n")
        }
        func state(_ paths: [String]) async throws -> Bool {
            let fp = TaskInputsOracle.fingerprint(paths: paths, files: p.filesOnDisk())
            p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: paths, fingerprint: fp, refs: [:])))
            return try await Self.outOfDate(p)
        }
        for paths in [["units/u"], ["units/u", "units/u.txt"], ["units"], ["units/u", "units/v", "units/ux"], ["units/u/a", "units/u/B.txt", "units/u/b.txt"]] {
            let now = try await state(paths)
            #expect(!now, "clause 6.2: expected not out of date for the oracle's fingerprint over \(paths) (whole names, paths ordered by UTF-8 bytes), got out of date")
        }
        // units/u names neither units/ux nor units/u.txt.
        _ = try await state(["units/u"])
        p.write("units/ux/new.txt", "x")
        p.write("units/u.txt", "changed")
        let still = try await Self.outOfDate(p)
        #expect(!still, "clause 6.2: expected units/u not to cover units/ux/new.txt nor units/u.txt, but the list went out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: property: generated trees and paths give the fingerprint the oracle computes; any change to a counted file, and no change to another, shows")
    func propertyFingerprints() async throws {
        var rng = seededGenerator(64)
        let seed = rng.seed
        let pieces = ["Alpha", "beta", "a-b", "a.b", "a_b", "b", "Zed", "10", "2", "x y", "xcuserdata2", ".buildx", ".hidden", "deep"]
        let roots = ["specs", "units/u", "units/ux", "units/v", "docs", "tools"]
        var nonEmpty = 0, countedEdits = 0, uncountedEdits = 0, added = 0
        for round in 0..<110 {
            let p = Project()
            var files = Set<String>()
            for _ in 0..<rng.int(0...14) {
                var parts = [rng.pick(roots)]
                for _ in 0..<rng.int(0...3) { parts.append(rng.pick(pieces + [".build", "xcuserdata"])) }
                parts.append(rng.chance(12) ? ".DS_Store" : rng.pick(pieces) + ".txt")
                files.insert(parts.joined(separator: "/"))
            }
            for path in files where files.contains(where: { $0.hasPrefix(path + "/") }) { files.remove(path) }
            for path in files.sorted() { p.write(path, data: Data(rng.bytes(rng.pick([0, 1, 5, 30])))) }
            var ancestors = Set<String>()
            for path in files {
                var parts = path.split(separator: "/").map(String.init)
                parts.removeLast()
                while !parts.isEmpty { ancestors.insert(parts.joined(separator: "/")); parts.removeLast() }
            }
            func clean(_ path: String) -> Bool { !path.split(separator: "/").contains { $0 == ".build" || $0 == "xcuserdata" } }
            let candidates = (files.sorted() + ancestors.sorted() + roots + ["nope", "specs/nope/x.md", "units/u/zzz"]).filter(clean)
            var paths = (0..<rng.int(0...5)).map { _ in rng.pick(candidates) }
            if rng.chance(30), let first = paths.first { paths.append(first) }
            // Two rounds in three name `specs`, which holds a file of its own, so that at least 73 fingerprints aren't "empty",
            // counted edits and added files are seen at least 73 times, and every third round has a file no path counts (at
            // least 37), whatever the seed.
            if round % 3 != 2 { p.write("specs/Forced.txt", data: Data([3])); files.insert("specs/Forced.txt"); paths.append("specs") }
            if round % 3 == 0 { p.write("outside-the-paths/Forced.txt", data: Data([4])); files.insert("outside-the-paths/Forced.txt") }
            let onDisk = p.filesOnDisk()
            let want = TaskInputsOracle.fingerprint(paths: paths, files: onDisk)
            if want != "empty" { nonEmpty += 1 }
            func state(_ fingerprint: String) async throws -> Bool {
                p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: paths, fingerprint: fingerprint, refs: [:])))
                return try await Self.outOfDate(p)
            }
            let detail = "round \(round), paths \(paths), files \(files.sorted())"
            let matching = try await state(want)
            #expect(!matching, "clause 6.2 (seed \(seed), \(detail)): expected not out of date for the oracle's fingerprint \(want), got out of date")
            var other = Array(want)
            if want == "empty" { other = Array("000000000000") } else { other[11] = other[11] == "0" ? "1" : "0" }
            let differing = try await state(String(other))
            #expect(differing, "clause 6.2 (seed \(seed), \(detail)): expected out of date for a fingerprint that isn't \(want), got not out of date")
            // Edits after recording `want`.
            p.writeTodo(Tasks.list([TaskModel(id: "x")], inputs: Tasks.inputs(paths: paths, fingerprint: want, refs: [:])))
            let existing = onDisk.keys.filter { files.contains($0) }.sorted()
            let uncounted = existing.filter { !TaskInputsOracle.counted($0, paths: paths) }
            let counted = existing.filter { TaskInputsOracle.counted($0, paths: paths) }
            if let target = uncounted.first {
                uncountedEdits += 1
                p.write(target, data: (onDisk[target] ?? Data()) + Data([7]))
                let now = try await Self.outOfDate(p)
                #expect(!now, "clause 6.2 (seed \(seed), \(detail)): expected a change to \(target), which the paths don't count, to leave the list not out of date, got out of date")
            }
            if let target = counted.last {
                countedEdits += 1
                p.write(target, data: (onDisk[target] ?? Data()) + Data([9]))
                let now = try await Self.outOfDate(p)
                #expect(now, "clause 6.2 (seed \(seed), \(detail)): expected a change to the counted file \(target) to make the list out of date, got not out of date")
            }
            if let folder = paths.first(where: { ancestors.contains($0) || roots.contains($0) }) {
                added += 1
                p.write("\(folder)/zz-new-file.txt", "new")
                let now = try await Self.outOfDate(p)
                #expect(now, "clause 6.2 (seed \(seed), \(detail)): expected a file added under \(folder) to make the list out of date, got not out of date")
            }
        }
        #expect(nonEmpty > 50 && countedEdits > 40 && uncountedEdits > 20 && added > 40, "instrument fault (seed \(seed)): too few cases to mean anything: nonempty \(nonEmpty), counted edits \(countedEdits), uncounted edits \(uncountedEdits), files added \(added)")
    }

    // MARK: branches

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: a branch that names another commit than the recorded one, no commit where one is recorded, or a commit where null is, makes it out of date")
    func refsEachWay() async throws {
        let (p, main) = try Self.base()
        let records = try p.commitRecords(["a/reports/r.json": "{}\n"])
        let cases: [(String, [String: String?], Bool)] = [
            ("main and clear-records as they are", ["main": main, "clear-records": records], false),
            ("main only, as it is", ["main": main], false),
            ("clear-records only, as it is", ["clear-records": records], false),
            ("no refs at all", [:], false),
            ("a branch that doesn't exist, recorded null", ["nope": nil, "main": main], false),
            ("main recorded as another commit", ["main": Self.zeros], true),
            ("main recorded as the commit of clear-records", ["main": records], true),
            ("main recorded null though it names a commit", ["main": nil], true),
            ("clear-records recorded as the commit of main", ["main": main, "clear-records": main], true),
            ("clear-records recorded null though it names a commit", ["main": main, "clear-records": nil], true),
            ("a branch that doesn't exist, recorded as a commit", ["main": main, "nope": main], true),
            ("a branch that doesn't exist, recorded as another commit", ["nope": Self.zeros], true),
        ]
        for (label, refs, expected) in cases {
            Self.record(p, refs: refs)
            let now = try await Self.outOfDate(p)
            #expect(now == expected, "clause 6.2: expected out of date \(expected) for \(label), got \(now)")
        }
        // Only the branches named matter.
        Self.record(p, refs: ["main": main])
        try p.commitRecords(["a/reports/r2.json": "{}\n"])
        try p.commitRecords(["other": "x"], branch: "side")
        let others = try await Self.outOfDate(p)
        #expect(!others, "clause 6.2: expected clear-records moving and a side branch made, neither named, to leave the list not out of date, got out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: a branch is read from packed-refs when it isn't a file in refs/heads, as 2.1 reads clear-records; a loose branch wins over a packed one")
    func packedRefs() async throws {
        let (p, main) = try Self.base()
        let records = try p.commitRecords(["a/reports/r.json": "{}\n"])
        Self.record(p, refs: ["main": main, "clear-records": records])
        try p.git(["pack-refs", "--all"])
        let loose = (try? FileManager.default.contentsOfDirectory(atPath: p.url(".git/refs/heads").path)) ?? []
        #expect(loose.isEmpty, "instrument fault: expected refs/heads to hold no file after pack-refs --all, got \(loose)")
        let packed = try await Self.outOfDate(p)
        #expect(!packed, "clause 6.2: expected the packed branches read and the list not out of date, got out of date")
        Self.record(p, refs: ["main": Self.zeros, "clear-records": records])
        let wrong = try await Self.outOfDate(p)
        #expect(wrong, "clause 6.2: expected out of date when the packed main isn't the recorded commit, got not out of date")
        Self.record(p, refs: ["main": main, "clear-records": nil])
        let made = try await Self.outOfDate(p)
        #expect(made, "clause 6.2: expected out of date when a packed clear-records is recorded null, got not out of date")

        // The branch moves after packing: its loose file is the newer.
        let moved = try p.commitRecords(["moved": "1\n"], branch: "main")
        #expect(moved != main, "instrument fault: main didn't move")
        let looseFile = p.read(".git/refs/heads/main").trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(looseFile == moved, "instrument fault: expected a loose refs/heads/main naming \(moved), got \(looseFile)")
        Self.record(p, refs: ["main": moved, "clear-records": records])
        let current = try await Self.outOfDate(p)
        #expect(!current, "clause 6.2: expected the loose main, newer than the packed one, to be the commit read: not out of date, got out of date")
        Self.record(p, refs: ["main": main, "clear-records": records])
        let stale = try await Self.outOfDate(p)
        #expect(stale, "clause 6.2: expected the packed (older) main commit not to be read while a loose main exists: out of date, got not out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: a branch whose name holds a slash is read from its folder or from packed-refs")
    func slashedBranchNames() async throws {
        let (p, main) = try Self.base()
        let feature = try p.commitRecords(["f": "1\n"], branch: "feature/deep/x")
        Self.record(p, refs: ["main": main, "feature/deep/x": feature])
        let loose = try await Self.outOfDate(p)
        #expect(!loose, "clause 6.2: expected feature/deep/x read from refs/heads/feature/deep/x, not out of date, got out of date")
        try p.git(["pack-refs", "--all"])
        let packed = try await Self.outOfDate(p)
        #expect(!packed, "clause 6.2: expected feature/deep/x read from packed-refs, not out of date, got out of date")
        Self.record(p, refs: ["main": main, "feature/deep/x": main])
        let wrong = try await Self.outOfDate(p)
        #expect(wrong, "clause 6.2: expected out of date when feature/deep/x is recorded as another commit, got not out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: with no .git, a branch names no commit: recorded null it is not out of date, recorded a commit it is")
    func noRepository() async throws {
        let (p, _) = try Self.base(git: false)
        Self.record(p, refs: ["main": nil, "clear-records": nil])
        let nulls = try await Self.outOfDate(p)
        #expect(!nulls, "clause 6.2: expected not out of date for branches recorded null in a folder without a repository, got out of date")
        Self.record(p, refs: [:])
        let none = try await Self.outOfDate(p)
        #expect(!none, "clause 6.2: expected not out of date for no recorded branch in a folder without a repository, got out of date")
        Self.record(p, refs: ["main": Self.zeros, "clear-records": nil])
        let commit = try await Self.outOfDate(p)
        #expect(commit, "clause 6.2: expected out of date for a branch recorded as a commit in a folder without a repository, got not out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: a branch that can't be read names no commit")
    func unreadableBranch() async throws {
        let (p, main) = try Self.base()
        let file = p.url(".git/refs/heads/main").path
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file) }
        guard !FileManager.default.isReadableFile(atPath: file) else {
            Issue.record("instrument fault: a ref file with permissions 000 is readable here, so the unreadable-branch check can't be made")
            return
        }
        Self.record(p, refs: ["main": main])
        let recordedCommit = try await Self.outOfDate(p)
        #expect(recordedCommit, "clause 6.2: expected out of date when main can't be read but a commit is recorded, got not out of date")
        Self.record(p, refs: ["main": nil])
        let recordedNull = try await Self.outOfDate(p)
        #expect(!recordedNull, "clause 6.2: expected not out of date when main can't be read (it names no commit) and null is recorded, got out of date")
    }

    // clear-clause: evidence#6.2
    @Test("evidence#6.2: in a linked worktree the branches are read from the main checkout's repository, and the files from the worktree")
    func linkedWorktree() async throws {
        let main = Project()
        try main.initGit()
        try main.git(["commit", "-q", "--allow-empty", "-m", "init"])
        let wtURL = FileManager.default.temporaryDirectory.appendingPathComponent("wt-\(UUID().uuidString)")
        try main.git(["worktree", "add", "-q", wtURL.path, "-b", "side"])
        defer { _ = try? Git.run(["worktree", "remove", "--force", wtURL.path], in: main.root) }
        let wt = Project(adopting: wtURL)
        wt.specA()
        wt.write("units/u/src/X.swift", "struct X {}\n")
        wt.write("clear/VERSION", "0.3\n")
        let mainCommit = try main.git(["rev-parse", "refs/heads/main"]).trimmingCharacters(in: .whitespacesAndNewlines)
        let side = try wt.commitRecords(["x": "y\n"], branch: "side", in: wt.root)
        let records = try main.commitRecords(["a/reports/r.json": "{}\n"])
        #expect(Set([mainCommit, side, records]).count == 3, "instrument fault: expected three different commits")
        let gitFile = wt.read(".git")
        #expect(gitFile.hasPrefix("gitdir: "), "instrument fault: expected the worktree's .git to be a file reading gitdir:, got \(gitFile)")

        Self.record(wt, refs: ["main": mainCommit, "side": side, "clear-records": records])
        let fresh = try await Self.outOfDate(wt)
        #expect(!fresh, "clause 6.2: expected main, side and clear-records read from the main checkout's repository: not out of date, got out of date")
        Self.record(wt, refs: ["main": mainCommit, "side": side, "clear-records": nil])
        let made = try await Self.outOfDate(wt)
        #expect(made, "clause 6.2: expected out of date when the repository's clear-records is recorded null, got not out of date")
        Self.record(wt, refs: ["main": mainCommit, "side": side, "clear-records": records])
        try main.commitRecords(["moved": "1\n"], branch: "main")
        let moved = try await Self.outOfDate(wt)
        #expect(moved, "clause 6.2: expected out of date after main moved in the main checkout, got not out of date")
        Self.record(wt, refs: ["main": try main.git(["rev-parse", "refs/heads/main"]).trimmingCharacters(in: .whitespacesAndNewlines), "side": side, "clear-records": records])
        wt.write("specs/a/requirements.md", wt.read("specs/a/requirements.md") + "- [3.1] THE A SHALL change.\n")
        let edited = try await Self.outOfDate(wt)
        #expect(edited, "clause 6.2: expected out of date after a spec file of the worktree changed, got not out of date")
    }
}

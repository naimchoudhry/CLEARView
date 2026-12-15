import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 9.3: whether each checkout's folder is a CLEAR project.
@Suite("evidence#9.3")
struct WorktreeProjectTests {
    /// Whether each listed checkout is a CLEAR project, by folder (one form).
    func projects(_ folder: URL) async -> [String: Bool] {
        Dictionary(uniqueKeysWithValues: await worktrees(folder).map { (canonicalPath($0.folder.path), $0.isCLEARProject) })
    }

    func expect(_ actual: [String: Bool], _ expected: [(URL, Bool)], _ what: String, sourceLocation: SourceLocation = #_sourceLocation) {
        for (folder, value) in expected {
            let found = actual[canonicalPath(folder.path)]
            #expect(found == value, "clause 9.3: \(what): expected \(folder.lastPathComponent) \(value ? "to be" : "not to be") a CLEAR project, got \(String(describing: found)) (all: \(actual))", sourceLocation: sourceLocation)
        }
    }

    // clear-clause: evidence#9.3
    @Test("evidence#9.3: example: clear/rules.md committed on main after the worktree was made makes the main checkout one and not the worktree; written there, both")
    func exampleCommittedAfterwards() async throws {
        let r = try ExampleRepository()
        r.box.write("P/clear/rules.md", "# Rules\n")
        try r.box.git(["add", "clear/rules.md"], in: "P")
        try r.box.git(["commit", "-q", "-m", "rules"], in: "P")
        #expect(!FileManager.default.fileExists(atPath: r.fix.path + "/clear/rules.md"), "instrument fault: expected /P-fix not to hold clear/rules.md")
        expect(await projects(r.p), [(r.p, true), (r.fix, false), (r.tidy, false)], "rules.md committed on main only")
        r.box.write("P-fix/clear/rules.md", "# Rules\n")
        expect(await projects(r.p), [(r.p, true), (r.fix, true), (r.tidy, false)], "rules.md written in /P-fix, uncommitted")
        expect(await projects(r.fix), [(r.p, true), (r.fix, true), (r.tidy, false)], "the same, asked about /P-fix")
    }

    // clear-clause: evidence#9.3
    @Test("evidence#9.3: example: a checkout where clear/rules.md is a folder is not one; a worktree whose branch holds the file and whose folder was removed is not one")
    func exampleFolderAndMissing() async throws {
        let r = try ExampleRepository()
        r.box.write("P/clear/rules.md", "# Rules\n")
        try r.box.git(["add", "clear/rules.md"], in: "P")
        try r.box.git(["commit", "-q", "-m", "rules"], in: "P")
        try r.box.git(["worktree", "add", "-q", "../P-rules", "-b", "rules"], in: "P")
        let rules = r.box.url("P-rules")
        #expect(FileManager.default.fileExists(atPath: rules.path + "/clear/rules.md"), "instrument fault: expected /P-rules to hold clear/rules.md")
        expect(await projects(r.p), [(r.p, true), (rules, true)], "before anything is removed")
        r.box.folder("P-fix/clear/rules.md")
        try FileManager.default.removeItem(at: rules)
        let list = await worktrees(r.p)
        let rulesEntry = list.first { canonicalPath($0.folder.path) == canonicalPath(rules.path) }
        #expect(rulesEntry?.isMissing == true, "instrument fault: expected /P-rules to be missing, got \(String(describing: rulesEntry))")
        expect(await projects(r.p), [(r.p, true), (r.fix, false), (rules, false), (r.tidy, false)], "clear/rules.md a folder in /P-fix and /P-rules removed")
    }

    // clear-clause: evidence#9.3
    @Test("evidence#9.3: must not read the file: an empty, binary, huge or unreadable clear/rules.md still makes a CLEAR project")
    func mustNotReadTheFile() async throws {
        let box = Sandbox()
        box.skeleton("R")
        let cases: [(String, Data, Int)] = [
            ("empty", Data(), 0o644), ("binary", Data([0, 255, 254, 1, 2, 0xC3, 0x28]), 0o644),
            ("huge", Data(repeating: 0x41, count: 3_000_000), 0o644), ("unreadable", Data("# Rules\n".utf8), 0o000),
        ]
        for (i, item) in cases.enumerated() {
            let folder = "w-\(item.0)"
            box.entry(repository: "R/.git", "e\(i)", gitdir: box.path("\(folder)/.git") + "\n", head: nil)
            box.linkedCheckout(folder, repository: "R/.git", entry: "e\(i)")
            box.write("\(folder)/clear/rules.md", data: item.1)
            try FileManager.default.setAttributes([.posixPermissions: item.2], ofItemAtPath: box.path("\(folder)/clear/rules.md"))
        }
        let found = await projects(box.url("R"))
        for item in cases {
            #expect(found[canonicalPath(box.path("w-\(item.0)"))] == true, "clause 9.3: expected a folder holding \(item.0) clear/rules.md to be a CLEAR project, got \(String(describing: found[canonicalPath(box.path("w-\(item.0)"))]))")
        }
    }

    // clear-clause: evidence#9.3
    @Test("evidence#9.3: must not say so of a folder in which clear/rules.md is a folder, or when only another path holds a rules.md")
    func mustNotSayYesForOtherThings() async throws {
        let box = Sandbox()
        box.skeleton("R")
        box.folder("R/clear/rules.md/nested")
        box.write("R/clear/rules.md/rules.md", "# Rules\n")
        let layouts: [(String, String)] = [("top", "rules.md"), ("clearonly", "clear/other.md"), ("nested", "docs/clear/rules.md"), ("rulesdir", "clear/rules.md/rules.md")]
        for (i, item) in layouts.enumerated() {
            box.entry(repository: "R/.git", "e\(i)", gitdir: box.path("w-\(item.0)/.git") + "\n", head: nil)
            box.linkedCheckout("w-\(item.0)", repository: "R/.git", entry: "e\(i)")
            box.write("w-\(item.0)/\(item.1)", "# Rules\n")
        }
        let found = await projects(box.url("R"))
        #expect(found[canonicalPath(box.path("R"))] == false, "clause 9.3: expected a main checkout whose clear/rules.md is a folder not to be a CLEAR project, got \(String(describing: found[canonicalPath(box.path("R"))]))")
        for item in layouts {
            #expect(found[canonicalPath(box.path("w-\(item.0)"))] == false, "clause 9.3: expected a folder holding only \(item.1) not to be a CLEAR project, got \(String(describing: found[canonicalPath(box.path("w-\(item.0)"))]))")
        }
    }

    // clear-clause: evidence#9.3
    @Test("evidence#9.3: a missing checkout is not a CLEAR project, even where clear/rules.md was")
    func missingIsNotAProject() async throws {
        let box = Sandbox()
        box.skeleton("R")
        box.entry(repository: "R/.git", "gone", gitdir: box.path("gone/.git") + "\n", head: nil)
        box.entry(repository: "R/.git", "here", gitdir: box.path("here/.git") + "\n", head: nil)
        box.linkedCheckout("here", repository: "R/.git", entry: "here")
        box.write("here/clear/rules.md", "# Rules\n")
        let list = await worktrees(box.url("R"))
        let gone = list.first { $0.folder.lastPathComponent == "gone" }
        let here = list.first { $0.folder.lastPathComponent == "here" }
        #expect(gone?.isMissing == true && gone?.isCLEARProject == false, "clause 9.3: expected the missing checkout not to be a CLEAR project, got \(String(describing: gone))")
        #expect(here?.isMissing == false && here?.isCLEARProject == true, "clause 9.3: expected the checkout holding clear/rules.md to be one, got \(String(describing: here))")
        let main = list.first { $0.isMain }
        #expect(main?.isCLEARProject == false, "clause 9.3: expected the main checkout without clear/rules.md not to be one, got \(String(describing: main))")
    }
}

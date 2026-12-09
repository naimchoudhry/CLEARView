import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 6.4: whether a folder holds a git repository.
@Suite("evidence#6.4")
struct HoldsRepositoryTests {
    // clear-clause: evidence#6.4
    @Test("evidence#6.4: example: a folder holding a .git folder holds a repository")
    func gitFolder() async throws {
        let p = Project()
        try p.initGit()
        var isDirectory: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: p.url(".git").path, isDirectory: &isDirectory) && isDirectory.boolValue, "instrument fault: expected .git to be a folder")
        let holds = await makeReader().holdsRepository(p.root)
        #expect(holds, "clause 6.4: expected true for a folder holding a .git folder, got \(holds)")
    }

    // clear-clause: evidence#6.4
    @Test("evidence#6.4: example: a linked worktree made with git worktree add, whose .git is a file, holds a repository")
    func linkedWorktree() async throws {
        let main = Project()
        try main.initGit()
        try main.git(["commit", "-q", "--allow-empty", "-m", "init"])
        let wtURL = FileManager.default.temporaryDirectory.appendingPathComponent("wt-\(UUID().uuidString)")
        try main.git(["worktree", "add", "-q", wtURL.path, "-b", "side"])
        let wt = Project(adopting: wtURL)
        defer { _ = try? Git.run(["worktree", "remove", "--force", wtURL.path], in: main.root) }
        var isDirectory: ObjCBool = true
        #expect(FileManager.default.fileExists(atPath: wt.url(".git").path, isDirectory: &isDirectory) && !isDirectory.boolValue, "instrument fault: expected the worktree's .git to be a file")
        let holds = await makeReader().holdsRepository(wt.root)
        #expect(holds, "clause 6.4: expected true for a linked worktree (.git a file), got \(holds)")
    }

    // clear-clause: evidence#6.4
    @Test("evidence#6.4: example: a folder holding no .git doesn't hold a repository")
    func noGit() async throws {
        let p = Project()
        p.write("README.md", "x\n")
        let holds = await makeReader().holdsRepository(p.root)
        #expect(!holds, "clause 6.4: expected false for a folder with no .git, got \(holds)")
    }

    // clear-clause: evidence#6.4
    @Test("evidence#6.4: example: a folder holding no .git, inside a folder that holds one, doesn't hold a repository")
    func insideRepository() async throws {
        let outer = Project()
        try outer.initGit()
        outer.write("inner/clear/rules.md", "# Rules\n")
        #expect(FileManager.default.fileExists(atPath: outer.url(".git").path), "instrument fault: expected the outer folder to hold .git")
        let holds = await makeReader().holdsRepository(outer.url("inner"))
        #expect(!holds, "clause 6.4: expected false for a folder inside a repository holding no .git itself, got \(holds)")
    }

    // clear-clause: evidence#6.4
    @Test("evidence#6.4: must not look for .git anywhere but in the folder itself, such as in a folder around it")
    func mustNotLookAround() async throws {
        let outer = Project()
        try outer.initGit()
        outer.write("a/b/c/x.txt", "x\n")
        let reader = makeReader()
        for path in ["a", "a/b", "a/b/c"] {
            let holds = await reader.holdsRepository(outer.url(path))
            #expect(!holds, "clause 6.4: expected false for \(path), in a folder that holds .git, got \(holds)")
        }
        let top = await reader.holdsRepository(outer.root)
        #expect(top, "instrument fault: the folder holding .git should hold a repository, got \(top)")
    }
}

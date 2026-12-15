import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 9.1: the checkouts of the repository whose `.git` is in the folder asked about.
@Suite("evidence#9.1")
struct WorktreeListTests {
    func expect(_ actual: [Brief], _ expected: [Brief], _ what: String, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(actual == expected, "clause 9.1: \(what): expected \(describe(expected)), got \(describe(actual))", sourceLocation: sourceLocation)
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: example: a repository with two linked worktrees lists three, the main checkout first, whether asked about it or about a linked worktree")
    func exampleThree() async throws {
        let r = try ExampleRepository()
        #expect(FileManager.default.fileExists(atPath: r.fix.path + "/.git") && FileManager.default.fileExists(atPath: r.tidy.path + "/.git"), "instrument fault: expected git to make both linked worktrees")
        expect(await briefs(r.p), r.three(asked: r.p), "asked about the main checkout")
        expect(await briefs(r.fix), r.three(asked: r.fix), "asked about /P-fix")
        expect(await briefs(r.tidy), r.three(asked: r.tidy), "asked about the worktree inside the main checkout")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: example: a linked worktree's folder removed lists it as missing, until git worktree prune")
    func exampleMissingThenPruned() async throws {
        let r = try ExampleRepository()
        try FileManager.default.createDirectory(at: r.box.url("Trash"), withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: r.fix, to: r.box.url("Trash/P-fix"))
        #expect(!FileManager.default.fileExists(atPath: r.fix.path), "instrument fault: expected /P-fix to be gone")
        expect(await briefs(r.p), r.three(asked: r.p, missing: [r.fix.path]), "after /P-fix was moved away")
        try r.box.git(["worktree", "prune"], in: "P")
        expect(await briefs(r.p), [Brief(r.p.path, main: true, asked: true), Brief(r.tidy.path)], "after git worktree prune")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: example: a repository with no linked worktree lists one; a folder with no .git, or one inside a checkout, lists none")
    func exampleOneAndNone() async throws {
        let box = Sandbox()
        try box.repository("Q")
        box.folder("plain")
        box.write("plain/README.md", "x\n")
        box.write("Q/docs/a.md", "x\n")
        expect(await briefs(box.url("Q")), [Brief(box.path("Q"), main: true, asked: true)], "a repository with no linked worktree")
        expect(await briefs(box.url("plain")), [], "a folder with no .git")
        expect(await briefs(box.url("Q/docs")), [], "a folder inside a checkout")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: example: a bare repository's worktree, asked about, lists one, the folder asked about, and no main checkout")
    func exampleBare() async throws {
        let r = try ExampleRepository()
        try r.box.git(["clone", "-q", "--bare", r.p.path, r.box.path("B.git")], in: ".")
        try r.box.git(["worktree", "add", "-q", "../B-main", "main"], in: "B.git")
        expect(await briefs(r.box.url("B-main")), [Brief(r.box.path("B-main"), asked: true)], "asked about the bare repository's worktree")
        let bare = await briefs(r.box.url("B.git"))
        expect(bare, [], "asked about the bare repository's own folder, which holds no .git")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: example: a gitdir file written as git worktree add --relative-paths writes it names the folder, and a worktrees folder holding only HEAD is not listed")
    func exampleRelativePaths() async throws {
        let r = try ExampleRepository()
        try r.box.git(["worktree", "add", "-q", "--relative-paths", "../W", "-b", "w"], in: "P")
        let written = r.box.read("P/.git/worktrees/W/gitdir").trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(written == "../../../../W/.git", "instrument fault: expected git to write \"../../../../W/.git\", got \(written.debugDescription)")
        r.box.write("P/.git/worktrees/x/HEAD", "ref: refs/heads/x\n")
        let all = r.three(asked: r.p) + [Brief(r.box.path("W"))]
        let sorted = all.sorted { Array($0.path.utf8).lexicographicallyPrecedes(Array($1.path.utf8)) }
        expect(await briefs(r.p), sorted, "asked about P, with the relative gitdir and the HEAD-only folder")
        let fromW = await briefs(r.box.url("W"))
        let expected = ([Brief(r.p.path, main: true)] + Array(sorted.filter { !$0.isMain }.map { Brief($0.path, asked: $0.path == canonicalPath(r.box.path("W"))) }))
        expect(fromW, expected, "asked about /W, whose own .git file is relative too")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: the linked worktrees follow the order of their folders' paths' UTF-8 bytes")
    func orderIsUTF8Bytes() async throws {
        let box = Sandbox()
        box.skeleton("R")
        let names = ["z", "Z", "a b", "a-b", "a.b", "a_b", "é", "B", "10", "9", "a", "ab"]
        for (i, name) in names.enumerated() {
            let folder = "wts/\(name)"
            box.entry(repository: "R/.git", "e\(i)", gitdir: box.path("\(folder)/.git") + "\n", head: nil)
            box.linkedCheckout(folder, repository: "R/.git", entry: "e\(i)")
        }
        let list = await worktrees(box.url("R"))
        let given = list.map { $0.folder.path }
        #expect(list.first?.isMain == true, "clause 9.1: expected the main checkout first, got \(given)")
        let linked = Array(given.dropFirst())
        let expected = linked.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
        #expect(linked == expected, "clause 9.1: expected the linked worktrees in the order of their paths' UTF-8 bytes \(expected), got \(linked)")
        let found = Set(linked.map { ($0 as NSString).lastPathComponent.precomposedStringWithCanonicalMapping })
        #expect(found == Set(names.map { $0.precomposedStringWithCanonicalMapping }), "clause 9.1: expected one worktree for each of \(names), got \(found)")
        let hand = ["10", "9", "B", "Z", "a", "a b", "a-b", "a.b", "a_b", "ab", "z", "é"]
        #expect(linked.map { ($0 as NSString).lastPathComponent.precomposedStringWithCanonicalMapping } == hand, "clause 9.1: expected the names in the order \(hand), got \(linked.map { ($0 as NSString).lastPathComponent })")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: a folder's path is given as the files give it, with . and .. worked out and no / at its end")
    func pathsAreWorkedOut() async throws {
        let box = Sandbox()
        box.skeleton("R")
        box.entry(repository: "R/.git", "a", gitdir: box.path("wts/./x/../a/.git") + "\n", head: nil)
        box.linkedCheckout("wts/a", repository: "R/.git", entry: "a")
        box.entry(repository: "R/.git", "b", gitdir: "../../../../wts//b/./.git  \r\n", head: nil)
        box.linkedCheckout("wts/b", repository: "R/.git", entry: "b")
        let list = await worktrees(box.url("R"))
        #expect(list.map { $0.folder.path } == [box.path("R"), box.path("wts/a"), box.path("wts/b")], "clause 9.1: expected the folders \(box.path("R")), \(box.path("wts/a")) and \(box.path("wts/b")) with . and .. worked out, got \(list.map { $0.folder.path })")
        let linkedFolder = box.path("R-linked")
        box.entry(repository: "R/.git", "c", gitdir: linkedFolder + "/.git\n", head: nil)
        box.linkedCheckout("R-linked", repository: "R/.git", entry: "c")
        box.write("R-linked/.git", "gitdir: \(box.path("R/.git/worktrees/c"))/\n")
        let fromLinked = await worktrees(box.url("R-linked"))
        #expect(fromLinked.first?.folder.path == box.path("R"), "clause 9.1: expected the main checkout \(box.path("R")) with no / at its end when the .git file's path ends in /, got \(String(describing: fromLinked.first?.folder.path))")
        #expect(fromLinked.contains { $0.isAskedAbout && $0.folder.path == linkedFolder }, "clause 9.1: expected /R-linked to be the folder asked about, got \(fromLinked.map { ($0.folder.path, $0.isAskedAbout) })")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: a repository kept apart from its main checkout lists the main checkout only when it is the folder asked about")
    func separateGitDirectory() async throws {
        let box = Sandbox()
        try box.repository("M", gitDirectory: "M-repo")
        try box.git(["worktree", "add", "-q", "../L", "-b", "l"], in: "M")
        #expect(box.read("M/.git").hasPrefix("gitdir: "), "instrument fault: expected M's .git to be a file")
        let fromMain = await briefs(box.url("M"))
        expect(fromMain, [Brief(box.path("M"), main: true, asked: true), Brief(box.path("L"))], "asked about the main checkout of a repository kept apart")
        let fromLinked = await briefs(box.url("L"))
        expect(fromLinked, [Brief(box.path("L"), asked: true)], "asked about a linked worktree of a repository kept apart: no main checkout")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: the main checkout is the folder that holds a repository folder named .git; the folder asked about is a linked worktree only when its .git names a worktrees/<name>")
    func mainAndAskedRules() async throws {
        let box = Sandbox()
        box.skeleton("R")
        box.entry(repository: "R/.git", "one", gitdir: box.path("O/.git") + "\n", head: nil)
        box.linkedCheckout("O", repository: "R/.git", entry: "one")
        box.entry(repository: "R/.git", "two", gitdir: box.path("T/.git") + "\n", head: nil)
        box.linkedCheckout("T", repository: "R/.git", entry: "two")
        let fromOne = await briefs(box.url("O"))
        expect(fromOne, [Brief(box.path("R"), main: true), Brief(box.path("O"), asked: true), Brief(box.path("T"))], "asked about the worktree whose entry is \"one\"")
        let fromTwo = await briefs(box.url("T"))
        expect(fromTwo, [Brief(box.path("R"), main: true), Brief(box.path("O")), Brief(box.path("T"), asked: true)], "asked about the worktree whose entry is \"two\"")
        #expect(fromOne.filter(\.isAskedAbout).count == 1 && fromTwo.filter(\.isAskedAbout).count == 1, "clause 9.1: expected exactly one folder asked about in each list, got \(describe(fromOne)) and \(describe(fromTwo))")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: a .git that is neither a repository folder nor a file naming one lists none")
    func notARepository() async throws {
        let box = Sandbox()
        let cases: [(String, String)] = [("empty", ""), ("garbage", "hello\n"), ("no path", "gitdir:\n"), ("binary", "\u{0}\u{1}\u{2}\n")]
        for (name, text) in cases {
            box.write("\(name)/.git", text)
            expect(await briefs(box.url(name)), [], "a .git file holding \(name) (\(text.debugDescription))")
        }
        box.folder("missing")
        expect(await briefs(box.url("missing")), [], "a folder that holds nothing")
        expect(await briefs(box.url("nowhere/at/all")), [], "a folder that does not exist")
    }

    /// 9.1's `P`, with a worktrees entry `name` whose gitdir file holds `gitdir` and whose HEAD holds `head`.
    func addEntry(_ r: ExampleRepository, _ name: String, gitdir: String?, head: String?) {
        r.box.entry(repository: "P/.git", name, gitdir: gitdir, head: head)
    }

    func headsByFolder(_ list: [EvidenceWorktree]) -> [String: EvidenceWorktreeHead] {
        Dictionary(uniqueKeysWithValues: list.map { (canonicalPath($0.folder.path), $0.head) })
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: example: an empty gitdir file is not listed; two entries naming /W list it once on the first entry's branch; an entry naming the main checkout's .git lists it once")
    func exampleEmptyTwiceAndMain() async throws {
        let r = try ExampleRepository()
        addEntry(r, "e", gitdir: "", head: "ref: refs/heads/e\n")
        addEntry(r, "e2", gitdir: "\n", head: "ref: refs/heads/e2\n")
        let w = r.box.path("W")
        addEntry(r, "a", gitdir: w + "/.git\n", head: "ref: refs/heads/a\n")
        addEntry(r, "b", gitdir: w + "/.git\n", head: "ref: refs/heads/b\n")
        r.box.linkedCheckout("W", repository: "P/.git", entry: "a")
        addEntry(r, "m", gitdir: r.p.path + "/.git\n", head: "ref: refs/heads/m\n")
        let list = await worktrees(r.p)
        let all = r.three(asked: r.p) + [Brief(w)]
        expect(list.map(Brief.init), all.sorted { Array($0.path.utf8).lexicographicallyPrecedes(Array($1.path.utf8)) }, "with entries e, e2, a, b and m")
        let heads = headsByFolder(list)
        #expect(heads[canonicalPath(w)] == .branch("a"), "clause 9.1: expected /W on the branch a, the first entry's, got \(String(describing: heads[canonicalPath(w)]))")
        #expect(heads[canonicalPath(r.p.path)] == .branch("main"), "clause 9.1: expected /P with the main checkout's HEAD (the branch main), not entry m's, got \(String(describing: heads[canonicalPath(r.p.path)]))")
        #expect(list.first?.isMain == true && list.filter { canonicalPath($0.folder.path) == canonicalPath(r.p.path) }.count == 1, "clause 9.1: expected /P once, the main checkout, got \(describe(list.map(Brief.init)))")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: example: a worktree whose .git file was deleted with its folder left is listed, and missing; a .git file reading gitdir: /tmp/nowhere lists none")
    func exampleGitFileDeletedAndNowhere() async throws {
        let r = try ExampleRepository()
        try FileManager.default.removeItem(at: r.fix.appendingPathComponent(".git"))
        #expect(FileManager.default.fileExists(atPath: r.fix.path), "instrument fault: expected the folder /P-fix to be left")
        expect(await briefs(r.p), r.three(asked: r.p, missing: [r.fix.path]), "after /P-fix's .git file was deleted")
        let box = Sandbox()
        box.write("N/.git", "gitdir: \(box.path("nowhere"))\n")
        expect(await briefs(box.url("N")), [], "a .git file naming a folder where nothing is")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: a gitdir file whose first line is empty names no folder, so its entry isn't listed, whatever else the file holds")
    func emptyGitdirFirstLine() async throws {
        let box = Sandbox()
        box.skeleton("R")
        box.folder("G")
        let texts = ["", "\n", "\r\n", "   \n", "\n" + box.path("G/.git") + "\n"]
        for (i, text) in texts.enumerated() { box.entry(repository: "R/.git", "e\(i)", gitdir: text, head: "ref: refs/heads/e\(i)\n") }
        expect(await briefs(box.url("R")), [Brief(box.path("R"), main: true, asked: true)], "entries whose gitdir first line is empty")
        box.entry(repository: "R/.git", "ok", gitdir: box.path("G/.git") + "\n", head: nil)
        box.linkedCheckout("G", repository: "R/.git", entry: "ok")
        expect(await briefs(box.url("R")), [Brief(box.path("R"), main: true, asked: true), Brief(box.path("G"))], "with one entry that names /G")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: of the entries that name one folder, the first by its name's UTF-8 bytes is listed, with its HEAD")
    func firstEntryByNameWins() async throws {
        let box = Sandbox()
        box.skeleton("R")
        box.folder("G")
        let marker = box.path("G/.git") + "\n"
        // Written in the reverse of the order of their names' bytes, with spellings of the path that differ.
        box.entry(repository: "R/.git", "b", gitdir: marker, head: "ref: refs/heads/b\n")
        box.entry(repository: "R/.git", "a", gitdir: "../../../../G/../G/.git\n", head: "ref: refs/heads/a\n")
        box.entry(repository: "R/.git", "Z", gitdir: marker, head: "ref: refs/heads/Z\n")
        box.linkedCheckout("G", repository: "R/.git", entry: "Z")
        let list = await worktrees(box.url("R"))
        #expect(list.map { canonicalPath($0.folder.path) } == [canonicalPath(box.path("R")), canonicalPath(box.path("G"))], "clause 9.1: expected /R and /G once, got \(list.map(\.folder.path))")
        #expect(list.last?.head == .branch("Z"), "clause 9.1: expected /G on the branch Z, the entry first by its name's bytes (\"Z\" before \"a\" and \"b\"), got \(String(describing: list.last?.head))")
        box.entry(repository: "R/.git", "0", gitdir: marker, head: nil)
        let again = await worktrees(box.url("R"))
        #expect(again.last?.head == .unknown, "clause 9.1: expected /G unknown, the head of entry \"0\" with no HEAD file, which is first, got \(String(describing: again.last?.head))")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: an entry that names the main checkout's folder isn't listed; the main checkout keeps its own HEAD and its flags")
    func entryNamingMainIsNotListed() async throws {
        let box = Sandbox()
        box.skeleton("R", head: "ref: refs/heads/main\n")
        box.entry(repository: "R/.git", "aaa", gitdir: box.path("R/.git") + "\n", head: "ref: refs/heads/other\n")
        box.entry(repository: "R/.git", "bbb", gitdir: box.path("R/./docs/../.git") + "\n", head: nil)
        let list = await worktrees(box.url("R"))
        #expect(list.count == 1 && list[0].isMain && list[0].isAskedAbout && !list[0].isMissing && list[0].head == .branch("main"), "clause 9.1: expected only the main checkout, asked about, on the branch main, got \(list)")
        box.linkedCheckout("L", repository: "R/.git", entry: "aaa")
        let fromLinked = await worktrees(box.url("L"))
        #expect(fromLinked.filter { canonicalPath($0.folder.path) == canonicalPath(box.path("R")) }.map(\.isMain) == [true], "clause 9.1: expected /R once, as the main checkout, from a worktree whose entry names it, got \(describe(fromLinked.map(Brief.init)))")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: a .git file whose path names no folder (nothing there, or a file) is no such file: none are listed")
    func gitFileNamingNoFolder() async throws {
        let box = Sandbox()
        box.write("target-file", "x\n")
        let cases = [("nothing", box.path("nothing-here")), ("file", box.path("target-file")), ("relative", "../not-a-folder"), ("root-of-nothing", "/nonexistent/path/x")]
        for (name, path) in cases {
            box.write("\(name)/.git", "gitdir: \(path)\n")
            expect(await briefs(box.url(name)), [], "a .git file naming \(path)")
        }
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: must not look for .git in a folder around the folder asked about")
    func mustNotLookAround() async throws {
        let r = try ExampleRepository()
        r.box.write("P/docs/deep/er/a.md", "x\n")
        r.box.write("P-fix/docs/deep/er/a.md", "x\n")
        for folder in [r.box.url("P/docs"), r.box.url("P/docs/deep"), r.box.url("P/docs/deep/er"), r.box.url("P-fix/docs"), r.box.url("P-fix/docs/deep/er"), r.box.url("P/.claude"), r.box.url("P/.git/worktrees"), r.box.url("P/.git/refs")] {
            expect(await briefs(folder), [], "asked about \(folder.path), which holds no .git itself")
        }
        expect(await briefs(r.p), r.three(asked: r.p), "instrument fault: the folder holding .git should list its checkouts")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: must not list a folder of worktrees that holds no gitdir file, a file, or an empty folder")
    func mustNotListEntriesWithoutGitdir() async throws {
        let box = Sandbox()
        box.skeleton("R")
        box.entry(repository: "R/.git", "good", gitdir: box.path("G/.git") + "\n", head: nil)
        box.linkedCheckout("G", repository: "R/.git", entry: "good")
        box.write("R/.git/worktrees/headonly/HEAD", "ref: refs/heads/h\n")
        box.write("R/.git/worktrees/headonly/commondir", "../..\n")
        box.folder("R/.git/worktrees/empty")
        box.write("R/.git/worktrees/.DS_Store", "x")
        box.write("R/.git/worktrees/afile", "gitdir: \(box.path("F/.git"))\n")
        box.write("R/.git/worktrees/gitdirfolder/gitdir/x", "x")
        expect(await briefs(box.url("R")), [Brief(box.path("R"), main: true, asked: true), Brief(box.path("G"))], "a repository whose worktrees folder holds other things than entries with a gitdir file")
    }

    // clear-clause: evidence#9.1
    @Test("evidence#9.1: must not list one folder twice, however its path is written or linked, nor the main checkout again")
    func mustNotListAFolderTwice() async throws {
        let box = Sandbox()
        box.skeleton("R")
        box.folder("G")
        try FileManager.default.createSymbolicLink(atPath: box.path("alias"), withDestinationPath: box.root.path)
        box.entry(repository: "R/.git", "a", gitdir: box.path("G/.git") + "\n", head: nil)
        box.linkedCheckout("G", repository: "R/.git", entry: "a")
        box.entry(repository: "R/.git", "b", gitdir: box.path("G/x/../.git") + "\n", head: nil)
        box.entry(repository: "R/.git", "c", gitdir: "../../../../G/.git\n", head: nil)
        box.entry(repository: "R/.git", "d", gitdir: box.path("alias/G/.git") + "\n", head: nil)
        box.entry(repository: "R/.git", "e", gitdir: box.path("R/.git") + "\n", head: nil)
        let list = await worktrees(box.url("R"))
        let paths = list.map { canonicalPath($0.folder.path) }
        #expect(Set(paths).count == paths.count, "clause 9.1: expected no folder twice, got \(paths)")
        #expect(paths.filter { $0 == canonicalPath(box.path("G")) }.count == 1, "clause 9.1: expected /G listed once, got \(paths)")
        #expect(paths.filter { $0 == canonicalPath(box.path("R")) }.count == 1, "clause 9.1: expected the main checkout /R listed once, got \(paths)")
        #expect(list.first?.isMain == true, "clause 9.1: expected the main checkout first, got \(describe(list.map(Brief.init)))")
    }
}

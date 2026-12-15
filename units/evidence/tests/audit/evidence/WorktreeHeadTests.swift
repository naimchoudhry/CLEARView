import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 9.2: what each worktree has checked out, from its `HEAD`.
@Suite("evidence#9.2")
struct WorktreeHeadTests {
    static let commit = "1a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d"

    /// The head the main checkout of a repository made by hand gives when its `HEAD` file holds `text` (nil: no such file).
    func headOfMain(_ text: String?) async -> EvidenceWorktreeHead? {
        let box = Sandbox()
        box.skeleton("R", head: text)
        let list = await worktrees(box.url("R"))
        guard list.count == 1, list[0].isMain else { return nil }
        return list[0].head
    }

    func expectHead(_ text: String?, _ expected: EvidenceWorktreeHead, sourceLocation: SourceLocation = #_sourceLocation) async {
        let actual = await headOfMain(text)
        #expect(actual == expected, "clause 9.2: a HEAD holding \(String(describing: text).debugDescription): expected \(expected), got \(String(describing: actual))", sourceLocation: sourceLocation)
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: example: ref: refs/heads/clear-batch-3, refs/heads/claude/tidy-1a2b and refs/remotes/origin/main give those branches")
    func exampleBranches() async {
        await expectHead("ref: refs/heads/clear-batch-3\n", .branch("clear-batch-3"))
        await expectHead("ref: refs/heads/claude/tidy-1a2b", .branch("claude/tidy-1a2b"))
        await expectHead("ref: refs/remotes/origin/main\n", .branch("refs/remotes/origin/main"))
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: example: 40 hexadecimal digits give the commit's first 7; an empty HEAD, hello, 39 digits or none give unknown")
    func exampleCommitAndUnknown() async {
        await expectHead(Self.commit + "\n", .detached("1a2b3c4"))
        await expectHead("", .unknown)
        await expectHead("hello\n", .unknown)
        await expectHead(String(Self.commit.dropLast()) + "\n", .unknown)
        await expectHead(nil, .unknown)
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: the ref is what follows ref: without the spaces and tabs at its ends, with or without a space after the colon; with nothing left the line is neither")
    func refReading() async {
        await expectHead("ref:refs/heads/main\n", .branch("main"))
        await expectHead("ref:\trefs/heads/tab \t\n", .branch("tab"))
        await expectHead("ref:   refs/remotes/origin/x   \n", .branch("refs/remotes/origin/x"))
        await expectHead("ref:\n", .unknown)
        await expectHead("ref: \n", .unknown)
        await expectHead("ref:", .unknown)
        await expectHead("ref: \t \n", .unknown)
        await expectHead("ref:\nrefs/heads/main\n", .unknown)
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: a hexadecimal digit is 0 to 9, a to f or A to F, and a commit's 7 digits are given as the file writes them")
    func hexadecimalCase() async {
        await expectHead("1A2B3C4D5E6F708192A3B4C5D6E7F8091A2B3C4D\n", .detached("1A2B3C4"))
        await expectHead("1a2B3c4D5e6F708192a3B4c5D6e7F8091a2B3c4D", .detached("1a2B3c4"))
        await expectHead(String(repeating: "Ab", count: 32), .detached("AbAbAbA"))
        await expectHead("1A2B3C4D5E6F708192A3B4C5D6E7F8091A2B3C4G", .unknown)
        await expectHead("1A2B3C4D5E6F708192A3B4C5D6E7F8091A2B3C4", .unknown)
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: example: ref:refs/heads/main gives the branch main; ref: or ref: and nothing more is unknown; 40 upper-case digits give the commit 1A2B3C4")
    func exampleNoSpaceAndUpperCase() async {
        await expectHead("ref:refs/heads/main", .branch("main"))
        await expectHead("ref:", .unknown)
        await expectHead("ref: ", .unknown)
        await expectHead("1A2B3C4D5E6F708192A3B4C5D6E7F8091A2B3C4D", .detached("1A2B3C4"))
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: example: the branch main, the branch fix and the commit git rev-parse --short=7 prints; a new repository with no commit has the branch main")
    func exampleWithGit() async throws {
        let r = try ExampleRepository()
        let tidy = try r.box.shortCommit(in: "P/.claude/worktrees/tidy-1a2b")
        #expect(tidy.count == 7, "instrument fault: expected git to print 7 digits, got \(tidy.debugDescription)")
        let list = await worktrees(r.p)
        let heads = Dictionary(uniqueKeysWithValues: list.map { (canonicalPath($0.folder.path), $0.head) })
        #expect(heads[canonicalPath(r.p.path)] == .branch("main"), "clause 9.2: expected /P to have the branch main, got \(String(describing: heads[canonicalPath(r.p.path)]))")
        #expect(heads[canonicalPath(r.fix.path)] == .branch("fix"), "clause 9.2: expected /P-fix to have the branch fix, got \(String(describing: heads[canonicalPath(r.fix.path)]))")
        #expect(heads[canonicalPath(r.tidy.path)] == .detached(tidy), "clause 9.2: expected the worktree tidy-1a2b to have the commit \(tidy), got \(String(describing: heads[canonicalPath(r.tidy.path)]))")
        let box = Sandbox()
        box.folder("N")
        try box.git(["init", "-q", "-b", "main"], in: "N")
        let fresh = await worktrees(box.url("N"))
        #expect(fresh.map(\.head) == [.branch("main")], "clause 9.2: expected a repository with no commit to have the branch main, got \(fresh.map(\.head))")
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: the head is read from the first line, without the white space at its ends")
    func firstLineTrimmed() async {
        await expectHead("  ref: refs/heads/spaced \t\r\n", .branch("spaced"))
        await expectHead("\t" + Self.commit + "  \r\n", .detached("1a2b3c4"))
        await expectHead("ref: refs/heads/first\nref: refs/heads/second\n", .branch("first"))
        await expectHead(Self.commit + "\nhello\n", .detached("1a2b3c4"))
        await expectHead("\n" + Self.commit + "\n", .unknown)
        await expectHead("hello\nref: refs/heads/second\n", .unknown)
        await expectHead(" \n", .unknown)
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: a commit is 40 or 64 hexadecimal digits: every other length is unknown")
    func commitLengthLimits() async {
        var rng = seededGenerator(92)
        let seed = rng.seed
        let digits = Array("0123456789abcdefABCDEF")
        for length in 0...70 {
            let text = String((0..<length).map { _ in rng.pick(digits) })
            let expected: EvidenceWorktreeHead = length == 40 || length == 64 ? .detached(String(text.prefix(7))) : .unknown
            let actual = await headOfMain(text + "\n")
            #expect(actual == expected, "clause 9.2: seed \(seed): \(length) hexadecimal digits \(text.debugDescription): expected \(expected), got \(String(describing: actual))")
        }
        let sha256 = String(repeating: "f0", count: 32)
        await expectHead(sha256, .detached("f0f0f0f"))
        let notHex = String(Self.commit.dropLast()) + "g"
        await expectHead(notHex, .unknown)
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: a linked worktree's head is read from its own HEAD in worktrees/<name>, and unknown without one")
    func linkedHeadIsItsOwn() async {
        let box = Sandbox()
        box.skeleton("R", head: "ref: refs/heads/main\n")
        box.entry(repository: "R/.git", "a", gitdir: box.path("A/.git") + "\n", head: "ref: refs/heads/side\n")
        box.linkedCheckout("A", repository: "R/.git", entry: "a")
        box.entry(repository: "R/.git", "b", gitdir: box.path("B/.git") + "\n", head: Self.commit + "\n")
        box.linkedCheckout("B", repository: "R/.git", entry: "b")
        box.entry(repository: "R/.git", "c", gitdir: box.path("C/.git") + "\n", head: nil)
        box.linkedCheckout("C", repository: "R/.git", entry: "c")
        box.write("A/HEAD", "ref: refs/heads/not-this\n")
        let list = await worktrees(box.url("R"))
        let heads = list.map { ($0.folder.lastPathComponent, $0.head) }
        let expected: [(String, EvidenceWorktreeHead)] = [("R", .branch("main")), ("A", .branch("side")), ("B", .detached("1a2b3c4")), ("C", .unknown)]
        #expect(heads.map(\.0) == expected.map(\.0) && heads.map(\.1) == expected.map(\.1), "clause 9.2: expected \(expected), got \(heads)")
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: must not read the commit a branch names, or say whether the branch exists")
    func mustNotReadTheBranch() async throws {
        let box = Sandbox()
        box.skeleton("R", head: "ref: refs/heads/ghost\n")
        let ghost = await worktrees(box.url("R"))
        #expect(ghost.map(\.head) == [.branch("ghost")], "clause 9.2: expected the branch ghost to be named though no such branch exists, got \(ghost.map(\.head))")
        box.write("R/.git/refs/heads/ghost", "not a commit\n")
        box.write("R/.git/packed-refs", "garbage \u{0} line\n^broken\n")
        let broken = await worktrees(box.url("R"))
        #expect(broken.map(\.head) == [.branch("ghost")], "clause 9.2: expected the branch ghost to be named though its ref and packed-refs hold garbage, got \(broken.map(\.head))")
        box.write("R/.git/HEAD", Self.commit + "\n")
        let detached = await worktrees(box.url("R"))
        #expect(detached.map(\.head) == [.detached("1a2b3c4")], "clause 9.2: expected the commit 1a2b3c4 though no object of that name exists, got \(detached.map(\.head))")
        let git = Sandbox()
        try git.repository("G")
        try git.git(["branch", "other"], in: "G")
        try git.git(["symbolic-ref", "HEAD", "refs/heads/not-yet-born"], in: "G")
        #expect(await worktrees(git.url("G")).map(\.head) == [.branch("not-yet-born")], "clause 9.2: expected an unborn branch to be named in a real repository")
    }

    // clear-clause: evidence#9.2
    @Test("evidence#9.2: property: for generated HEAD lines the head is the branch, the commit's first 7 digits or unknown, as the clause says")
    func propertyHeads() async {
        var rng = seededGenerator(920)
        let seed = rng.seed
        let nameCharacters = Array("abcdefghijklmnopqrstuvwxyz0123456789-_./")
        let digits = Array("0123456789abcdefABCDEF")
        let spaces = ["", " ", "\t", "  ", "\r"]
        for iteration in 0..<150 {
            var line: String
            var expected: EvidenceWorktreeHead
            switch rng.int(0...4) {
            case 0, 1:
                let name = String((0..<rng.int(1...12)).map { _ in rng.pick(nameCharacters) })
                let prefix = rng.pick(["refs/heads/", "refs/heads/", "refs/remotes/origin/", "refs/tags/", ""])
                line = "ref:" + rng.pick([" ", " ", "", "  ", "\t"]) + prefix + name
                expected = .branch(prefix == "refs/heads/" ? name : prefix + name)
            case 2:
                let size = rng.pick([40, 64, 40, 64, 39, 41, 63, 65, 7, 0])
                let text = String((0..<size).map { _ in rng.pick(digits) })
                line = text
                expected = size == 40 || size == 64 ? .detached(String(text.prefix(7))) : .unknown
            case 3:
                line = rng.pick(["hello", "refs/heads/main", "HEAD", "0x1a2b", "ref:", "ref: ", "ref:\t "])
                expected = .unknown
            default:
                line = ""
                expected = .unknown
            }
            let text = rng.pick(spaces) + line + rng.pick(spaces) + rng.pick(["", "\n", "\r\n", "\nmore\n"])
            let actual = await headOfMain(text)
            #expect(actual == expected, "clause 9.2: seed \(seed), iteration \(iteration), HEAD \(text.debugDescription): expected \(expected), got \(String(describing: actual))")
        }
    }
}

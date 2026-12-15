import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 9 over generated repositories, and fuzzing of git's own files: random input never crashes the reader nor
/// breaks a clause.
@Suite("evidence#9 generated")
struct WorktreeFuzzTests {
    static let headTexts: [String?] = [
        "ref: refs/heads/main\n", "ref: refs/heads/claude/tidy-1a2b\n", "ref: refs/remotes/origin/main", "  ref: refs/heads/sp  \r\n",
        "1a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d\n", String(repeating: "ab", count: 32) + "\n", "hello\n", "", "ref: refs/heads/a\nmore\n",
        "\n1a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d\n", nil,
        "ref:refs/heads/nospace\n", "ref:\n", "ref: \n", "ref:\t refs/heads/tab\t\n", "1A2B3C4D5E6F708192A3B4C5D6E7F8091A2B3C4D\n",
    ]
    static let names = ["tidy", "Zeta", "a-b", "a.b", "a_b", "B", "x y", "9", "10", "claude"]

    struct Generated {
        let box = Sandbox()
        var main: URL { box.url("R") }
        var asked: URL
        /// Every file written inside the repository's folder and the checkouts, for the fuzz to damage.
        var files: [String] = []
        var description: String
        init() { asked = box.url("R"); description = "" }
    }

    /// A repository by hand with up to five linked worktrees, in different places, some missing, some written twice, some
    /// without a `gitdir` file, with all kinds of `HEAD` and of `clear/rules.md`; and a folder asked about.
    /// With `forceMissing`, the first linked worktree is missing and the folder asked about is the main checkout, so that the list
    /// holds a missing checkout whatever the draws.
    static func generate(_ rng: inout SplitMix64, forceMissing: Bool = false) -> Generated {
        var g = Generated()
        let box = g.box
        box.skeleton("R", head: rng.pick(headTexts))
        g.files = ["R/.git/HEAD"]
        func rules(in folder: String) {
            switch rng.int(0...3) {
            case 0: box.write(folder + "/clear/rules.md", "# Rules\n"); g.files.append(folder + "/clear/rules.md")
            case 1: box.folder(folder + "/clear/rules.md")
            default: break
            }
        }
        rules(in: "R")
        var askable: [String] = []
        var notes: [String] = []
        for i in 0..<(forceMissing ? rng.int(1...5) : rng.int(0...5)) {
            let name = "\(rng.pick(names))\(i)"
            let place = rng.pick(["R-\(name)", "R/.claude/worktrees/\(name)", "other dir/\(name)"])
            let kind = forceMissing && i == 0 ? "missing" : rng.pick(["normal", "normal", "normal", "missing", "no-gitdir", "twice", "empty-gitdir", "names-main"])
            notes.append("\(place) (\(kind))")
            let entry = "e\(i)"
            let marker = box.path(place + "/.git")
            let head = rng.pick(headTexts)
            let absolute = rng.chance(60)
            let gitdir: String? = kind == "no-gitdir" ? nil
                : kind == "empty-gitdir" ? rng.pick(["", "\n", "  \n", "\nsecond line\n"])
                : kind == "names-main" ? box.path("R/.git") + "\n"
                : (absolute ? marker : relativePath(from: box.path("R/.git/worktrees/\(entry)"), to: marker)) + rng.pick(["\n", "", "  \r\n", "\nsecond line\n"])
            box.entry(repository: "R/.git", entry, gitdir: gitdir, head: head)
            g.files.append("R/.git/worktrees/\(entry)/HEAD")
            g.files.append("R/.git/worktrees/\(entry)/gitdir")
            if kind != "missing" && kind != "no-gitdir" && kind != "empty-gitdir" && kind != "names-main" {
                box.linkedCheckout(place, repository: "R/.git", entry: entry, relative: rng.chance(40))
                g.files.append(place + "/.git")
                rules(in: place)
            }
            if kind == "twice" {
                box.entry(repository: "R/.git", "dup\(i)", gitdir: box.path("R/../" + (place.hasPrefix("R/") ? place : "R-dummy/../" + place) + "/./.git") + "\n", head: rng.pick(headTexts))
            } else if kind == "normal" {
                askable.append(place)
            }
        }
        if rng.chance(20) { box.write("R/.git/worktrees/.DS_Store", "x") }
        box.folder("R/docs")
        box.folder("plain")
        switch forceMissing ? 0 : rng.int(0...4) {
        case 1 where !askable.isEmpty:
            let place = rng.pick(askable)
            g.asked = box.url(place)
            notes.append("asked about \(place)")
        case 2: g.asked = box.url("R/docs"); notes.append("asked about R/docs")
        case 3: g.asked = box.url("plain"); notes.append("asked about plain")
        default: notes.append("asked about R")
        }
        g.description = notes.joined(separator: ", ")
        return g
    }

    func entries(_ list: [EvidenceWorktree]) -> [WorktreeOracle.Entry] {
        list.map { WorktreeOracle.Entry(path: canonicalPath($0.folder.path), isMain: $0.isMain, isAskedAbout: $0.isAskedAbout, isMissing: $0.isMissing, isCLEARProject: $0.isCLEARProject, head: $0.head) }
    }

    // clear-clause: evidence#9.1, evidence#9.2, evidence#9.3
    @Test("evidence#9.1: property: for generated repositories the list, each checkout's flags, head and CLEAR project agree with a reference worked out from the clauses")
    func propertyAgreesWithOracle() async {
        var rng = seededGenerator(9100)
        let seed = rng.seed
        var lists = 0, empties = 0, missing = 0, projects = 0
        for iteration in 0..<150 {
            let g = Self.generate(&rng, forceMissing: iteration % 3 == 0)
            let expected = WorktreeOracle.list(asking: g.asked.path).map { entry -> WorktreeOracle.Entry in
                var entry = entry
                entry.path = canonicalPath(entry.path)
                return entry
            }
            let actual = entries(await worktrees(g.asked))
            if expected.isEmpty { empties += 1 } else { lists += 1 }
            missing += expected.filter(\.isMissing).count
            projects += expected.filter(\.isCLEARProject).count
            #expect(actual == expected, "clauses 9.1 to 9.3: seed \(seed), iteration \(iteration), \(g.description): expected \(expected), got \(actual)")
        }
        #expect(lists >= 50 && empties >= 10 && missing >= 10 && projects >= 10, "instrument fault: seed \(seed): expected the generator to make lists, empty answers, missing checkouts and CLEAR projects, got \(lists), \(empties), \(missing), \(projects)")
    }

    // clear-clause: evidence#9.1, evidence#9.2, evidence#9.3
    @Test("evidence#9.1: fuzz: damaged git files never crash the reader, and the list still has the main checkout first, each folder once, linked worktrees in byte order and consistent flags")
    func fuzzGitFiles() async {
        var rng = seededGenerator(9101)
        let seed = rng.seed
        let printable = Array(" \t\r\n/.:-_abcdef0123456789refs/heads/gitdir".utf8)
        var damaged = 0
        for iteration in 0..<200 {
            let g = Self.generate(&rng)
            for _ in 0..<rng.int(1...3) where !g.files.isEmpty {
                let file = rng.pick(g.files)
                let url = g.box.url(file)
                guard FileManager.default.fileExists(atPath: url.path) else { continue }
                var bytes = Array((try? Data(contentsOf: url)) ?? Data())
                switch rng.int(0...5) {
                case 0: bytes = rng.bytes(rng.int(0...80))
                case 1: bytes = []
                case 2 where !bytes.isEmpty: bytes = Array(bytes.prefix(rng.int(0...(bytes.count - 1))))
                case 3 where !bytes.isEmpty: bytes[rng.int(0...(bytes.count - 1))] = rng.pick(printable)
                case 4: bytes.insert(rng.pick(printable), at: rng.int(0...bytes.count))
                default: bytes = (0..<rng.int(0...60)).map { _ in rng.pick(printable) }
                }
                try? Data(bytes).write(to: url)
                damaged += 1
            }
            let list = await worktrees(g.asked)
            let context = "seed \(seed), iteration \(iteration), \(g.description)"
            let paths = list.map { canonicalPath($0.folder.path) }
            #expect(Set(paths).count == paths.count, "clause 9.1: \(context): expected no folder twice, got \(paths)")
            #expect(list.filter(\.isMain).count <= 1 && (list.first(where: \.isMain).map { $0.folder == list[0].folder } ?? true), "clause 9.1: \(context): expected at most one main checkout, listed first, got \(describe(list.map(Brief.init)))")
            let linked = list.filter { !$0.isMain }.map { $0.folder.path }
            #expect(linked == linked.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }, "clause 9.1: \(context): expected the linked worktrees in the order of their paths' UTF-8 bytes, got \(linked)")
            #expect(list.filter(\.isAskedAbout).count <= 1, "clause 9.1: \(context): expected at most one folder asked about, got \(describe(list.map(Brief.init)))")
            #expect(list.allSatisfy { !$0.isMissing || !$0.isCLEARProject }, "clause 9.3: \(context): expected a missing checkout not to be a CLEAR project, got \(describe(list.map(Brief.init)))")
            #expect(list.allSatisfy { !$0.isMain || !$0.isMissing }, "clause 9.1: \(context): expected the main checkout not to be missing, got \(describe(list.map(Brief.init)))")
            for worktree in list where worktree.folder.path != "/" {
                let parts = worktree.folder.path.split(separator: "/", omittingEmptySubsequences: false)
                #expect(!worktree.folder.path.hasSuffix("/") && !parts.contains(".") && !parts.contains(".."), "clause 9.1: \(context): expected the folder's path with . and .. worked out and no / at its end, got \(worktree.folder.path.debugDescription)")
            }
        }
        #expect(damaged >= 100, "instrument fault: seed \(seed): expected at least 100 files damaged, got \(damaged)")
    }
}

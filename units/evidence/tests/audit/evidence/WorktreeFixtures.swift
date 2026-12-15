import Foundation
import Testing
import EvidenceContract
import Evidence

/// Fixtures for Requirement 9 (the repository's worktrees): folders in a temporary sandbox, made with git or by hand.

/// `path` as the file system names it (`realpath(3)`).
nonisolated func realPathOf(_ path: String) -> String {
    guard let resolved = realpath(path, nil) else { return path }
    defer { free(resolved) }
    return String(cString: resolved)
}

/// One name for the folder at `path` even where links differ: the real path of the deepest folder that exists, then the rest.
nonisolated func canonicalPath(_ path: String) -> String {
    var current = URL(fileURLWithPath: path).standardizedFileURL.path
    var tail: [String] = []
    while current != "/" && !FileManager.default.fileExists(atPath: current) {
        tail.insert((current as NSString).lastPathComponent, at: 0)
        current = (current as NSString).deletingLastPathComponent
    }
    return ([realPathOf(current)] + tail).joined(separator: "/").replacingOccurrences(of: "//", with: "/")
}

/// A temporary folder holding the repositories of one test, removed when the value goes away.
final class Sandbox {
    let root: URL

    init() {
        let base = realPathOf(NSTemporaryDirectory())
        root = URL(fileURLWithPath: base).appendingPathComponent("wt-audit-\(UUID().uuidString)", isDirectory: true)
        try! FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    /// The URL of `relative` in the sandbox (no link resolved, no `/` at its end).
    func url(_ relative: String) -> URL { URL(fileURLWithPath: root.path + "/" + relative) }
    func path(_ relative: String) -> String { root.path + "/" + relative }

    func folder(_ relative: String) {
        try! FileManager.default.createDirectory(at: url(relative), withIntermediateDirectories: true)
    }

    func write(_ relative: String, _ text: String) { write(relative, data: Data(text.utf8)) }

    func write(_ relative: String, data: Data) {
        let file = url(relative)
        try! FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! data.write(to: file)
    }

    func read(_ relative: String) -> String { String(decoding: (try? Data(contentsOf: url(relative))) ?? Data(), as: UTF8.self) }

    @discardableResult
    func git(_ arguments: [String], in relative: String) throws -> String { try Git.run(arguments, in: url(relative)) }

    /// A repository `relative` on the branch `main` with one commit, made with git.
    func repository(_ relative: String = "P", gitDirectory: String? = nil) throws {
        folder(relative)
        try git(["init", "-q", "-b", "main"] + (gitDirectory.map { ["--separate-git-dir", path($0)] } ?? []), in: relative)
        try git(["config", "gc.auto", "0"], in: relative)
        try git(["commit", "-q", "--allow-empty", "-m", "init"], in: relative)
    }

    /// The commit's first 7 digits at the checkout `relative`, as git prints it.
    func shortCommit(in relative: String) throws -> String {
        try git(["rev-parse", "--short=7", "HEAD"], in: relative).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A repository folder made by hand, with no git: `<relative>/.git/` holding `HEAD` (unless nil), `objects` and `refs/heads`.
    func skeleton(_ relative: String, head: String? = "ref: refs/heads/main\n") {
        folder(relative + "/.git/objects")
        folder(relative + "/.git/refs/heads")
        if let head { write(relative + "/.git/HEAD", head) }
    }

    /// `<repository>/worktrees/<entry>`, as git makes it for a linked worktree: `gitdir` (unless nil), `HEAD` (unless nil)
    /// and `commondir`.
    func entry(repository: String, _ entry: String, gitdir: String?, head: String?) {
        let base = "\(repository)/worktrees/\(entry)"
        folder(base)
        if let gitdir { write(base + "/gitdir", gitdir) }
        if let head { write(base + "/HEAD", head) }
        write(base + "/commondir", "../..\n")
    }

    /// A linked worktree's folder `checkout`, whose `.git` file names `<repository>/worktrees/<entry>`.
    func linkedCheckout(_ checkout: String, repository: String, entry: String, relative: Bool = false) {
        folder(checkout)
        let target = path("\(repository)/worktrees/\(entry)")
        write(checkout + "/.git", "gitdir: \(relative ? relativePath(from: path(checkout), to: target) : target)\n")
    }
}

/// `target` as a path relative to the folder `directory` (both absolute).
nonisolated func relativePath(from directory: String, to target: String) -> String {
    let from = directory.split(separator: "/").map(String.init)
    let to = target.split(separator: "/").map(String.init)
    var common = 0
    while common < from.count, common < to.count, from[common] == to[common] { common += 1 }
    return (Array(repeating: "..", count: from.count - common) + to[common...]).joined(separator: "/")
}

/// One listed checkout, with its folder in one form (`canonicalPath`).
struct Brief: Equatable, CustomStringConvertible {
    var path: String
    var isMain: Bool
    var isAskedAbout: Bool
    var isMissing: Bool
    var description: String { "\(path)\(isMain ? " main" : "")\(isAskedAbout ? " asked" : "")\(isMissing ? " missing" : "")" }

    init(_ path: String, main: Bool = false, asked: Bool = false, missing: Bool = false) {
        self.path = canonicalPath(path)
        isMain = main
        isAskedAbout = asked
        isMissing = missing
    }

    init(_ worktree: EvidenceWorktree) {
        self.init(worktree.folder.path, main: worktree.isMain, asked: worktree.isAskedAbout, missing: worktree.isMissing)
    }
}

func worktrees(_ folder: URL) async -> [EvidenceWorktree] { await makeReader().worktrees(of: folder) }

func briefs(_ folder: URL) async -> [Brief] { await worktrees(folder).map(Brief.init) }

/// The repository of 9.1's first Example: `P` on the branch `main` with one commit, after `git worktree add ../P-fix -b fix`
/// and `git worktree add --detach .claude/worktrees/tidy-1a2b`.
struct ExampleRepository {
    let box = Sandbox()
    var p: URL { box.url("P") }
    var fix: URL { box.url("P-fix") }
    var tidy: URL { box.url("P/.claude/worktrees/tidy-1a2b") }

    init() throws {
        try box.repository("P")
        try box.git(["worktree", "add", "-q", "../P-fix", "-b", "fix"], in: "P")
        try box.git(["worktree", "add", "-q", "--detach", ".claude/worktrees/tidy-1a2b"], in: "P")
    }

    /// The three checkouts, `asked` being the folder asked about.
    func three(asked: URL, missing: Set<String> = []) -> [Brief] {
        [p, fix, tidy].map { Brief($0.path, main: $0 == p, asked: $0 == asked, missing: missing.contains($0.path)) }
    }
}

func describe(_ list: [Brief]) -> String { list.map(\.description).joined(separator: "; ") }

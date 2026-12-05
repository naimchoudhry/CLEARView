import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

// Evidence for project-files#7.1 (delta CV-4). The evidence shows that scanning, reading and watching a test folder
// leave it as it was; it can't show that no other path writes (the backward check reads the code for that).

/// A value a detached task hands back, so a hung call is found by polling with a deadline instead of waiting forever.
nonisolated final class Handoff<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Value?
    func put(_ value: Value) { lock.lock(); stored = value; lock.unlock() }
    var value: Value? { lock.lock(); defer { lock.unlock() }; return stored }
}

/// Scans in a task of its own; nil when it gave no answer within `seconds`.
func scanBounded(_ url: URL, seconds: Double = 10) async -> Result<ProjectTree, ProjectFilesError>? {
    let box = Handoff<Result<ProjectTree, ProjectFilesError>>()
    let task = Task.detached { box.put(await scanResult(url)) }
    _ = await poll(for: seconds) { box.value != nil }
    if box.value == nil { task.cancel() }
    return box.value
}

/// Reads in a task of its own; nil when it gave no answer within `seconds`.
func readBounded(_ url: URL, seconds: Double = 10) async -> Result<String, ProjectFilesError>? {
    let box = Handoff<Result<String, ProjectFilesError>>()
    let task = Task.detached { box.put(await readResult(url)) }
    _ = await poll(for: seconds) { box.value != nil }
    if box.value == nil { task.cancel() }
    return box.value
}

/// Watches every URL for 1 second (iterating the sequence in a task of its own), then cancels the tasks. All at once
/// when `together`, else one after the other. Returns the URLs whose sequence had not ended 2 seconds after cancelling.
func watchOneSecond(_ urls: [URL], together: Bool) async -> [String] {
    var stuck: [String] = []
    func run(_ batch: [URL]) async {
        var watches: [Watch] = []
        for url in batch {
            if let watch = await Watch.start(url, settle: 0) { watches.append(watch) } else { stuck.append("\(url.path): changes(of:) did not return") }
        }
        await pause(1)
        for watch in watches { watch.cancel() }
        for watch in watches where await !poll(for: 2, until: { watch.log.ended }) { stuck.append("\(watch.url.path): sequence did not end after cancelling") }
    }
    if together { await run(urls) } else { for url in urls { await run([url]) } }
    return stuck
}

func listedFiles(_ items: [ProjectItem]) -> [ProjectFile] {
    var out: [ProjectFile] = []
    for item in items {
        switch item {
        case .file(let file): out.append(file)
        case .folder(let folder): out += listedFiles(folder.items)
        }
    }
    return out
}

/// Opens `url` the way the Example says: scan it, read each listed file, watch each for 1 second. Also reads and watches
/// `extra` paths (a missing file, a folder). Returns what went wrong with the instruments (a call that never answered).
@discardableResult
func openScanReadWatch(_ url: URL, extra: [URL] = [], together: Bool, scanned: (ProjectTree?) -> Void = { _ in }) async -> [String] {
    var problems: [String] = []
    guard let result = await scanBounded(url) else { return ["scan of \(url.path) gave no answer within 10 s"] }
    let tree = result.success
    scanned(tree)
    var targets = tree.map { listedFiles($0.items).map(\.url) } ?? []
    for target in targets + extra {
        guard let read = await readBounded(target) else { problems.append("read of \(target.path) gave no answer within 10 s"); continue }
        _ = read
    }
    targets += extra
    problems += await watchOneSecond(targets, together: together)
    return problems
}

@Suite("project-files#7: reading only", .timeLimit(.minutes(1)))
struct ReadOnlyTests {

    // clear-clause: project-files#7.1
    @Test("project-files#7.1: example, scanning /tmp/P, reading each listed file and watching each for 1 second leaves P as it was")
    func example71() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["README.md", "docs/guide.md", ".kiro/steering/product.md", "notes.txt", "App.xcodeproj/", "Package.swift"],
                         contents: ["README.md": "# Read me\n", "docs/guide.md": "# Guide\n\ntext\n", ".kiro/steering/product.md": "# Product\n",
                                    "notes.txt": "plain notes\n", "Package.swift": "// swift-tools-version: 6.0\nimport PackageDescription\nlet package = Package(name: \"P\")\n"])
        let before = TreeSnapshot(of: sandbox.root)
        #expect(before.count == 10, "instrument fault: expected the snapshot to hold 10 items (P, 3 files, 2 folders and files beside them), got \(before.count)")

        var tree: ProjectTree?
        let problems = await openScanReadWatch(sandbox.root, together: false) { tree = $0 }
        let scanned = try #require(tree, "clause 7.1: expected the scan of /tmp/P to give a tree, so the example can run; got none")
        let files = listedFiles(scanned.items).map(\.relativePath)
        #expect(Set(files) == ["README.md", "docs/guide.md", ".kiro/steering/product.md"],
                "clause 7.1: expected the listed files README.md, docs/guide.md and .kiro/steering/product.md to be read and watched, got \(files)")
        #expect(problems.isEmpty, "clause 7.1: expected every call to answer and every watch to end, got \(problems)")

        let after = TreeSnapshot(of: sandbox.root)
        let differences = after.differences(from: before)
        #expect(differences.isEmpty, "clause 7.1: expected /tmp/P to hold the same items with the same size, contents, modification date and permissions, got \(differences)")
    }

    // clear-clause: project-files#7.1
    @Test("project-files#7.1: must not create, change, move or delete a file or folder, or change its permissions, whether a folder or a single file is opened")
    func mustNotChangeAnything() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.makeOutside()
        let bad: [UInt8] = [0x23, 0x20, 0x41, 0xFF, 0xFF, 0x42, 0x0A, 0xE2, 0x9C]
        try sandbox.make([
            "README.md", "notes.txt", "Package.swift", "package.json", "empty.md",
            "docs/guide.md", "docs/img/a.png", "specs/my spec/requirements.md", "empty/",
            ".hidden.md", ".kiro/steering/product.md", ".github/PULL_REQUEST_TEMPLATE.md", "a/.cache/b.md",
            ".git/notes.md", ".git/HEAD", "a/.git/c.md", "a/c.md",
            "Tool.app/Contents/README.md", "Kit.bundle/notes.md", "App.xcodeproj/notes.md", "Media.xcassets/notes.md",
            "x.md/a.md",
            "link.md → docs/guide.md", "dirlink → docs", "loop → .", "out → \(sandbox.outside.path)",
            "locked/y.md", "locked.md",
        ], contents: ["Package.swift": "let package = Package(name: \"P\")\n", "package.json": "{\"name\": \"p\"}\n", "empty.md": "",
                      "notes.txt": "plain\n", ".git/HEAD": "ref: refs/heads/main\n"])
        try sandbox.writeBytes("bad.md", bad)
        // Distinct, old modification dates make any touch visible even where the clock hasn't ticked.
        let fm = FileManager.default
        let old = Date(timeIntervalSince1970: 1_600_000_000)
        for rel in ["README.md", "docs/guide.md", ".hidden.md", "bad.md", "empty.md", "locked.md", "a/c.md"] {
            try fm.setAttributes([.modificationDate: old], ofItemAtPath: sandbox.path(rel))
        }
        try fm.setAttributes([.posixPermissions: 0o640], ofItemAtPath: sandbox.path("README.md"))
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: sandbox.path("docs"))
        try sandbox.lock("locked.md")
        try sandbox.lock("locked")

        let before = TreeSnapshot(of: sandbox.parent)
        #expect(before.count > 40, "instrument fault: expected the snapshot to hold more than 40 items, got \(before.count)")

        // As a folder: the folder itself, and the folder-like things inside it opened on their own (3.5).
        var problems = await openScanReadWatch(sandbox.root, extra: [sandbox.url("missing.md"), sandbox.url("docs"), sandbox.url("x.md")], together: true)
        let afterFolder = TreeSnapshot(of: sandbox.parent)
        let folderDifferences = afterFolder.differences(from: before)
        #expect(folderDifferences.isEmpty, "clause 7.1: expected nothing to change when the folder is opened, got \(folderDifferences)")
        for inner in [".git", ".kiro", "Tool.app", "x.md", "dirlink", "locked", "empty", "a"] {
            problems += await openScanReadWatch(sandbox.url(inner), together: true)
        }
        let afterInner = TreeSnapshot(of: sandbox.parent)
        let innerDifferences = afterInner.differences(from: before)
        #expect(innerDifferences.isEmpty, "clause 7.1: expected nothing to change when folders inside it are opened, got \(innerDifferences)")

        // As a single Markdown file: a plain one, a hidden one, one inside a hidden folder, a link, a locked one, a
        // damaged one, an empty one, one that is a folder, and one that doesn't exist.
        for file in ["README.md", ".hidden.md", ".kiro/steering/product.md", "docs/guide.md", "link.md", "locked.md", "bad.md", "empty.md", "x.md", "missing.md", "notes.txt"] {
            problems += await openScanReadWatch(sandbox.url(file), together: false)
        }
        let afterFiles = TreeSnapshot(of: sandbox.parent)
        let fileDifferences = afterFiles.differences(from: before)
        #expect(fileDifferences.isEmpty, "clause 7.1: expected nothing to change when single Markdown files are opened, got \(fileDifferences)")
        #expect(problems.isEmpty, "clause 7.1: expected every call to answer within its deadline and every watch to end, got \(problems)")
    }
}

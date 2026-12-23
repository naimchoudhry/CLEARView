import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

/// Adds a CLEAR folder to a generated tree, with hidden files and hidden folders inside it: every file there but a
/// hidden one, or one that isn't Markdown below a hidden folder, is listed (2.13).
private func clearTrees(seed: UInt64, count: Int = 120, check: (GeneratedCase) -> [String]) async -> [String] {
    var generator = TreeGenerator(seed: seed)
    var failures: [String] = []
    for index in 0..<count {
        var top = generator.tree()
        let inside = TreeGenerator.adding(
            [.other(".DS_Store"), .other(".env"), .other("VERSION"), .folder("bin", [.other("clear")]),
             .markdown(".notes.md"),
             .folder(".cache", [.other("x.yaml"), .markdown("y.md"), .folder("deep", [.other("z.json"), .markdown("w.md")])])],
            to: generator.level(depth: 1))
        top = TreeGenerator.adding([.folder("clear", inside)], to: top)
        top = TreeGenerator.adding([.folder("decoy", [.folder("clear", [.other("x.yaml"), .markdown("y.md")])])], to: top)
        do {
            let sandbox = try Sandbox(name: "Clear\(index)")
            defer { sandbox.cleanup() }
            try sandbox.build(top)
            let result = await scanResult(sandbox.root)
            guard let tree = result.success else {
                failures.append("case \(index): scan failed with \(result)")
                continue
            }
            let c = GeneratedCase(index: index, nodes: top, sandbox: sandbox, tree: tree, expected: ListingOracle.expected(top))
            failures += check(c).map { "case \(index): \($0)" }
        } catch {
            failures.append("case \(index): instrument fault, could not build the folder: \(error)")
        }
    }
    return failures
}

private func folderPaths(_ items: [Expected]) -> Set<String> {
    var out = Set<String>()
    for item in items { if case .folder(_, let p, let sub) = item { out.insert(p); out.formUnion(folderPaths(sub)) } }
    return out
}

private func listedFolderPaths(_ items: [ProjectItem]) -> Set<String> {
    var out = Set<String>()
    for item in items { if case .folder(let d) = item { out.insert(d.relativePath); out.formUnion(listedFolderPaths(d.items)) } }
    return out
}

private func listedFilePaths(_ items: [ProjectItem]) -> Set<String> {
    var out = Set<String>()
    for item in items {
        switch item {
        case .file(let f): out.insert(f.relativePath)
        case .folder(let d): out.formUnion(listedFilePaths(d.items))
        }
    }
    return out
}

@Suite("project-files#2.13: the CLEAR folder", .timeLimit(.minutes(1)))
struct ClearFolderTests {

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: example, the CLEAR folder's files, not .DS_Store and not other folders named clear")
    func exampleClearFolder() async throws {
        try await expectListing(
            ["clear/rules.md", "clear/VERSION", "clear/models.yaml", "clear/bin/clear", "clear/.DS_Store", "specs/clear/x.yaml", "docs/clear/y.json"],
            lists: ["clear", "clear/models.yaml", "clear/rules.md", "clear/VERSION", "clear/bin", "clear/bin/clear"],
            clause: "2.13")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: example, a folder named CLEAR in another letter case lists no other files")
    func exampleOtherCase() async throws {
        try await expectListing(["CLEAR/VERSION", "a.md"], lists: ["a.md"], clause: "2.13")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: every file at any depth of the CLEAR folder is listed, whatever its name ends in, with its path and URL")
    func everyFileAtAnyDepth() async throws {
        try await expectListing(
            ["clear/a.py", "clear/b", "clear/c.png", "clear/d.sh", "clear/roles/deep/er/e.txt", "clear/roles/f.md"],
            lists: ["clear", "clear/a.py", "clear/b", "clear/c.png", "clear/d.sh", "clear/roles", "clear/roles/f.md", "clear/roles/deep",
                    "clear/roles/deep/er", "clear/roles/deep/er/e.txt"],
            clause: "2.13")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: must not list another file from anywhere but the folder clear directly inside the scanned folder")
    func mustNotListOutsideClear() async throws {
        try await expectListing(
            ["VERSION", "clear.yaml", "clears/a.yaml", "clear.d/b.yaml", "xclear/c.yaml", "a/clear/d.yaml", "a/clear/bin/clear",
             "bin/clear", "keep.md", "clear/ok.yaml"],
            lists: ["keep.md", "clear", "clear/ok.yaml"], clause: "2.13")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: must not treat a scanned folder that is itself named clear as the CLEAR folder")
    func scannedFolderNamedClear() async throws {
        let sandbox = try Sandbox(name: "clear")
        defer { sandbox.cleanup() }
        try sandbox.make(["VERSION", "bin/clear", "a.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.13")
        let actual = flatten(tree.items)
        #expect(actual == ["a.md"], "clause 2.13: expected [\"a.md\"], got \(actual)")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: must not list a file that is itself named clear at the top of the folder")
    func fileNamedClear() async throws {
        try await expectListing(["clear", "a.md"], lists: ["a.md"], clause: "2.13")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: must not list a file of the CLEAR folder whose name starts with a dot and isn't a Markdown file")
    func mustNotListHidden() async throws {
        try await expectListing(
            ["clear/.DS_Store", "clear/.env", "clear/bin/.DS_Store", "clear/roles/.x.yaml", "clear/a.yaml"],
            lists: ["clear", "clear/a.yaml"], clause: "2.13")
    }

    // clear-clause: project-files#2.13, project-files#2.5
    @Test("project-files#2.13: a link inside the CLEAR folder is left out, as is what a package inside it holds")
    func linksAndPackagesInClear() async throws {
        try await expectListing(
            ["clear/a.yaml", "clear/link → clear/a.yaml", "clear/Tool.app/Contents/x.yaml"],
            lists: ["clear", "clear/a.yaml"], clause: "2.13")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: property: the listed files are those the oracle expects, on 120 generated trees with a CLEAR folder")
    func propertyClearFiles() async {
        let seed = AuditSeed.current()
        let failures = await clearTrees(seed: seed) { c in
            let expected = Set(ListingOracle.filePaths(c.expected))
            let actual = listedFilePaths(c.tree.items)
            var problems = structureProblems(c.tree)
            if actual != expected { problems.append("listed files differ: \(actual.symmetricDifference(expected).sorted())") }
            return problems
        }
        #expect(failures.isEmpty, "clause 2.13 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#2.14
    @Test("project-files#2.14: clear/bin is listed for clear/bin/clear")
    func binListedForScript() async throws {
        try await expectListing(["clear/bin/clear"], lists: ["clear", "clear/bin", "clear/bin/clear"], clause: "2.14")
    }

    // clear-clause: project-files#2.14
    @Test("project-files#2.14: example, a CLEAR folder holding only .DS_Store and an empty folder lists nothing")
    func exampleNothingListed() async throws {
        try await expectListing(["clear/.DS_Store", "clear/sandbox/"], lists: [], clause: "2.14")
    }

    // clear-clause: project-files#2.14
    @Test("project-files#2.14: property: the listed folders are those holding a listed file, on 120 generated trees with a CLEAR folder")
    func propertyClearFolders() async {
        let seed = AuditSeed.current()
        let failures = await clearTrees(seed: seed) { c in
            let diff = folderPaths(c.expected).symmetricDifference(listedFolderPaths(c.tree.items))
            return diff.isEmpty ? [] : ["folders differ: \(diff.sorted())"]
        }
        #expect(failures.isEmpty, "clause 2.14 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#2.15
    @Test("project-files#2.15: example, the CLEAR folder's files sort among its Markdown files")
    func exampleClearOrder() async throws {
        try await expectListing(
            ["clear/VERSION", "clear/todo.json", "clear/rules.md", "clear/dependencies.yaml"],
            lists: ["clear", "clear/dependencies.yaml", "clear/rules.md", "clear/todo.json", "clear/VERSION"], clause: "2.15")
    }

    // clear-clause: project-files#2.15
    @Test("project-files#2.15: property: the order agrees with the oracle on 120 generated trees with a CLEAR folder")
    func propertyClearOrder() async {
        let seed = AuditSeed.current()
        let failures = await clearTrees(seed: seed) { c in
            let actual = toExpected(c.tree.items)
            if actual == c.expected { return [] }
            return ["expected \(ListingOracle.flatten(c.expected)), got \(ListingOracle.flatten(actual))"]
        }
        #expect(failures.isEmpty, "clause 2.15 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: example, hidden Markdown files are listed and other files in a hidden folder of the CLEAR folder aren't")
    func exampleHiddenFolder() async throws {
        try await expectListing(
            ["clear/.notes.md", "clear/.cache/x.yaml", "clear/.cache/y.md"],
            lists: ["clear", "clear/.notes.md", "clear/.cache", "clear/.cache/y.md"], clause: "2.13")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: must not list a file that isn't Markdown at any depth below a hidden folder of the CLEAR folder")
    func mustNotListBelowHiddenFolder() async throws {
        try await expectListing(
            ["clear/.cache/a/b/x.yaml", "clear/roles/.old/deep/y", "clear/.git/config", "clear/roles/z.yaml"],
            lists: ["clear", "clear/roles", "clear/roles/z.yaml"], clause: "2.13")
    }

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: the first file is the first Markdown file, not another file of the CLEAR folder listed before it")
    func firstFileSkipsOtherFiles() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["clear/dependencies.yaml", "clear/rules.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.16")
        #expect(tree.firstFile?.relativePath == "clear/rules.md", "clause 2.16: expected clear/rules.md, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: example, clear/rules.md before clear/VERSION")
    func exampleRulesBeforeVersion() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["clear/VERSION", "clear/rules.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.16")
        #expect(tree.firstFile?.relativePath == "clear/rules.md", "clause 2.16: expected clear/rules.md, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: example, docs/a.md is first though clear/models.yaml is listed before it")
    func exampleDocsAfterModels() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["clear/models.yaml", "docs/a.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.16")
        #expect(tree.firstFile?.relativePath == "docs/a.md", "clause 2.16: expected docs/a.md, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // clear-clause: project-files#2.16, project-files#2.17
    @Test("project-files#2.16: example, a folder holding only clear/VERSION lists it and has no first file")
    func exampleOnlyVersion() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["clear/VERSION"])
        let tree = try await scanOK(sandbox.root, clause: "2.16")
        #expect(flatten(tree.items) == ["clear", "clear/VERSION"], "clause 2.16: expected [clear, clear/VERSION], got \(flatten(tree.items))")
        #expect(tree.firstFile == nil, "clause 2.16: expected no first file, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // clear-clause: project-files#2.17
    @Test("project-files#2.17: example, notes.txt and clear/.DS_Store give no items and no first file")
    func exampleNothingListedTree() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["notes.txt", "clear/.DS_Store"])
        let tree = try await scanOK(sandbox.root, clause: "2.17")
        #expect(tree.items.isEmpty, "clause 2.17: expected no items, got \(flatten(tree.items))")
        #expect(tree.firstFile == nil, "clause 2.17: expected no first file, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: property: the first file is the first Markdown file in list order, on 120 generated trees with a CLEAR folder")
    func propertyClearFirstFile() async {
        let seed = AuditSeed.current()
        let failures = await clearTrees(seed: seed) { c in
            let expected = ListingOracle.firstFile(c.expected)
            let actual = c.tree.firstFile?.relativePath
            return actual == expected ? [] : ["expected first file \(String(describing: expected)), got \(String(describing: actual))"]
        }
        #expect(failures.isEmpty, "clause 2.16 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }
}

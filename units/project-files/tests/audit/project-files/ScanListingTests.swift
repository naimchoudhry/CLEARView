import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#2: scanning a folder", .timeLimit(.minutes(1)))
struct ScanListingTests {

    // MARK: 2.13 Markdown files at any depth, and the CLEAR folder's files (see ClearFolderTests)

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: lists every Markdown file at any depth, inside the folders that lead to it")
    func listsEveryMarkdownFile() async throws {
        try await expectListing(
            ["top.md", "a/b/c/d/deep.markdown", "a/mid.MD", "a/b/side.Markdown"],
            lists: ["top.md", "a", "a/mid.MD", "a/b", "a/b/side.Markdown", "a/b/c", "a/b/c/d", "a/b/c/d/deep.markdown"],
            clause: "2.13")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: must not list a file that isn't a Markdown file outside the CLEAR folder, or a file anywhere but inside its own folder")
    func doesNotListOtherFiles() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a.md", "b.mdx", "c.txt", "d", "e.md.txt", "docs/f.md", "docs/g.png", "docs/md", "docs/.md", "other/h.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.13")
        let actual = flatten(tree.items)
        let expected = ["a.md", "docs", "docs/f.md", "other", "other/h.md"]
        #expect(actual == expected, "clause 2.13: expected \(expected), got \(actual)")
        #expect(structureProblems(tree).isEmpty, "clause 2.13: files not inside their own folders: \(structureProblems(tree))")
    }

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: example, README, specs and deltas")
    func example21() async throws {
        try await expectListing(
            ["README.md", "notes.txt", "specs/a/requirements.md", "specs/a/deltas/CV-1-add.md"],
            lists: ["README.md", "specs", "specs/a", "specs/a/requirements.md", "specs/a/deltas", "specs/a/deltas/CV-1-add.md"],
            clause: "2.13")
    }

    // MARK: 2.14 folders holding no listed file

    // clear-clause: project-files#2.14
    @Test("project-files#2.14: leaves out every folder with no listed file inside it at any depth")
    func leavesOutFoldersWithoutMarkdown() async throws {
        try await expectListing(
            ["keep/deep/er/x.md", "keep/sibling/y.txt", "drop/a/b/z.txt"],
            lists: ["keep", "keep/deep", "keep/deep/er", "keep/deep/er/x.md"], clause: "2.14")
    }

    // clear-clause: project-files#2.14
    @Test("project-files#2.14: must not list an empty folder, or one holding only other files and such folders")
    func doesNotListEmptyFolders() async throws {
        try await expectListing(
            ["empty/", "chain/a/b/c/", "mixed/img.png", "mixed/inner/", "mixed/inner2/data.json", "m.md"],
            lists: ["m.md"], clause: "2.14")
    }

    // clear-clause: project-files#2.14
    @Test("project-files#2.14: example, src, empty and docs")
    func example22() async throws {
        try await expectListing(
            ["src/main.swift", "empty/", "docs/images/a.png", "docs/guide.md"],
            lists: ["docs", "docs/guide.md"], clause: "2.14")
    }

    // MARK: 2.12 hidden files and folders, and .git

    // clear-clause: project-files#2.12
    @Test("project-files#2.12: lists hidden files and folders like any others, in Finder's order, and what is inside them")
    func listsHidden() async throws {
        try await expectListing(
            [".github/workflows/ci.md", ".a.markdown", "x/.y/z/w.md", "x/.v.md", "x/keep.md", ".hidden/", "visible.md"],
            lists: [".a.markdown", "visible.md", ".github", ".github/workflows", ".github/workflows/ci.md",
                    "x", "x/.v.md", "x/keep.md", "x/.y", "x/.y/z", "x/.y/z/w.md"],
            clause: "2.12")
    }

    // clear-clause: project-files#2.12
    @Test("project-files#2.12: must not list anything inside a .git folder, at any depth")
    func skipsGitAtAnyDepth() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make([
            ".git/a.md", ".git/objects/ab/b.md", "one/.git/c.md", "one/two/.git/d.md", "one/two/three/four/.git/e/f.md",
            "one/two/three/four/.git/.hidden.md", "one/ok.md", "keep.md",
        ])
        let tree = try await scanOK(sandbox.root, clause: "2.12")
        let actual = flatten(tree.items)
        let inGit = actual.filter { $0.split(separator: "/").contains(".git") }
        #expect(inGit.isEmpty, "clause 2.12: expected nothing inside a .git folder, got \(inGit)")
        let expected = ["keep.md", "one", "one/ok.md"]
        #expect(actual == expected, "clause 2.12: expected \(expected), got \(actual)")
    }

    // clear-clause: project-files#2.12
    @Test("project-files#2.12: only a folder named exactly .git is skipped; similar names and a .git Markdown file are listed")
    func onlyExactlyGitIsSkipped() async throws {
        // Finder's order (2.15) among these names is taken from the same comparison the clause names.
        let files = [".git.md", ".gitmodules.md"].sorted(by: finderLess)
        let folders = [".github", ".gitx", ".git2", "x.git"].sorted(by: finderLess)
        let expected = files + folders.flatMap { [$0, $0 + "/\($0.hasPrefix(".github") ? "a" : $0 == ".gitx" ? "b" : $0 == ".git2" ? "c" : "d").md"] }
        try await expectListing(
            [".github/a.md", ".gitx/b.md", ".git2/c.md", "x.git/d.md", ".git.md", ".gitmodules.md", ".git/e.md"],
            lists: expected, clause: "2.12")
    }

    // clear-clause: project-files#2.12
    @Test("project-files#2.12: example, Kiro, GitHub, hidden file, .cache and the .git folders")
    func example212a() async throws {
        try await expectListing(
            [".kiro/specs/login/requirements.md", ".github/PULL_REQUEST_TEMPLATE.md", ".hidden.md", "a/.cache/b.md",
             ".git/notes.md", "a/.git/c.md", "a/c.md"],
            lists: [".hidden.md", ".github", ".github/PULL_REQUEST_TEMPLATE.md", ".kiro", ".kiro/specs", ".kiro/specs/login",
                    ".kiro/specs/login/requirements.md", "a", "a/c.md", "a/.cache", "a/.cache/b.md"],
            clause: "2.12")
    }

    // clear-clause: project-files#2.12
    @Test("project-files#2.12: example, README.md comes before a hidden folder's file as the first file")
    func example212FirstFileReadme() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make([".kiro/steering/product.md", "README.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.12")
        #expect(tree.firstFile?.relativePath == "README.md", "clause 2.12: expected first file README.md, got \(String(describing: tree.firstFile?.relativePath)) (listing \(flatten(tree.items)))")
    }

    // clear-clause: project-files#2.12
    @Test("project-files#2.12: example, .notes.md comes before README.md as the first file")
    func example212FirstFileHidden() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make([".notes.md", "README.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.12")
        #expect(tree.firstFile?.relativePath == ".notes.md", "clause 2.12: expected first file .notes.md, got \(String(describing: tree.firstFile?.relativePath)) (listing \(flatten(tree.items)))")
        #expect(flatten(tree.items) == [".notes.md", "README.md"], "clause 2.12: expected [.notes.md, README.md], got \(flatten(tree.items))")
    }

    // clear-clause: project-files#2.12
    @Test("project-files#2.12: example, .build/x/README.md is listed")
    func example212Build() async throws {
        try await expectListing([".build/x/README.md"], lists: [".build", ".build/x", ".build/x/README.md"], clause: "2.12")
    }

    // MARK: 2.4 packages

    // clear-clause: project-files#2.4
    @Test("project-files#2.4: does not look inside packages (.app, .bundle, .xcodeproj, .rtfd)")
    func skipsPackages() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["A.app/Contents/x.md", "B.bundle/y.md", "C.xcodeproj/z.md", "D.rtfd/w.md", "nested/E.app/q.md", "nested/ok.md", "ok.md"])
        // Instrument check: the file system must call these folders packages, or the test measures nothing.
        for name in ["A.app", "B.bundle", "C.xcodeproj", "D.rtfd"] {
            let isPackage = try sandbox.url(name).resourceValues(forKeys: [.isPackageKey]).isPackage
            #expect(isPackage == true, "instrument fault: \(name) is not a package on this system, got \(String(describing: isPackage))")
        }
        let tree = try await scanOK(sandbox.root, clause: "2.4")
        let actual = flatten(tree.items)
        let expected = ["ok.md", "nested", "nested/ok.md"]
        #expect(actual == expected, "clause 2.4: expected \(expected), got \(actual)")
    }

    // clear-clause: project-files#2.4
    @Test("project-files#2.4: example, packages beside docs")
    func example24Packages() async throws {
        try await expectListing(
            ["Tool.app/Contents/README.md", "Kit.bundle/notes.md", "App.xcodeproj/notes.md", "docs/a.md"],
            lists: ["docs", "docs/a.md"], clause: "2.4")
    }

    // clear-clause: project-files#2.4
    @Test("project-files#2.4: example, Media.xcassets is not a package")
    func example24Xcassets() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["Media.xcassets/notes.md"])
        let isPackage = try sandbox.url("Media.xcassets").resourceValues(forKeys: [.isPackageKey]).isPackage
        #expect(isPackage == false, "instrument fault: Media.xcassets should not be a package, got \(String(describing: isPackage))")
        let tree = try await scanOK(sandbox.root, clause: "2.4")
        let actual = flatten(tree.items)
        let expected = ["Media.xcassets", "Media.xcassets/notes.md"]
        #expect(actual == expected, "clause 2.4: expected \(expected), got \(actual)")
    }

    // MARK: 2.5 symbolic links

    // clear-clause: project-files#2.5
    @Test("project-files#2.5: leaves out symbolic links to files and to folders, even dangling ones")
    func leavesOutLinks() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.makeOutside()
        try sandbox.make([
            "docs/a.md",
            "docs/b.md → docs/a.md", "docs/c.md → \(sandbox.outside.path)/out.md", "docs/dirlink → docs",
            "outdir → \(sandbox.outside.path)", "ghost.md → nowhere/zz.md", "ghostdir → nowhere",
        ])
        let tree = try await scanOK(sandbox.root, clause: "2.5")
        let actual = flatten(tree.items)
        let expected = ["docs", "docs/a.md"]
        #expect(actual == expected, "clause 2.5: expected \(expected), got \(actual)")
    }

    // clear-clause: project-files#2.5
    @Test("project-files#2.5: finishes when a link leads back to a folder above it")
    func finishesOnLoops() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a/b/x.md", "loop → .", "a/up → ..", "a/b/up2 → a", "a/b/up3 → ../.."])
        let tree = try await scanOK(sandbox.root, clause: "2.5")
        let actual = flatten(tree.items)
        let expected = ["a", "a/b", "a/b/x.md"]
        #expect(actual == expected, "clause 2.5: expected \(expected), got \(actual)")
    }

    // clear-clause: project-files#2.5
    @Test("project-files#2.5: must not list a file reached through a link, or anything outside the scanned folder")
    func doesNotLeaveTheFolder() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.makeOutside()
        try sandbox.make(["in.md", "viaDir → \(sandbox.outside.path)", "up → ..", "viaSub → \(sandbox.outside.path)/sub", "d/viaFile.md → \(sandbox.outside.path)/out.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.5")
        let paths = flatten(tree.items)
        #expect(paths == ["in.md"], "clause 2.5: expected [\"in.md\"], got \(paths)")
    }

    // clear-clause: project-files#2.5
    @Test("project-files#2.5: example, docs with a link to a file, a loop and a link out")
    func example25() async throws {
        try await expectListing(
            ["docs/a.md", "docs/b.md → docs/a.md", "loop → .", "out → /tmp"],
            lists: ["docs", "docs/a.md"], clause: "2.5")
    }

    // MARK: 2.15 order

    // clear-clause: project-files#2.15
    @Test("project-files#2.15: files first, then folders, each group in Finder's name order")
    func filesBeforeFolders() async throws {
        try await expectListing(
            ["Zeta/z.md", "alpha/a.md", "beta.md", "Alpha.markdown", "Docs/d.md", "c1.md", "c10.md", "c2.md"],
            lists: ["Alpha.markdown", "beta.md", "c1.md", "c2.md", "c10.md", "alpha", "alpha/a.md", "Docs", "Docs/d.md", "Zeta", "Zeta/z.md"],
            clause: "2.15")
    }

    // clear-clause: project-files#2.15
    @Test("project-files#2.15: example, b.md, A.md, z and a")
    func example26a() async throws {
        try await expectListing(
            ["b.md", "A.md", "z/x.md", "a/y.md"],
            lists: ["A.md", "b.md", "a", "a/y.md", "z", "z/x.md"], clause: "2.15")
    }

    // clear-clause: project-files#2.15
    @Test("project-files#2.15: example, REV-10 after REV-2")
    func example26b() async throws {
        try await expectListing(
            ["deltas/REV-10.md", "deltas/REV-2.md"],
            lists: ["deltas", "deltas/REV-2.md", "deltas/REV-10.md"], clause: "2.15")
    }

    // clear-clause: project-files#2.15
    @Test("project-files#2.15: property: order, structure and first file agree with the oracle on 120 generated trees")
    func propertyOrder() async {
        let seed = AuditSeed.current()
        let failures = await forGeneratedTrees(seed: seed) { c in
            let actual = toExpected(c.tree.items)
            if actual == c.expected { return [] }
            return ["expected \(ListingOracle.flatten(c.expected)), got \(ListingOracle.flatten(actual))"]
        }
        #expect(failures.isEmpty, "clause 2.15 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // MARK: 2.7 names, paths, URLs

    // clear-clause: project-files#2.7
    @Test("project-files#2.7: example, a folder holding specs/my spec/requirements.md")
    func example27() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["specs/my spec/requirements.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.7")
        guard case .folder(let specs)? = tree.items.first, tree.items.count == 1,
              case .folder(let mySpec)? = specs.items.first, specs.items.count == 1,
              case .file(let file)? = mySpec.items.first, mySpec.items.count == 1 else {
            Issue.record("clause 2.7: expected specs > my spec > requirements.md, got \(tree.items)")
            return
        }
        #expect(specs.name == "specs" && specs.relativePath == "specs", "clause 2.7: expected specs at specs, got \(specs.name) at \(specs.relativePath)")
        #expect(mySpec.name == "my spec" && mySpec.relativePath == "specs/my spec", "clause 2.7: expected my spec at specs/my spec, got \(mySpec.name) at \(mySpec.relativePath)")
        #expect(file.name == "requirements.md" && file.relativePath == "specs/my spec/requirements.md", "clause 2.7: expected requirements.md at specs/my spec/requirements.md, got \(file.name) at \(file.relativePath)")
        var base = sandbox.root.absoluteString
        if !base.hasSuffix("/") { base += "/" }
        let expectedURL = base + "specs/my%20spec/requirements.md"
        #expect(file.url.absoluteString == expectedURL, "clause 2.7: expected URL \(expectedURL), got \(file.url.absoluteString)")
        #expect(file.url.isFileURL, "clause 2.7: expected a file URL, got \(file.url)")
    }

    // clear-clause: project-files#2.7
    @Test("project-files#2.7: names are as the file system spells them, with the path from the scanned folder")
    func namesAsSpelled() async throws {
        let names = ["Read Me.MD", "100% done #1.md", "UPPER.Markdown", "a'b&c(1).md", "é accent.md", "日本.md"]
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(names.map { "Dir X/\($0)" })
        let tree = try await scanOK(sandbox.root, clause: "2.7")
        guard case .folder(let dir)? = tree.items.first else {
            Issue.record("clause 2.7: expected folder 'Dir X', got \(tree.items)")
            return
        }
        let listed = Set(dir.items.compactMap { item -> String? in if case .file(let f) = item { return f.name } else { return nil } })
        #expect(listed == Set(names), "clause 2.7: expected names \(Set(names)), got \(listed)")
        #expect(structureProblems(tree).isEmpty, "clause 2.7: \(structureProblems(tree))")
        for item in dir.items {
            if case .file(let f) = item {
                #expect(f.url.path == sandbox.root.path + "/Dir X/" + f.name, "clause 2.7: expected URL path \(sandbox.root.path)/Dir X/\(f.name), got \(f.url.path)")
                #expect(FileManager.default.fileExists(atPath: f.url.path), "clause 2.7: URL \(f.url) does not lead to the file")
            }
        }
    }

    // clear-clause: project-files#2.7
    @Test("project-files#2.7: URLs keep the scanned folder's URL as given (/var form and /private/var form)")
    func urlsKeepTheGivenForm() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a/b.md"])
        var forms = [sandbox.root.path]
        if sandbox.root.path.hasPrefix("/var/") { forms.append("/private" + sandbox.root.path) }
        else if sandbox.root.path.hasPrefix("/private/var/") { forms.append(String(sandbox.root.path.dropFirst("/private".count))) }
        for form in forms {
            let given = URL(fileURLWithPath: form, isDirectory: true)
            let tree = try await scanOK(given, clause: "2.7")
            #expect(flatten(tree.items) == ["a", "a/b.md"], "clause 2.7: expected [a, a/b.md] for \(form), got \(flatten(tree.items))")
            guard case .folder(let a)? = tree.items.first, case .file(let f)? = a.items.first else {
                Issue.record("clause 2.7: expected a/b.md for \(form), got \(tree.items)")
                continue
            }
            #expect(f.url.path == form + "/a/b.md", "clause 2.7: expected URL path \(form)/a/b.md, got \(f.url.path)")
        }
    }

    // clear-clause: project-files#2.7
    @Test("project-files#2.7: property: names, paths and URLs are consistent on 120 generated trees")
    func propertyNamesPathsURLs() async {
        let seed = AuditSeed.current()
        let failures = await forGeneratedTrees(seed: seed) { c in
            var problems = structureProblems(c.tree)
            func names(_ items: [Expected]) -> [String] {
                items.flatMap { item -> [String] in
                    switch item {
                    case .file(let n, _): [n]
                    case .folder(let n, _, let sub): [n] + names(sub)
                    }
                }
            }
            func actualNames(_ items: [ProjectItem]) -> [String] {
                items.flatMap { item -> [String] in
                    switch item {
                    case .file(let f): [f.name]
                    case .folder(let d): [d.name] + actualNames(d.items)
                    }
                }
            }
            if names(c.expected) != actualNames(c.tree.items) { problems.append("names \(actualNames(c.tree.items)), expected \(names(c.expected))") }
            return problems
        }
        #expect(failures.isEmpty, "clause 2.7 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#2.7
    @Test("project-files#2.7: fuzz: names with spaces, %, #, accents and emoji keep paths and URLs consistent")
    func fuzzOddNames() async {
        let seed = AuditSeed.current()
        let failures = await forGeneratedTrees(seed: seed, count: 100, odd: true) { c in
            var problems = structureProblems(c.tree)
            let actual = Set(flatten(c.tree.items))
            let expected = Set(ListingOracle.flatten(c.expected))
            if actual != expected { problems.append("listed \(actual.symmetricDifference(expected)) differently from the oracle") }
            for item in c.tree.items { if case .file(let f) = item, !FileManager.default.fileExists(atPath: f.url.path) { problems.append("URL \(f.url) leads nowhere") } }
            return problems
        }
        #expect(failures.isEmpty, "clause 2.7 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // MARK: 2.16 first file

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: the first file is the first Markdown file in list order")
    func firstFileInListOrder() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["z/y/last.md", "a/b/q.md", "a/c.md", "m/c.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.8")
        let expectedPath = "a/c.md"
        #expect(tree.firstFile?.relativePath == expectedPath, "clause 2.16: expected first file \(expectedPath), got \(String(describing: tree.firstFile?.relativePath))")
        #expect(tree.firstFile?.name == "c.md", "clause 2.16: expected name c.md, got \(String(describing: tree.firstFile?.name))")
        #expect(tree.firstFile?.url.path == sandbox.root.path + "/" + expectedPath, "clause 2.16: expected URL path \(sandbox.root.path)/\(expectedPath), got \(String(describing: tree.firstFile?.url.path))")
    }

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: example, README.md before specs")
    func example216a() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["README.md", "specs/a/requirements.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.8")
        #expect(tree.firstFile?.relativePath == "README.md", "clause 2.16: expected README.md, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: example, clear/rules.md before specs/b/x.md")
    func example216b() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["specs/b/x.md", "clear/rules.md"])
        let tree = try await scanOK(sandbox.root, clause: "2.8")
        #expect(tree.firstFile?.relativePath == "clear/rules.md", "clause 2.16: expected clear/rules.md, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: example, notes.txt only gives no first file")
    func example216c() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["notes.txt"])
        let tree = try await scanOK(sandbox.root, clause: "2.8")
        #expect(tree.firstFile == nil, "clause 2.16: expected none, got \(String(describing: tree.firstFile))")
    }

    // clear-clause: project-files#2.16
    @Test("project-files#2.16: property: the first file agrees with the oracle on 120 generated trees")
    func propertyFirstFile() async {
        let seed = AuditSeed.current()
        let failures = await forGeneratedTrees(seed: seed) { c in
            let expected = ListingOracle.firstFile(c.expected)
            let actual = c.tree.firstFile?.relativePath
            var problems: [String] = []
            if actual != expected { problems.append("expected first file \(String(describing: expected)), got \(String(describing: actual))") }
            if let first = c.tree.firstFile, first.url.path != c.tree.root.path + "/" + first.relativePath { problems.append("first file URL \(first.url)") }
            return problems
        }
        #expect(failures.isEmpty, "clause 2.16 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // MARK: property tests for the filters

    // clear-clause: project-files#2.13
    @Test("project-files#2.13: property: every file the oracle expects is listed, and nothing else, on 120 generated trees")
    func propertyEveryListedFile() async {
        let seed = AuditSeed.current()
        let failures = await forGeneratedTrees(seed: seed) { c in
            let expected = Set(ListingOracle.filePaths(c.expected))
            var actual = Set<String>()
            func walk(_ items: [ProjectItem]) {
                for item in items {
                    switch item { case .file(let f): actual.insert(f.relativePath); case .folder(let d): walk(d.items) }
                }
            }
            walk(c.tree.items)
            return actual == expected ? [] : ["listed files differ: \(actual.symmetricDifference(expected))"]
        }
        #expect(failures.isEmpty, "clause 2.13 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#2.14
    @Test("project-files#2.14: property: no listed folder lacks a listed file, and none with one is missing, on 120 generated trees")
    func propertyFolders() async {
        let seed = AuditSeed.current()
        let failures = await forGeneratedTrees(seed: seed) { c in
            var problems: [String] = []
            func hasFile(_ items: [ProjectItem]) -> Bool {
                items.contains { item in
                    switch item { case .file: true; case .folder(let d): hasFile(d.items) }
                }
            }
            func walk(_ items: [ProjectItem]) {
                for item in items { if case .folder(let d) = item { if !hasFile(d.items) { problems.append("folder \(d.relativePath) holds no listed file") }; walk(d.items) } }
            }
            walk(c.tree.items)
            func folderPaths(_ items: [Expected]) -> Set<String> {
                var out = Set<String>()
                for item in items { if case .folder(_, let p, let sub) = item { out.insert(p); out.formUnion(folderPaths(sub)) } }
                return out
            }
            func actualFolderPaths(_ items: [ProjectItem]) -> Set<String> {
                var out = Set<String>()
                for item in items { if case .folder(let d) = item { out.insert(d.relativePath); out.formUnion(actualFolderPaths(d.items)) } }
                return out
            }
            let diff = folderPaths(c.expected).symmetricDifference(actualFolderPaths(c.tree.items))
            if !diff.isEmpty { problems.append("folders differ: \(diff)") }
            return problems
        }
        #expect(failures.isEmpty, "clause 2.14 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#2.12
    @Test("project-files#2.12: property: hidden entries are listed in Finder's order and .git folders never, on 120 generated trees")
    func propertyHidden() async {
        let seed = AuditSeed.current()
        var gitFolders = 0
        var hiddenListed = 0
        let failures = await forGeneratedTrees(seed: seed) { c in
            var problems: [String] = []
            let actual = flatten(c.tree.items)
            let gits = ListingOracle.gitFolders(c.nodes)
            gitFolders += gits.count
            // Must not: anything inside a .git folder.
            for path in actual where path.split(separator: "/").contains(".git") { problems.append("listed \(path) from a .git folder") }
            // Must: every hidden entry the clause calls for is listed, and none beyond them.
            let expectedHidden = Set(ListingOracle.hiddenPaths(c.expected))
            let actualHidden = Set(actual.filter { $0.split(separator: "/").contains { $0.hasPrefix(".") } })
            hiddenListed += expectedHidden.count
            let missing = expectedHidden.subtracting(actualHidden).sorted()
            let extra = actualHidden.subtracting(expectedHidden).sorted()
            if !missing.isEmpty { problems.append("hidden entries not listed: \(missing)") }
            if !extra.isEmpty { problems.append("hidden entries listed that must not be: \(extra)") }
            // The whole listing, with hidden entries among the others in Finder's order (2.15).
            let expectedList = ListingOracle.flatten(c.expected)
            if actual != expectedList { problems.append("listing differs: expected \(expectedList), got \(actual)") }
            if c.tree.firstFile?.relativePath != ListingOracle.firstFile(c.expected) {
                problems.append("first file: expected \(String(describing: ListingOracle.firstFile(c.expected))), got \(String(describing: c.tree.firstFile?.relativePath))")
            }
            return problems
        }
        #expect(failures.isEmpty, "clause 2.12 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
        #expect(gitFolders > 0, "instrument fault (CLEAR_SEED=\(seed)): the generated trees held no .git folder")
        #expect(hiddenListed > 0, "instrument fault (CLEAR_SEED=\(seed)): the generated trees held no listable hidden entry")
    }

    // clear-clause: project-files#2.4
    @Test("project-files#2.4: property: nothing inside a package is listed, on 120 generated trees")
    func propertyPackages() async {
        let seed = AuditSeed.current()
        let failures = await forGeneratedTrees(seed: seed) { c in
            let packages = ListingOracle.forbiddenPrefixes(c.nodes)
            return flatten(c.tree.items).filter { path in packages.contains { path == $0 || path.hasPrefix($0 + "/") } }.map { "listed \($0) from a package" }
        }
        #expect(failures.isEmpty, "clause 2.4 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#2.5
    @Test("project-files#2.5: property: nothing reached through a link or from outside is listed, and the scan finishes, on 120 generated trees")
    func propertyLinks() async {
        let seed = AuditSeed.current()
        let failures = await forGeneratedTrees(seed: seed) { c in
            var problems: [String] = []
            for path in flatten(c.tree.items) {
                let real = URL(fileURLWithPath: c.sandbox.path(path)).resolvingSymlinksInPath().path
                let rootReal = c.sandbox.root.resolvingSymlinksInPath().path
                if !real.hasPrefix(rootReal + "/") { problems.append("\(path) resolves outside the folder: \(real)") }
                let attrs = try? FileManager.default.attributesOfItem(atPath: c.sandbox.path(path))
                if attrs?[.type] as? FileAttributeType == .typeSymbolicLink { problems.append("\(path) is a symbolic link") }
                if path.hasSuffix("out.md") && path != "out.md" || path.hasSuffix("deep.md") { problems.append("\(path) looks like an outside file") }
            }
            return problems
        }
        #expect(failures.isEmpty, "clause 2.5 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // MARK: 2.17 no listed files

    // clear-clause: project-files#2.17
    @Test("project-files#2.17: a folder that lists no files gives a tree with no items and no first file, not an error")
    func noListedFilesIsNotAnError() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a.txt", "docs/b.png", "e/"])
        let tree = try await scanOK(sandbox.root, clause: "2.9")
        #expect(tree.items.isEmpty, "clause 2.17: expected no items, got \(flatten(tree.items))")
        #expect(tree.firstFile == nil, "clause 2.17: expected no first file, got \(String(describing: tree.firstFile))")
        #expect(tree.kind == .folder, "clause 2.17: expected kind .folder, got \(tree.kind)")
    }

    // clear-clause: project-files#2.17
    @Test("project-files#2.17: example, an empty folder")
    func example217() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let tree = try await scanOK(sandbox.root, clause: "2.9")
        #expect(tree.items.isEmpty, "clause 2.17: expected no items, got \(flatten(tree.items))")
        #expect(tree.firstFile == nil, "clause 2.17: expected no first file, got \(String(describing: tree.firstFile))")
    }

    // MARK: 2.10 unreadable subfolders

    // clear-clause: project-files#2.10
    @Test("project-files#2.10: leaves out a folder that can't be read and lists everything else")
    func leavesOutUnreadable() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a/x.md", "locked/y.md", "b/deep/locked2/z.md", "b/deep/ok.md", "top.md"])
        let effective = try sandbox.lock("locked")
        let effective2 = try sandbox.lock("b/deep/locked2")
        #expect(effective && effective2, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let tree = try await scanOK(sandbox.root, clause: "2.10")
        let actual = flatten(tree.items)
        let expected = ["top.md", "a", "a/x.md", "b", "b/deep", "b/deep/ok.md"]
        #expect(actual == expected, "clause 2.10: expected \(expected), got \(actual)")
    }

    // clear-clause: project-files#2.10
    @Test("project-files#2.10: must not fail the whole scan")
    func unreadableDoesNotFail() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["locked/y.md", "locked/inner/z.md"])
        let effective = try sandbox.lock("locked")
        #expect(effective, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let result = await scanResult(sandbox.root)
        let tree = try #require(result.success, "clause 2.10: expected a tree with no items, got \(result)")
        #expect(tree.items.isEmpty, "clause 2.10: expected no items, got \(flatten(tree.items))")
        #expect(tree.firstFile == nil, "clause 2.10: expected no first file, got \(String(describing: tree.firstFile))")
    }

    // clear-clause: project-files#2.10
    @Test("project-files#2.10: example, a/x.md and a locked folder")
    func example210() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a/x.md", "locked/y.md"])
        let effective = try sandbox.lock("locked")
        #expect(effective, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let tree = try await scanOK(sandbox.root, clause: "2.10")
        let actual = flatten(tree.items)
        #expect(actual == ["a", "a/x.md"], "clause 2.10: expected [a, a/x.md], got \(actual)")
        #expect(tree.firstFile?.relativePath == "a/x.md", "clause 2.10: expected first file a/x.md, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // MARK: 2.11 cancellation

    // clear-clause: project-files#2.11
    @Test("project-files#2.11: example, a scan in a task cancelled before the scan starts throws .cancelled")
    func example211() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a/x.md", "b.md"])
        let url = sandbox.root
        let task = Task { () async -> Result<ProjectTree, ProjectFilesError> in
            let deadline = Date().addingTimeInterval(20)
            while !Task.isCancelled && Date() < deadline { try? await Task.sleep(for: .milliseconds(1)) }
            return await scanResult(url)
        }
        task.cancel()
        let result = await task.value
        #expect(result.failure == .cancelled, "clause 2.11: expected .cancelled, got \(result)")
    }

    // clear-clause: project-files#2.11
    @Test("project-files#2.11: a cancelled scan of a larger folder stops with .cancelled and returns no tree")
    func cancelledLargerFolder() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make((0..<40).map { "d\($0)/sub/f\($0).md" })
        let url = sandbox.root
        let task = Task { () async -> Result<ProjectTree, ProjectFilesError> in
            while !Task.isCancelled { try? await Task.sleep(for: .milliseconds(1)) }
            return await scanResult(url)
        }
        task.cancel()
        let result = await task.value
        #expect(result.failure == .cancelled, "clause 2.11: expected .cancelled and no tree, got \(result)")
    }

    // clear-clause: project-files#2.11
    @Test("project-files#2.11: a scan cancelled while it is walking a large folder throws .cancelled promptly, with no tree")
    func cancelledMidWalk() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let clock = ContinuousClock()
        func seconds(_ d: Duration) -> Double { Double(d.components.seconds) + Double(d.components.attoseconds) / 1e18 }
        // Reference: an uncancelled scan of a tree big enough to take a noticeable time (instrument check).
        var topFolders = 0
        var baseline = 0.0
        for step in 0..<4 {
            let extra = 20 * (step == 0 ? 1 : 1 << (step - 1))
            for i in topFolders..<(topFolders + extra) {
                for j in 0..<10 {
                    for k in 0..<10 { try sandbox.writeFile("d\(i)/s\(j)/f\(k).md", "x") }
                }
            }
            topFolders += extra
            let start = clock.now
            let reference = await scanResult(sandbox.root)
            baseline = seconds(start.duration(to: clock.now))
            #expect(reference.success != nil, "clause 2.11: instrument fault, the reference scan failed: \(reference)")
            if baseline >= 0.3 { break }
        }
        #expect(baseline >= 0.15, "instrument fault: a scan of \(topFolders * 100) files took only \(baseline)s, too quick to cancel mid-walk")
        let url = sandbox.root
        let task = Task { () async -> Result<ProjectTree, ProjectFilesError> in await scanResult(url) }
        try? await Task.sleep(for: .milliseconds(max(1, Int(baseline * 100))))
        let cancelledAt = clock.now
        task.cancel()
        let result = await task.value
        let after = seconds(cancelledAt.duration(to: clock.now))
        #expect(result.failure == .cancelled, "clause 2.11: expected .cancelled after cancelling mid-walk (reference scan took \(baseline)s), got \(result.success == nil ? "\(result)" : "a tree")")
        #expect(after < max(0.1, baseline * 0.5), "clause 2.11: expected a prompt stop, but it took \(after)s after cancelling (a full scan takes \(baseline)s)")
    }
}

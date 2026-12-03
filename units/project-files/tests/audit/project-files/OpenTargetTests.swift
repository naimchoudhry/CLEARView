import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#3: what can be opened", .timeLimit(.minutes(1)))
struct OpenTargetTests {

    // MARK: 3.1 folder

    // clear-clause: project-files#3.1
    @Test("project-files#3.1: scanning a folder gives a folder tree whose root is that folder's URL, as given")
    func folderTree() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a.md", "sub/b.md"])
        let tree = try await scanOK(sandbox.root, clause: "3.1")
        #expect(tree.kind == .folder, "clause 3.1: expected kind .folder, got \(tree.kind)")
        #expect(tree.root.path == sandbox.root.path, "clause 3.1: expected root \(sandbox.root.path), got \(tree.root.path)")
        #expect(tree.root.isFileURL, "clause 3.1: expected a file URL, got \(tree.root)")
    }

    // clear-clause: project-files#3.1
    @Test("project-files#3.1: the root keeps the form it was given, with or without a trailing slash")
    func rootAsGiven() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a.md"])
        var forms = [URL(fileURLWithPath: sandbox.root.path, isDirectory: true), URL(fileURLWithPath: sandbox.root.path + "/", isDirectory: true)]
        if sandbox.root.path.hasPrefix("/var/") { forms.append(URL(fileURLWithPath: "/private" + sandbox.root.path, isDirectory: true)) }
        for given in forms {
            let tree = try await scanOK(given, clause: "3.1")
            #expect(tree.root.path == given.path, "clause 3.1: expected root \(given.path), got \(tree.root.path)")
        }
    }

    // clear-clause: project-files#3.1
    @Test("project-files#3.1: example, scan(/tmp/P) with a.md")
    func example31() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a.md"])
        let tree = try await scanOK(sandbox.root, clause: "3.1")
        #expect(tree.kind == .folder, "clause 3.1: expected kind .folder, got \(tree.kind)")
        #expect(tree.root.path == sandbox.root.path, "clause 3.1: expected root \(sandbox.root.path), got \(tree.root.path)")
        #expect(flatten(tree.items) == ["a.md"], "clause 3.1: expected [a.md], got \(flatten(tree.items))")
    }

    // MARK: 3.2 single file

    // clear-clause: project-files#3.2
    @Test("project-files#3.2: scanning a Markdown file gives a single-file tree rooted at its folder, with that file only")
    func singleFileTree() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["Notes 1.MARKDOWN", "other.md"])
        let given = sandbox.url("Notes 1.MARKDOWN")
        let tree = try await scanOK(given, clause: "3.2")
        #expect(tree.kind == .singleFile, "clause 3.2: expected kind .singleFile, got \(tree.kind)")
        #expect(tree.root.path == sandbox.root.path, "clause 3.2: expected root \(sandbox.root.path), got \(tree.root.path)")
        #expect(flatten(tree.items) == ["Notes 1.MARKDOWN"], "clause 3.2: expected [Notes 1.MARKDOWN], got \(flatten(tree.items))")
        #expect(tree.firstFile?.relativePath == "Notes 1.MARKDOWN", "clause 3.2: expected first file Notes 1.MARKDOWN, got \(String(describing: tree.firstFile?.relativePath))")
        #expect(tree.firstFile?.name == "Notes 1.MARKDOWN", "clause 3.2: expected name Notes 1.MARKDOWN, got \(String(describing: tree.firstFile?.name))")
        #expect(tree.firstFile?.url.path == given.path, "clause 3.2: expected URL path \(given.path), got \(String(describing: tree.firstFile?.url.path))")
        guard case .file(let item)? = tree.items.first else {
            Issue.record("clause 3.2: expected the only item to be a file, got \(tree.items)")
            return
        }
        #expect(item == tree.firstFile, "clause 3.2: expected the only item to equal the first file, got \(item) and \(String(describing: tree.firstFile))")
    }

    // clear-clause: project-files#3.2
    @Test("project-files#3.2: must not list any other file in that folder")
    func singleFileListsNothingElse() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["me.md", "a.md", "z.md", "sub/c.md", "d.txt", "e/"])
        let tree = try await scanOK(sandbox.url("me.md"), clause: "3.2")
        #expect(tree.items.count == 1, "clause 3.2: expected exactly 1 item, got \(flatten(tree.items))")
        #expect(flatten(tree.items) == ["me.md"], "clause 3.2: expected [me.md], got \(flatten(tree.items))")
    }

    // clear-clause: project-files#3.2
    @Test("project-files#3.2: example, scan(/tmp/P/notes.md) with other.md beside it")
    func example32() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["notes.md", "other.md"])
        let tree = try await scanOK(sandbox.url("notes.md"), clause: "3.2")
        #expect(tree.kind == .singleFile, "clause 3.2: expected kind .singleFile, got \(tree.kind)")
        #expect(tree.root.path == sandbox.root.path, "clause 3.2: expected root \(sandbox.root.path), got \(tree.root.path)")
        #expect(flatten(tree.items) == ["notes.md"], "clause 3.2: expected [notes.md], got \(flatten(tree.items))")
        #expect(tree.firstFile?.relativePath == "notes.md", "clause 3.2: expected first file notes.md, got \(String(describing: tree.firstFile?.relativePath))")
    }

    // MARK: 3.3 not Markdown

    // clear-clause: project-files#3.3
    @Test("project-files#3.3: a file that isn't a Markdown file throws .notMarkdown")
    func notMarkdownKinds() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a.txt", "README", "b.mdx", "c.md.txt", "md"])
        for name in ["a.txt", "README", "b.mdx", "c.md.txt", "md"] {
            let result = await scanResult(sandbox.url(name))
            #expect(result.failure == .notMarkdown, "clause 3.3: \(name): expected .notMarkdown, got \(result)")
        }
    }

    // clear-clause: project-files#3.3
    @Test("project-files#3.3: example, scan(/tmp/P/notes.txt)")
    func example33() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["notes.txt"])
        let result = await scanResult(sandbox.url("notes.txt"))
        #expect(result.failure == .notMarkdown, "clause 3.3: expected .notMarkdown, got \(result)")
    }

    // MARK: 3.4 missing, unreadable

    // clear-clause: project-files#3.4
    @Test("project-files#3.4: something that doesn't exist throws .notFound")
    func missingThrowsNotFound() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        for rel in ["missing", "missing.md", "nope/deeper/x.md", "nope/"] {
            let result = await scanResult(sandbox.url(rel))
            #expect(result.failure == .notFound, "clause 3.4: \(rel): expected .notFound, got \(result)")
        }
    }

    // clear-clause: project-files#3.4
    @Test("project-files#3.4: a folder that can't be read throws .unreadable")
    func unreadableFolderThrows() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a.md"])
        let effective = try sandbox.lock("")
        #expect(effective, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let result = await scanResult(sandbox.root)
        #expect(result.failure == .unreadable, "clause 3.4: expected .unreadable, got \(result)")
    }

    // clear-clause: project-files#3.4
    @Test("project-files#3.4: example, scan(/tmp/P/missing)")
    func example34a() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let result = await scanResult(sandbox.url("missing"))
        #expect(result.failure == .notFound, "clause 3.4: expected .notFound, got \(result)")
    }

    // clear-clause: project-files#3.4
    @Test("project-files#3.4: example, scan(/tmp/P) with /tmp/P set to permissions 000")
    func example34b() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["a.md"])
        let effective = try sandbox.lock("")
        #expect(effective, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let result = await scanResult(sandbox.root)
        #expect(result.failure == .unreadable, "clause 3.4: expected .unreadable, got \(result)")
    }

    // MARK: 3.5 the chosen item

    // clear-clause: project-files#3.5
    @Test("project-files#3.5: the item itself is scanned as chosen: the package rule (2.4) applies only to what is inside it, and a hidden folder chosen is scanned")
    func chosenItemIgnoresHiddenAndPackageRules() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make([".config/a.md", ".config/.hid.md", ".config/Inner.bundle/x.md", "Tool.app/Contents/Inner.bundle/x.md", "Tool.app/Contents/README.md", ".notes.md"])
        let config = try await scanOK(sandbox.url(".config"), clause: "3.5")
        // 2.12: the hidden file inside the chosen folder is listed too; Finder's order puts `.hid.md` before `a.md`.
        #expect(config.kind == .folder && flatten(config.items) == [".hid.md", "a.md"], "clause 3.5: expected a folder tree listing [.hid.md, a.md], got \(config.kind) \(flatten(config.items))")
        let app = try await scanOK(sandbox.url("Tool.app"), clause: "3.5")
        #expect(flatten(app.items) == ["Contents", "Contents/README.md"], "clause 3.5: expected [Contents, Contents/README.md], got \(flatten(app.items))")
    }

    // clear-clause: project-files#3.5
    @Test("project-files#3.5: example, .notes.md and .config")
    func example35a() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make([".notes.md", ".config/a.md"])
        let file = try await scanOK(sandbox.url(".notes.md"), clause: "3.5")
        #expect(file.kind == .singleFile, "clause 3.5: expected kind .singleFile, got \(file.kind)")
        #expect(flatten(file.items) == [".notes.md"], "clause 3.5: expected [.notes.md], got \(flatten(file.items))")
        let folder = try await scanOK(sandbox.url(".config"), clause: "3.5")
        #expect(folder.kind == .folder, "clause 3.5: expected kind .folder, got \(folder.kind)")
        #expect(flatten(folder.items) == ["a.md"], "clause 3.5: expected [a.md], got \(flatten(folder.items))")
    }

    // clear-clause: project-files#3.5
    @Test("project-files#3.5: example, Tool.app holding Contents/README.md")
    func example35b() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["Tool.app/Contents/README.md"])
        let tree = try await scanOK(sandbox.url("Tool.app"), clause: "3.5")
        #expect(tree.kind == .folder, "clause 3.5: expected kind .folder, got \(tree.kind)")
        #expect(flatten(tree.items) == ["Contents", "Contents/README.md"], "clause 3.5: expected [Contents, Contents/README.md], got \(flatten(tree.items))")
    }

    // clear-clause: project-files#3.5
    @Test("project-files#3.5: example, x.md that is a folder holding a.md")
    func example35c() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["x.md/a.md"])
        let tree = try await scanOK(sandbox.url("x.md"), clause: "3.5")
        #expect(tree.kind == .folder, "clause 3.5: expected kind .folder, got \(tree.kind)")
        #expect(flatten(tree.items) == ["a.md"], "clause 3.5: expected [a.md], got \(flatten(tree.items))")
    }

    // clear-clause: project-files#3.5
    @Test("project-files#3.5: example, a link to a Markdown file elsewhere")
    func example35d() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.makeOutside()
        try sandbox.make(["link.md → \(sandbox.outside.path)/out.md"])
        let tree = try await scanOK(sandbox.url("link.md"), clause: "3.5")
        #expect(tree.kind == .singleFile, "clause 3.5: expected kind .singleFile, got \(tree.kind)")
        #expect(tree.root.path == sandbox.root.path, "clause 3.5: expected root \(sandbox.root.path), got \(tree.root.path)")
        #expect(flatten(tree.items) == ["link.md"], "clause 3.5: expected [link.md], got \(flatten(tree.items))")
        #expect(tree.name == "link.md", "clause 3.5: expected name link.md, got \(tree.name)")
        #expect(tree.firstFile?.url.path == sandbox.root.path + "/link.md", "clause 3.5: expected URL path \(sandbox.root.path)/link.md, got \(String(describing: tree.firstFile?.url.path))")
    }

    // clear-clause: project-files#3.5
    @Test("project-files#3.5: example, a link to a folder holding a.md")
    func example35e() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let q = sandbox.parent.appendingPathComponent("Q")
        try FileManager.default.createDirectory(at: q, withIntermediateDirectories: true)
        try "# a\n".write(to: q.appendingPathComponent("a.md"), atomically: true, encoding: .utf8)
        try sandbox.make(["proj → \(q.path)"])
        let tree = try await scanOK(sandbox.url("proj"), clause: "3.5")
        #expect(tree.kind == .folder, "clause 3.5: expected kind .folder, got \(tree.kind)")
        #expect(tree.root.path == sandbox.root.path + "/proj", "clause 3.5: expected root \(sandbox.root.path)/proj, got \(tree.root.path)")
        #expect(flatten(tree.items) == ["a.md"], "clause 3.5: expected [a.md], got \(flatten(tree.items))")
        #expect(tree.firstFile?.url.path == sandbox.root.path + "/proj/a.md", "clause 3.5: expected URL path \(sandbox.root.path)/proj/a.md, got \(String(describing: tree.firstFile?.url.path))")
    }

    // clear-clause: project-files#3.5
    @Test("project-files#3.5: example, a dangling link gives .notFound")
    func example35f() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["gone.md → \(sandbox.parent.path)/Q/missing.md"])
        let result = await scanResult(sandbox.url("gone.md"))
        #expect(result.failure == .notFound, "clause 3.5: expected .notFound, got \(result)")
    }

    // clear-clause: project-files#3.5
    @Test("project-files#3.5: example, a Markdown file with permissions 000 is still a single-file tree")
    func example35g() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["locked.md"])
        let effective = try sandbox.lock("locked.md")
        #expect(effective, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let tree = try await scanOK(sandbox.url("locked.md"), clause: "3.5")
        #expect(tree.kind == .singleFile, "clause 3.5: expected kind .singleFile, got \(tree.kind)")
        #expect(flatten(tree.items) == ["locked.md"], "clause 3.5: expected [locked.md], got \(flatten(tree.items))")
    }
}

import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#4: the project's name", .timeLimit(.minutes(1)))
struct ProjectNameTests {

    /// Scans a folder named `rootName` made from `entries` and returns the project's name.
    private func nameOf(_ entries: [String], contents: [String: String] = [:], rootName: String = "Fallback", clause: String,
                        sourceLocation: SourceLocation = #_sourceLocation) async throws -> String {
        let sandbox = try Sandbox(name: rootName)
        defer { sandbox.cleanup() }
        try sandbox.make(entries, contents: contents)
        return try await scanOK(sandbox.root, clause: clause, sourceLocation: sourceLocation).name
    }

    private func readmeName(_ text: String, extra: [String] = [], clause: String, sourceLocation: SourceLocation = #_sourceLocation) async throws -> String {
        try await nameOf(["README.md"] + extra, contents: ["README.md": text], clause: clause, sourceLocation: sourceLocation)
    }

    // MARK: 4.1 sources

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: the README's first level-one heading comes first, then workspace, project, Package.swift, package.json, the folder")
    func sourcesInOrder() async throws {
        let all = ["README.md", "Tools.xcworkspace/", "App.xcodeproj/", "Package.swift", "package.json"]
        let contents = ["README.md": "# From README\n", "Package.swift": "Package(name: \"FromSwift\")", "package.json": "{\"name\": \"from-json\"}"]
        var remaining = all
        let expected = ["From README", "Tools", "App", "FromSwift", "from-json", "Fallback"]
        for want in expected {
            let actual = try await nameOf(remaining, contents: contents, clause: "4.1")
            #expect(actual == want, "clause 4.1: with \(remaining): expected \(want), got \(actual)")
            if !remaining.isEmpty { remaining.removeFirst() }
        }
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: a README is README.md or README.markdown in any letter case, first in Finder order")
    func readmeVariants() async throws {
        for name in ["readme.md", "Readme.MD", "README.markdown", "readme.MARKDOWN"] {
            let actual = try await nameOf([name], contents: [name: "# Title\n"], clause: "4.1")
            #expect(actual == "Title", "clause 4.1: \(name): expected Title, got \(actual)")
        }
        let both = ["README.md", "README.markdown"]
        let first = both.sorted(by: finderLess)[0]
        let second = both.sorted(by: finderLess)[1]
        let actual = try await nameOf(both, contents: [first: "# First\n", second: "# Second\n"], clause: "4.1")
        #expect(actual == "First", "clause 4.1: expected the README first in Finder order (\(first)) to name it: First, got \(actual)")
        let notReadme = try await nameOf(["READMEs.md", "README-2.md", "my README.md", "README.txt"],
                                         contents: ["READMEs.md": "# No\n", "README-2.md": "# No\n", "my README.md": "# No\n", "README.txt": "# No\n"], clause: "4.1")
        #expect(notReadme == "Fallback", "clause 4.1: files that aren't named README must not name the project: expected Fallback, got \(notReadme)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: the first workspace in Finder order, else the first project, without the extension")
    func xcodeOrder() async throws {
        let workspaces = ["Work 10.xcworkspace", "Work 2.xcworkspace"]
        let a = try await nameOf(workspaces.map { $0 + "/" } + ["Aaa.xcodeproj/"], clause: "4.1")
        #expect(a == "Work 2", "clause 4.1: expected Work 2 (first workspace, numbers by value), got \(a)")
        let projects = ["Proj 10.xcodeproj", "proj 2.xcodeproj", "Zed.xcodeproj"]
        let b = try await nameOf(projects.map { $0 + "/" }, clause: "4.1")
        #expect(b == "proj 2", "clause 4.1: expected proj 2 (first project in Finder order), got \(b)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: Package.swift name must come straight after Package(")
    func packageSwiftStraightAfter() async throws {
        let late = "// name: \"Comment\"\nlet package = Package(\n    platforms: [.macOS(.v15)],\n    targets: [.target(name: \"Target\")])"
        let a = try await nameOf(["Package.swift"], contents: ["Package.swift": late], clause: "4.1")
        #expect(a == "Fallback", "clause 4.1: a name: that is not straight after Package( must not count: expected Fallback, got \(a)")
        let b = try await nameOf(["Package.swift"], contents: ["Package.swift": "let package = Package(name: \"Solo\", targets: [])"], clause: "4.1")
        #expect(b == "Solo", "clause 4.1: expected Solo, got \(b)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: package.json name is the top-level \"name\" string")
    func packageJSONTopLevel() async throws {
        let nestedFirst = "{\"scripts\": {\"name\": \"nested\"}, \"author\": {\"name\": \"Bob\"}, \"name\": \"top\"}"
        let a = try await nameOf(["package.json"], contents: ["package.json": nestedFirst], clause: "4.1")
        #expect(a == "top", "clause 4.1: expected top, got \(a)")
        let onlyNested = "{\"author\": {\"name\": \"Bob\"}}"
        let b = try await nameOf(["package.json"], contents: ["package.json": onlyNested], clause: "4.1")
        #expect(b == "Fallback", "clause 4.1: a nested name must not count: expected Fallback, got \(b)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: must not look inside subfolders")
    func doesNotLookInSubfolders() async throws {
        let actual = try await nameOf(
            ["docs/README.md", "docs/Sub.xcodeproj/", "docs/Sub.xcworkspace/", "docs/Package.swift", "docs/package.json", "a.md"],
            contents: ["docs/README.md": "# Docs\n", "docs/Package.swift": "Package(name: \"SubPkg\")", "docs/package.json": "{\"name\": \"sub-json\"}"],
            rootName: "MyNotes", clause: "4.1")
        #expect(actual == "MyNotes", "clause 4.1: expected MyNotes, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: must not give an empty name")
    func neverEmpty() async throws {
        let cases: [(entries: [String], contents: [String: String])] = [
            (["README.md"], ["README.md": ""]),
            (["README.md"], ["README.md": "# \n"]),
            (["README.md"], ["README.md": "# ![x](y.png)\n"]),
            (["Package.swift"], ["Package.swift": "Package(name: \"\")"]),
            (["package.json"], ["package.json": "{\"name\": \"\"}"]),
            (["package.json"], ["package.json": "not json"]),
        ]
        for c in cases {
            let actual = try await nameOf(c.entries, contents: c.contents, rootName: "Folder X", clause: "4.1")
            #expect(!actual.isEmpty, "clause 4.1: \(c.contents): expected a non-empty name, got an empty one")
            #expect(actual == "Folder X", "clause 4.1: \(c.contents): expected the folder's name Folder X, got \(actual)")
        }
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, README titled Markdown Studio and an Xcode project")
    func example41a() async throws {
        let actual = try await nameOf(["README.md", "MarkdownStudio.xcodeproj/"], contents: ["README.md": "# Markdown Studio\nText\n"], clause: "4.1")
        #expect(actual == "Markdown Studio", "clause 4.1: expected Markdown Studio, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, no README and MarkdownStudio.xcodeproj")
    func example41b() async throws {
        let actual = try await nameOf(["MarkdownStudio.xcodeproj/"], clause: "4.1")
        #expect(actual == "MarkdownStudio", "clause 4.1: expected MarkdownStudio, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, Tools.xcworkspace and App.xcodeproj")
    func example41c() async throws {
        let actual = try await nameOf(["Tools.xcworkspace/", "App.xcodeproj/"], clause: "4.1")
        #expect(actual == "Tools", "clause 4.1: expected Tools, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, only Package.swift")
    func example41d() async throws {
        let actual = try await nameOf(["Package.swift"], contents: ["Package.swift": "let package = Package(\n    name: \"CLEARViewUnits\","], clause: "4.1")
        #expect(actual == "CLEARViewUnits", "clause 4.1: expected CLEARViewUnits, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, only package.json")
    func example41e() async throws {
        let actual = try await nameOf(["package.json"], contents: ["package.json": "{\"version\": \"1.0.0\", \"name\": \"spec-site\"}"], clause: "4.1")
        #expect(actual == "spec-site", "clause 4.1: expected spec-site, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, /tmp/MyNotes holding only a.md")
    func example41f() async throws {
        let actual = try await nameOf(["a.md"], rootName: "MyNotes", clause: "4.1")
        #expect(actual == "MyNotes", "clause 4.1: expected MyNotes, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, README with no level-one heading and App.xcodeproj")
    func example41g() async throws {
        let actual = try await nameOf(["README.md", "App.xcodeproj/"], contents: ["README.md": "Just words.\n## Sub\n"], clause: "4.1")
        #expect(actual == "App", "clause 4.1: expected App, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, docs/README.md titled Docs in /tmp/MyNotes")
    func example41h() async throws {
        let actual = try await nameOf(["docs/README.md"], contents: ["docs/README.md": "# Docs\n"], rootName: "MyNotes", clause: "4.1")
        #expect(actual == "MyNotes", "clause 4.1: expected MyNotes, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, README.markdown before README.md in Finder's order")
    func example41i() async throws {
        let a = try await nameOf(["README.markdown", "README.md"], contents: ["README.markdown": "# First\n", "README.md": "# Second\n"], clause: "4.1")
        #expect(a == "First", "clause 4.1: expected First, got \(a)")
        let b = try await nameOf(["README.markdown", "README.md"], contents: ["README.markdown": "Text only\n", "README.md": "# Second\n"], rootName: "MyNotes", clause: "4.1")
        #expect(b == "MyNotes", "clause 4.1: only the first README counts: expected MyNotes, got \(b)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, Package.swift without a name straight after Package(")
    func example41j() async throws {
        let text = "let package = Package(\n    platforms: [.macOS(.v15)],\n    targets: [.target(name: \"Lib\")])"
        let actual = try await nameOf(["Package.swift"], contents: ["Package.swift": text], rootName: "MyNotes", clause: "4.1")
        #expect(actual == "MyNotes", "clause 4.1: expected MyNotes, got \(actual)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, a symbolic link README and a hidden README don't count")
    func example41k() async throws {
        let a = try await nameOf(["docs/intro.md", "README.md → docs/intro.md", "App.xcodeproj/"], contents: ["docs/intro.md": "# Linked\n"], clause: "4.1")
        #expect(a == "App", "clause 4.1: a symlinked README must not name the project: expected App, got \(a)")
        let b = try await nameOf([".README.md"], contents: [".README.md": "# Hidden\n"], rootName: "MyNotes", clause: "4.1")
        #expect(b == "MyNotes", "clause 4.1: a hidden README must not name the project: expected MyNotes, got \(b)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, X.XCODEPROJ counts, a plain file Fake.xcodeproj doesn't")
    func example41l() async throws {
        let a = try await nameOf(["X.XCODEPROJ/"], clause: "4.1")
        #expect(a == "X", "clause 4.1: expected X, got \(a)")
        let b = try await nameOf(["Fake.xcodeproj"], contents: ["Fake.xcodeproj": "text"], rootName: "MyNotes", clause: "4.1")
        #expect(b == "MyNotes", "clause 4.1: a regular file must not count as a project: expected MyNotes, got \(b)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, an unreadable README gives no name and the next source names the project")
    func example41m() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["README.md", "App.xcodeproj/"], contents: ["README.md": "# Locked\n"])
        let effective = try sandbox.lock("README.md")
        #expect(effective, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let tree = try await scanOK(sandbox.root, clause: "4.1")
        #expect(tree.name == "App", "clause 4.1: expected App, got \(tree.name)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: example, MyPackage( is not Package(, and escapes in the name are undone")
    func example41n() async throws {
        let a = try await nameOf(["Package.swift"], contents: ["Package.swift": "let package = MyPackage(name: \"Wrong\")"], rootName: "MyNotes", clause: "4.1")
        #expect(a == "MyNotes", "clause 4.1: expected MyNotes, got \(a)")
        let b = try await nameOf(["Package.swift"], contents: ["Package.swift": "Package(name: \"a\\\"b\")"], clause: "4.1")
        #expect(b == "a\"b", "clause 4.1: expected a\"b, got \(b)")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: README, Package.swift and package.json count only as regular files, projects only as folders")
    func onlyRightKinds() async throws {
        // Each case gets a fresh folder, so no two entries share a name.
        let cases: [(label: String, entries: (Sandbox) -> [String], contents: [String: String])] = [
            ("README.md as a folder", { _ in ["README.md/a.md"] }, [:]),
            ("package.json as a folder", { _ in ["package.json/x.txt", "a.md"] }, [:]),
            ("Package.swift as a folder", { _ in ["Package.swift/y.txt", "a.md"] }, [:]),
            ("hidden Package.swift", { _ in [".Package.swift"] }, [".Package.swift": "Package(name: \"Hidden\")"]),
            ("Package.swift as a symbolic link", { sb in ["Package.swift → \(sb.outside.path)/pkg.txt"] }, [:]),
            ("workspace as a symbolic link", { sb in ["Linked.xcworkspace → \(sb.outside.path)"] }, [:]),
            ("project as a plain file", { _ in ["Gap.xcodeproj"] }, [:]),
        ]
        for c in cases {
            let sandbox = try Sandbox(name: "MyNotes")
            defer { sandbox.cleanup() }
            try sandbox.makeOutside()
            try "Package(name: \"Outside\")".write(to: sandbox.outside.appendingPathComponent("pkg.txt"), atomically: true, encoding: .utf8)
            try sandbox.make(c.entries(sandbox), contents: c.contents)
            let tree = try await scanOK(sandbox.root, clause: "4.1")
            #expect(tree.name == "MyNotes", "clause 4.1: \(c.label): expected MyNotes, got \(tree.name)")
        }
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: property: the name agrees with the oracle on 150 generated projects")
    func propertyName() async {
        let seed = AuditSeed.current()
        var generator = ProjectNameGenerator(seed: seed)
        var failures: [String] = []
        for index in 0..<150 {
            let c = generator.next()
            let rootName = "Proj Folder \(index)"
            do {
                let sandbox = try Sandbox(name: rootName)
                defer { sandbox.cleanup() }
                try sandbox.make(c.decoyFolders)
                for (name, text) in c.decoyFiles { try sandbox.writeFile(name, text) }
                var locksWork = true
                for (name, entry) in c.entries {
                    switch entry {
                    case .file(let text): try sandbox.writeFile(name, text)
                    case .unreadableFile:
                        try sandbox.writeFile(name, "# Locked\n")
                        if try !sandbox.lock(name) { locksWork = false }
                    case .folder: try sandbox.make([name + "/"])
                    case .link(let target): try sandbox.make(["\(name) → \(target)"])
                    }
                }
                if !locksWork { failures.append("case \(index): instrument fault: permissions 000 do not stop reading here"); continue }
                let result = await scanResult(sandbox.root)
                guard let tree = result.success else { failures.append("case \(index): scan failed \(result)"); continue }
                let expected = ProjectNameOracle.name(entries: c.entries, folderName: rootName)
                if tree.name != expected { failures.append("case \(index): expected \(expected.debugDescription), got \(tree.name.debugDescription); entries \(c.entries.keys.sorted())") }
                if tree.name.isEmpty { failures.append("case \(index): empty name") }
            } catch {
                failures.append("case \(index): instrument fault: \(error)")
            }
        }
        #expect(failures.isEmpty, "clause 4.1 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#4.1
    @Test("project-files#4.1: fuzz: random README, Package.swift and package.json never crash and never give an empty name")
    func fuzzNameSources() async {
        let seed = AuditSeed.current()
        var rng = SplitMix64(seed: seed)
        let pool = ["#", " ", "\t", "\n", "<h1>", "</h1>", "<h1", "[", "](", ")", "![", "*", "`", "```", "name", "\"", ":", "{", "}", "Package(", "x", "é", "日本", "<", ">", "\r\n", "\\"]
        func noise() -> String { (0..<rng.int(0...40)).map { _ in rng.pick(pool) }.joined() }
        var failures: [String] = []
        for index in 0..<120 {
            do {
                let sandbox = try Sandbox(name: "Fuzz \(index)")
                defer { sandbox.cleanup() }
                try sandbox.writeFile("README.md", noise())
                try sandbox.writeFile("Package.swift", "Package(" + noise())
                try sandbox.writeFile("package.json", "{" + noise())
                if rng.chance(30) { try sandbox.writeBytes("README.markdown", (0..<rng.int(0...60)).map { _ in UInt8(truncatingIfNeeded: rng.next()) }) }
                let result = await scanResult(sandbox.root)
                guard let tree = result.success else { failures.append("case \(index): scan failed \(result)"); continue }
                if tree.name.isEmpty { failures.append("case \(index): empty name") }
            } catch {
                failures.append("case \(index): instrument fault: \(error)")
            }
        }
        #expect(failures.isEmpty, "clause 4.1 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // MARK: 4.2 the heading

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: heading rules, a # heading may be indented up to three spaces and needs a space or tab after #")
    func headingRules() async throws {
        let cases: [(text: String, expected: String)] = [
            ("#\tTab\n", "Tab"), ("   # Three\n", "Three"), ("    # Four spaces is code\n# Real\n", "Real"),
            ("## Two\n#Hash\n####### Seven\n# One\n", "One"), ("text\n\n# After text\n", "After text"),
            ("# First\n# Second\n", "First"), ("# `code` and *emph* and **strong**\n", "code and emph and strong"),
            ("#    Many     spaces   \n", "Many spaces"),
        ]
        for c in cases {
            let actual = try await readmeName(c.text, clause: "4.2")
            #expect(actual == c.expected, "clause 4.2: \(c.text.debugDescription): expected \(c.expected), got \(actual)")
        }
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: a heading whose text is empty gives no name, and the next source is used")
    func emptyHeadingFallsThrough() async throws {
        let actual = try await readmeName("# ![logo](l.png)\n# Second\n", extra: ["App.xcodeproj/"], clause: "4.2")
        #expect(actual == "App", "clause 4.2: expected App (next source), got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, an HTML h1 after a paragraph of HTML")
    func example42a() async throws {
        let actual = try await readmeName("<p align=\"center\"><img src=\"icon.png\"></p>\n<h1 align=\"center\">Markdown Studio</h1>\n", clause: "4.2")
        #expect(actual == "Markdown Studio", "clause 4.2: expected Markdown Studio, got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, a heading inside a fenced code block is skipped")
    func example42b() async throws {
        let actual = try await readmeName("```sh\n# install\n```\n# Real Title", clause: "4.2")
        #expect(actual == "Real Title", "clause 4.2: expected Real Title, got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, a closing run of #s is removed")
    func example42c() async throws {
        let actual = try await readmeName("## Overview\n# CLEARView ##", clause: "4.2")
        #expect(actual == "CLEARView", "clause 4.2: expected CLEARView, got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, emphasis, a link and an image")
    func example42d() async throws {
        let actual = try await readmeName("# **Spec** [Viewer](https://example.com) ![badge](b.svg)", clause: "4.2")
        #expect(actual == "Spec Viewer", "clause 4.2: expected Spec Viewer, got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, #NoSpace is not a heading")
    func example42e() async throws {
        let actual = try await readmeName("#NoSpace\n# Name", clause: "4.2")
        #expect(actual == "Name", "clause 4.2: expected Name, got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, an h1 that ends on a later line")
    func example42f() async throws {
        let actual = try await readmeName("<h1>\n  Multi line\n</h1>", clause: "4.2")
        #expect(actual == "Multi line", "clause 4.2: expected Multi line, got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, a heading that is only an image gives the folder's name")
    func example42g() async throws {
        let actual = try await readmeName("# ![logo](l.png)", clause: "4.2")
        #expect(actual == "Fallback", "clause 4.2: expected Fallback, got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, # C#, a tab after #, and an upper-case H1 indented")
    func example42h() async throws {
        for (text, want) in [("# C#", "C#"), ("#\tTabbed", "Tabbed"), ("   <H1>Name</H1>", "Name")] {
            let actual = try await readmeName(text, clause: "4.2")
            #expect(actual == want, "clause 4.2: \(text.debugDescription): expected \(want), got \(actual)")
        }
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, tilde fences and longer fences")
    func example42i() async throws {
        for text in ["~~~\n# not this\n~~~\n# Yes", "````\n```\n# not this\n````\n# Yes"] {
            let actual = try await readmeName(text, clause: "4.2")
            #expect(actual == "Yes", "clause 4.2: \(text.debugDescription): expected Yes, got \(actual)")
        }
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, an h1 that doesn't start its line is not a heading")
    func example42j() async throws {
        let actual = try await readmeName("<div><h1>Nested</h1></div>\n# Later", clause: "4.2")
        #expect(actual == "Later", "clause 4.2: expected Later, got \(actual)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: a # alone on its line is an empty heading, a fence left open runs to the end, a closing run needs a space")
    func headingEdges() async throws {
        let a = try await readmeName("#\n# Second\n", extra: ["App.xcodeproj/"], clause: "4.2")
        #expect(a == "App", "clause 4.2: a lone # is an empty heading giving no name: expected App, got \(a)")
        let b = try await readmeName("```\n# never closed\n", clause: "4.2")
        #expect(b == "Fallback", "clause 4.2: an open fence ends at the end of the file: expected Fallback, got \(b)")
        let c = try await readmeName("# Title ###\n", clause: "4.2")
        #expect(c == "Title", "clause 4.2: expected Title, got \(c)")
        let d = try await readmeName("<h1x>Not</h1x>\n# Yes\n", clause: "4.2")
        #expect(d == "Yes", "clause 4.2: <h1x> is not an h1: expected Yes, got \(d)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: example, a run with text after it doesn't close the fenced block")
    func example42k() async throws {
        let actual = try await readmeName("```\n# a\n``` text\n# b\n```\n# Real", clause: "4.2")
        #expect(actual == "Real", "clause 4.2: expected Real, got \(actual)")
        let spaced = try await readmeName("```\n# a\n```  \t\n# Real", clause: "4.2")
        #expect(spaced == "Real", "clause 4.2: a closing run followed by spaces or tabs closes the block: expected Real, got \(spaced)")
    }

    // clear-clause: project-files#4.2
    @Test("project-files#4.2: property: the heading text agrees with the oracle on 150 generated READMEs")
    func propertyHeading() async {
        let seed = AuditSeed.current()
        var rng = SplitMix64(seed: seed)
        var failures: [String] = []
        for index in 0..<150 {
            let text = ReadmeGenerator.text(&rng, valid: false)
            do {
                let sandbox = try Sandbox(name: "Readme \(index)")
                defer { sandbox.cleanup() }
                try sandbox.writeFile("README.md", text)
                let result = await scanResult(sandbox.root)
                guard let tree = result.success else { failures.append("case \(index): scan failed \(result)"); continue }
                let heading = ProjectNameOracle.readmeHeading(text) ?? ""
                let expected = heading.isEmpty ? "Readme \(index)" : heading
                if tree.name != expected { failures.append("case \(index): expected \(expected.debugDescription), got \(tree.name.debugDescription) for \(text.debugDescription)") }
            } catch {
                failures.append("case \(index): instrument fault: \(error)")
            }
        }
        #expect(failures.isEmpty, "clause 4.2 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // MARK: 4.3 single file

    // clear-clause: project-files#4.3
    @Test("project-files#4.3: a single Markdown file names the tree after the file, whatever sits beside it")
    func singleFileNamedAfterFile() async throws {
        let sandbox = try Sandbox(name: "Folder Name")
        defer { sandbox.cleanup() }
        try sandbox.make(["README.md", "App.xcodeproj/", "Package.swift", "Spec.MARKDOWN"], contents: ["README.md": "# From README\n", "Package.swift": "Package(name: \"P\")"])
        let tree = try await scanOK(sandbox.url("Spec.MARKDOWN"), clause: "4.3")
        #expect(tree.name == "Spec.MARKDOWN", "clause 4.3: expected Spec.MARKDOWN, got \(tree.name)")
    }

    // clear-clause: project-files#4.3
    @Test("project-files#4.3: example, scan(/tmp/P/notes.md)")
    func example43() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.make(["notes.md"])
        let tree = try await scanOK(sandbox.url("notes.md"), clause: "4.3")
        #expect(tree.name == "notes.md", "clause 4.3: expected notes.md, got \(tree.name)")
    }
}

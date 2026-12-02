import Foundation

/// Generated sources for a project's name (4.1, 4.2): entries directly in the scanned folder (some of which must not
/// count), plus decoys in a subfolder that must never count.
struct ProjectNameCase {
    var entries: [String: ProjectNameOracle.Entry] = [:]
    var decoyFiles: [String: String] = [:]
    var decoyFolders: [String] = []
}

enum ReadmeGenerator {
    static let preludes = [
        "Intro text", "", "## Overview", "#NoSpace", "<p align=\"center\"><img src=\"icon.png\"></p>",
        "```sh\n# install\n```", "```\n<h1>Fenced</h1>\n```", "    # Indented code", "####### seven", "![badge](b.svg)",
        "```\n# a\n``` text\n# b\n```", "```\n# c\n``` \t", "~~~~\n# d\n~~~~~  ", "~~~\n# e\n~~~ x\n# f\n~~~", "~~~\n# not this\n~~~", "````\n```\n# not this\n````", "<div><h1>Nested</h1></div>", "<h1x>Not</h1x>",
    ]
    static let headings = [
        "# Title One", "# **Spec** [Viewer](https://example.com) ![badge](b.svg)", "<h1 align=\"center\">Html Title</h1>",
        "<h1>\n  Multi line\n</h1>", "#\tTab Title", "   # Indented Title", "# CLEARView ##", "# `code` name",
        "#   Spaced    out   ", "# C#", "   <H1>Name H</H1>", "# C# ###",
    ]
    static let emptyHeading = "# ![logo](l.png)"
    static let emptyHeadings = ["# ![logo](l.png)", "#", "# ##"]

    static func text(_ rng: inout SplitMix64, valid: Bool) -> String {
        var lines: [String] = []
        for _ in 0..<rng.int(0...3) { lines.append(rng.pick(preludes)) }
        let pool = valid ? headings : headings + emptyHeadings
        for _ in 0..<rng.int(0...2) { lines.append(rng.pick(pool)) }
        if valid, (ProjectNameOracle.readmeHeading(lines.joined(separator: "\n")) ?? "").isEmpty {
            lines.append("# Added Title")
        }
        for _ in 0..<rng.int(0...3) { lines.append(rng.pick(preludes + pool)) }
        return lines.joined(separator: "\n") + "\n"
    }
}

struct ProjectNameGenerator {
    var rng: SplitMix64
    init(seed: UInt64) { rng = SplitMix64(seed: seed) }

    static let jsonVariants = [
        "{\"name\": \"spec-site\", \"version\": \"1.0.0\"}", "{\"version\": \"1.0.0\", \"name\": \"site 2\"}",
        "{\"author\": {\"name\": \"Bob\"}, \"version\": \"1\"}", "{\"name\": \"\"}", "{ not json",
        "{\"scripts\": {\"name\": \"nested\"}, \"name\": \"top\"}",
    ]
    static let packageVariants = [
        "import PackageDescription\nlet package = Package(\n    name: \"CLEARViewUnits\",\n    targets: [])",
        "let package = Package(name: \"Solo\")", "import PackageDescription\n",
        "let package = Package(\n    name: \"\",\n    targets: [])",
        "let package = Package(  \n\n   name:   \"Spaced Out\" ,\n targets: [])",
        "let package = MyPackage(name: \"Wrong\")", "let package = Package(name: \"a\\\"b\")",
        "let package = Package(name: \"back\\\\slash\")",
    ]

    mutating func next() -> ProjectNameCase {
        var c = ProjectNameCase()
        let readmeNames = ["README.md", "README.markdown", "readme.md", "Readme.MARKDOWN"]
        var chosen: [String] = []
        for _ in 0..<rng.pick([0, 0, 1, 1, 2]) {
            let n = rng.pick(readmeNames)
            if !chosen.contains(where: { $0.lowercased() == n.lowercased() }) { chosen.append(n) }
        }
        for n in chosen {
            c.entries[n] = rng.chance(20) ? .unreadableFile : .file(ReadmeGenerator.text(&rng, valid: false))
        }
        for _ in 0..<rng.pick([0, 0, 1, 2]) {
            let n = rng.pick(["Tools", "App Suite", "Work 2", "Work 10"]) + rng.pick([".xcworkspace", ".XCWORKSPACE", ".xcWorkspace"])
            if !c.entries.keys.contains(where: { $0.lowercased() == n.lowercased() }) { c.entries[n] = .folder }
        }
        for _ in 0..<rng.pick([0, 1, 1, 2]) {
            let n = rng.pick(["App", "MarkdownStudio", "Proj 3", "Proj 12"]) + rng.pick([".xcodeproj", ".xcodeproj", ".XCODEPROJ"])
            if !c.entries.keys.contains(where: { $0.lowercased() == n.lowercased() }) { c.entries[n] = .folder }
        }
        if rng.chance(40) { c.entries["Package.swift"] = .file(rng.pick(Self.packageVariants)) }
        if rng.chance(40) { c.entries["package.json"] = .file(rng.pick(Self.jsonVariants)) }
        // Entries that must not count: wrong kind, hidden, or a symbolic link.
        if rng.chance(40) { c.entries["Fake.xcodeproj"] = .file("not a folder") }
        if rng.chance(30) { c.entries["Fake.xcworkspace"] = .file("not a folder") }
        if rng.chance(30) { c.entries[".README.md"] = .file("# Hidden\n") }
        if rng.chance(30) { c.entries[".Hidden.xcodeproj"] = .folder }
        if rng.chance(30) { c.entries[".Package.swift"] = .file("Package(name: \"HiddenPkg\")") }
        if !chosen.contains(where: { $0.lowercased() == "readme.md" }) && rng.chance(40) { c.entries["README.md"] = .link("docs/intro.md") }
        if c.entries["Package.swift"] == nil && rng.chance(30) { c.entries["Package.swift"] = .link("docs/Intro.swift") }
        if c.entries["package.json"] == nil && rng.chance(30) { c.entries["package.json"] = .link("docs/intro.json") }
        if rng.chance(15) { c.entries["Linked.xcodeproj"] = .link("docs") }
        c.decoyFiles["docs/intro.md"] = "# Linked\n"
        c.decoyFiles["docs/Intro.swift"] = "let package = Package(name: \"LinkedPkg\")"
        c.decoyFiles["docs/intro.json"] = "{\"name\": \"linked-json\"}"
        if rng.chance(50) {
            c.decoyFiles["docs/README.md"] = "# Decoy\n"
            c.decoyFiles["docs/Package.swift"] = "let package = Package(name: \"DecoyPkg\")"
            c.decoyFiles["docs/package.json"] = "{\"name\": \"decoy-json\"}"
            c.decoyFolders = ["docs/Decoy.xcodeproj/", "docs/Decoy.xcworkspace/"]
        }
        c.entries["a.md"] = .file("# a\n")
        return c
    }
}

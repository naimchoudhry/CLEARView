import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract

// Clause 5.9: CLEAR's folders get symbols of their own, through `ViewerWindowUnit.folderSymbol`. The sidebar's use of
// them is a hand check at the end.

private let exampleFiles = ["clear/rules.md", "clear/deltas/C-1.md", "clear/roles/builder.md", "docs/hand-checks.md",
                            "docs/clear-rewrite-notes/a.md", "specs/policies/web-content-safety/requirements.md",
                            "specs/viewer-window/requirements.md", "specs/viewer-window/deltas/CV-1-add.md",
                            "specs/viewer-window/findings/CV-5-3.md", "vendor/README.md"]

private let exampleSymbols: [String: String] = [
    "clear": "checkmark.seal", "clear/deltas": "triangle", "specs/viewer-window/deltas": "triangle", "clear/roles": "person.2",
    "docs": "book.closed", "docs/clear-rewrite-notes": "note.text", "specs": "square.stack.3d.up", "specs/policies": "shield",
    "specs/policies/web-content-safety": "list.bullet.clipboard", "specs/viewer-window": "list.bullet.clipboard",
    "specs/viewer-window/findings": "text.magnifyingglass", "vendor": "folder",
]

private func tree(_ files: [String]) -> ProjectTree {
    TreeOracle.folderTree(root: url("/tmp/P"), name: "P", files: files)
}

private func symbol(_ path: String, _ tree: ProjectTree) -> String { ViewerWindowUnit.folderSymbol(path, in: tree) }

// clear-clause: viewer-window#5.9
@Test("viewer-window#5.9: in a tree listing clear/rules.md, CLEAR's folders have their own symbols and vendor keeps folder")
func symbolsExample() {
    let t = tree(exampleFiles)
    let folders = Set(TreeOracle.allFolders(t.items))
    #expect(folders == Set(exampleSymbols.keys), "clause 5.9: instrument fault: expected the tree's folders \(exampleSymbols.keys.sorted()), got \(folders.sorted())")
    for (path, expected) in exampleSymbols.sorted(by: { $0.key < $1.key }) {
        let actual = symbol(path, t)
        #expect(actual == expected, "clause 5.9: \(path): expected \(expected), got \(actual)")
    }
}

// clear-clause: viewer-window#5.9
@Test("viewer-window#5.9: the same tree without clear/rules.md shows folder for every folder")
func symbolsWithoutRules() {
    let t = tree(exampleFiles.filter { $0 != "clear/rules.md" })
    let folders = TreeOracle.allFolders(t.items)
    #expect(folders.count == exampleSymbols.count, "clause 5.9: instrument fault: expected \(exampleSymbols.count) folders, got \(folders.sorted())")
    for path in exampleSymbols.keys.sorted() {
        let actual = symbol(path, t)
        #expect(actual == "folder", "clause 5.9: \(path) without clear/rules.md: expected folder, got \(actual)")
    }
}

// clear-clause: viewer-window#5.9
@Test("viewer-window#5.9: the path decides before the name, and a name ending in notes is a note in any case")
func symbolsPathBeforeName() {
    let t = tree(["clear/rules.md", "specs/deltas/a.md", "specs/release-notes/a.md", "units/a/Notes/a.md", "docs/roles/a.md", "units/clear/a.md"])
    let cases: [(String, String)] = [("specs/deltas", "list.bullet.clipboard"), ("specs/release-notes", "list.bullet.clipboard"),
                                     ("units/a/Notes", "note.text"), ("docs/roles", "folder"), ("units/clear", "folder")]
    for (path, expected) in cases {
        let actual = symbol(path, t)
        #expect(actual == expected, "clause 5.9: \(path): expected \(expected), got \(actual)")
    }
}

// clear-clause: viewer-window#5.9
@Test("viewer-window#5.9: only a clear/rules.md at the tree's top counts as a CLEAR project's")
func symbolsRulesPlace() {
    for files in [["x/clear/rules.md", "specs/a/b.md", "docs/c.md"], ["clear/other.md", "specs/a/b.md", "docs/c.md"], ["rules.md", "specs/a/b.md", "docs/c.md"]] {
        let t = tree(files)
        for path in ["clear", "docs", "specs", "specs/a", "x/clear"] {
            let actual = symbol(path, t)
            #expect(actual == "folder", "clause 5.9: tree listing \(files): \(path): expected folder, got \(actual)")
        }
    }
}

// clear-clause: viewer-window#5.9
@Test("viewer-window#5.9: only specs' own folders and specs/policies' own are specs; deeper ones go by name")
func symbolsDepth() {
    let t = tree(["clear/rules.md", "specs/s/a/b.md", "specs/s/deltas/a.md", "specs/policies/p/findings/a.md", "specs/policies/p/q/a.md", "docs/d/a.md"])
    let cases: [(String, String)] = [("specs/s", "list.bullet.clipboard"), ("specs/s/a", "folder"), ("specs/s/deltas", "triangle"),
                                     ("specs/policies/p", "list.bullet.clipboard"), ("specs/policies/p/findings", "text.magnifyingglass"),
                                     ("specs/policies/p/q", "folder"), ("docs/d", "folder")]
    for (path, expected) in cases {
        let actual = symbol(path, t)
        #expect(actual == expected, "clause 5.9: \(path): expected \(expected), got \(actual)")
    }
}

// clear-clause: viewer-window#5.9
@Test("viewer-window#5.9: property: every folder of any tree has the symbol the clause gives it")
func symbolsProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 59)
    let names = ["clear", "roles", "docs", "specs", "policies", "deltas", "findings", "notes", "Release-Notes", "a", "b", "vendor", "units", "x"]
    let fileNames = ["a.md", "rules.md", "README.md"]
    for round in 0..<200 {
        var files: [String] = []
        for _ in 0..<Int.random(in: 1...10, using: &rng) {
            let depth = Int.random(in: 0...4, using: &rng)
            files.append((0..<depth).map { _ in names.randomElement(using: &rng)! }.joined(separator: "/") + (depth > 0 ? "/" : "") + fileNames.randomElement(using: &rng)!)
        }
        if Int.random(in: 0..<3, using: &rng) == 0 { files.append("clear/rules.md") }
        let t = tree(files)
        let lists = TreeOracle.allFiles(t.items).contains { $0.relativePath == "clear/rules.md" }
        for path in TreeOracle.allFolders(t.items) {
            let expected = FolderSymbolOracle.symbol(path, listsRules: lists)
            let actual = symbol(path, t)
            #expect(actual == expected, "clause 5.9: round \(round), rules listed \(lists), \(path): expected \(expected), got \(actual), files \(files) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#5.9
@Test("viewer-window#5.9: fuzz: any path never crashes, gives one of the clause's symbols, and gives folder without clear/rules.md")
func symbolsFuzz() {
    var rng = SplitMix64.fromEnvironment(offset: 590)
    let junk = ["", "/", "//", "clear/", "/clear", "specs//a", "specs/", "a\u{0}b", "😀/notes", "日本語", "NOTES", "notes", "..", String(repeating: "specs/", count: 200)]
    let withRules = tree(exampleFiles), without = tree(["vendor/README.md"])
    for round in 0..<200 {
        let path = junk.randomElement(using: &rng)!
        let a = symbol(path, withRules), b = symbol(path, without)
        #expect(FolderSymbolOracle.everySymbol.contains(a), "clause 5.9: round \(round): path \(path.prefix(30)): expected one of the clause's symbols, got \(a) \(seedNote(rng))")
        #expect(b == "folder", "clause 5.9: round \(round): path \(path.prefix(30)) in a tree without clear/rules.md: expected folder, got \(b) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#5.9
// clear-needs: app
@Test("viewer-window#5.9: in the running app, opening CLEARView's own folder shows CLEAR's folder symbols in the sidebar, and folder on vendor",
      .disabled("NOT RUN: needs app: open CLEARView's own folder (the one with clear/rules.md) and open its folders in the sidebar: clear shows a seal with a check mark, clear/deltas a triangle, clear/roles two people, docs a closed book, specs a stack of layers, specs/policies a shield, each spec (such as specs/viewer-window) and each folder of specs/policies a clipboard with a list, each spec's deltas a triangle and findings a magnifying glass on text, a folder whose name ends in notes (such as docs/clear-rewrite-notes) a note, and vendor the plain folder icon. Then open a folder without clear/rules.md (or CLEARView's own specs folder alone): every folder shows the plain folder icon"))
func symbolsInSidebar() {}

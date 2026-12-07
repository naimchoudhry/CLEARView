import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract

// Clauses 14.1, 14.4 and 14.5: what a folder's page holds, the line about each folder, and what CLEAR's folders are
// for. 14.2 (the document) and 14.6 (the summary) have files of their own.

private let root = url("/tmp/P")

private func fileURL(_ path: String) -> URL { root.appendingPathComponent(path) }

private func page(_ detail: ViewerDetail) -> ViewerFolderPage? {
    if case .folder(let page) = detail { return page }
    return nil
}

/// The tree of CLEARView's own folder, as far as the Examples use it.
private let clearFiles = ["clear/rules.md", "clear/roles/builder.md", "clear/deltas/C-1.md", "docs/hand-checks.md", "docs/clear-rewrite-notes/a.md",
                          "specs/policies/web-content-safety/requirements.md", "specs/viewer-window/requirements.md",
                          "specs/viewer-window/deltas/CV-1-add.md", "specs/viewer-window/findings/CV-5-3.md", "vendor/README.md"]

private func clearTree(_ files: [String] = clearFiles) -> ProjectTree { TreeOracle.folderTree(root: root, name: "P", files: files) }

// MARK: 14.1

// clear-clause: viewer-window#14.1
@Test("viewer-window#14.1: a folder's page holds its path, no purpose, and an entry for each file then each folder, with its line")
func pageExample() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "specs/x.md", "specs/b/README.md"])
    h.reader.gate.set(fileURL("specs/x.md"), .success("# X\n\nText here."))
    h.reader.gate.set(fileURL("specs/b/README.md"), .success("Bee."))
    await h.model.select("specs").value
    let expected = ViewerFolderPage(relativePath: "specs", purpose: nil, entries: [
        ViewerFolderEntry(name: "x.md", relativePath: "specs/x.md", isFolder: false, summary: "Text here."),
        ViewerFolderEntry(name: "b", relativePath: "specs/b", isFolder: true, summary: "Bee."),
    ])
    #expect(h.model.detail == .folder(expected), "clause 14.1: expected \(describe(ViewerDetail.folder(expected))), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#14.1
@Test("viewer-window#14.1: a file that can't be read has the summary \"\", and the page still shows")
func pageUnreadableFile() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "specs/x.md", "specs/y.md"])
    h.reader.gate.set(fileURL("specs/x.md"), .failure(.notFound))
    h.reader.gate.set(fileURL("specs/y.md"), .success("Why."))
    await h.model.select("specs").value
    guard let shown = page(h.model.detail) else {
        Issue.record("clause 14.1: expected .folder, got \(describe(h.model.detail))")
        return
    }
    #expect(shown.entries.map(\.summary) == ["", "Why."], "clause 14.1: expected the summaries [\"\", \"Why.\"], got \(shown.entries.map(\.summary))")
    #expect(shown.entries.map(\.name) == ["x.md", "y.md"], "clause 14.1: expected both entries, got \(shown.entries.map(\.name))")
}

// clear-clause: viewer-window#14.1
@Test("viewer-window#14.1: Must not: an earlier selection's page or text shows after a later selection, whichever read finishes first")
func pageNeverAfterLaterSelection() async {
    // A folder's page whose reads are held back, then a file.
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "specs/x.md", "specs/b/README.md"])
    let x = fileURL("specs/x.md"), readme = fileURL("specs/b/README.md")
    h.reader.gate.hold(x)
    h.reader.gate.hold(readme)
    h.reader.gate.set(fileURL("a.md"), .success("A"))
    let folderTask = h.model.select("specs")
    await h.waitRead("specs/x.md", clause: "14.1")
    await h.model.select("a.md").value
    #expect(h.model.detail == h.document("a.md", text: "A"), "clause 14.1: expected \"A\" shown, got \(describe(h.model.detail))")
    h.reader.gate.release(x)
    h.reader.gate.release(readme)
    await folderTask.value
    #expect(h.model.detail == h.document("a.md", text: "A"), "clause 14.1: expected \"A\" still shown after the reads for specs returned, got \(describe(h.model.detail))")
    #expect(h.model.selection == "a.md", "clause 14.1: expected selection a.md, got \(describe(h.model.selection))")

    // A file whose read is held back, then a folder's page.
    let g = FullHarness()
    await g.openFolder(files: ["a.md", "specs/x.md"])
    let a = g.fileURL("a.md")
    g.reader.gate.set(a, .success("old A"))
    g.reader.gate.hold(a)
    let fileTask = g.model.select("a.md")
    await g.waitRead("a.md", clause: "14.1")
    await g.model.select("specs").value
    g.reader.gate.release(a)
    await fileTask.value
    #expect(page(g.model.detail)?.relativePath == "specs", "clause 14.1: expected the page of specs after a.md's read returned, got \(describe(g.model.detail))")
    #expect(g.model.selection == "specs", "clause 14.1: expected selection specs, got \(describe(g.model.selection))")

    // A page whose reads are held back, then another page.
    let k = FullHarness()
    await k.openFolder(files: ["a.md", "p/x.md", "q/y.md"])
    k.reader.gate.hold(k.fileURL("p/x.md"))
    let pTask = k.model.select("p")
    await k.waitRead("p/x.md", clause: "14.1")
    await k.model.select("q").value
    k.reader.gate.release(k.fileURL("p/x.md"))
    await pTask.value
    #expect(page(k.model.detail)?.relativePath == "q", "clause 14.1: expected the page of q after p's reads returned, got \(describe(k.model.detail))")
}

// clear-clause: viewer-window#14.1
@Test("viewer-window#14.1: while a tab shows a folder's page no file is watched")
func pageWatchesNothing() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "specs/x.md"])
    #expect(await h.waitWatched(["/tmp/P/a.md"], clause: "14.1"), "clause 14.1: instrument fault: expected to watch /tmp/P/a.md, got \(h.watcher.watchedPaths.sorted())")
    await h.model.select("specs").value
    #expect(await h.waitWatched([], clause: "14.1"), "clause 14.1: expected the model to watch nothing, got \(h.watcher.watchedPaths.sorted())")
    // A report for the file watched before changes nothing.
    let reads = h.readCount("a.md")
    _ = h.watcher.report(h.fileURL("a.md"))
    await settle(0.2)
    #expect(h.readCount("a.md") == reads, "clause 14.1: expected a.md not read again after a report for it")
    #expect(page(h.model.detail)?.relativePath == "specs", "clause 14.1: expected the page of specs to stay, got \(describe(h.model.detail))")
    await h.model.select("a.md").value
    #expect(await h.waitWatched(["/tmp/P/a.md"], clause: "14.1"), "clause 14.1: expected a.md watched again, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#14.1
@Test("viewer-window#14.1: property: every folder's page lists what it holds in the sidebar's order, with the lines the clause gives")
func pageProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 141)
    for round in 0..<80 {
        let h = FullHarness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(files: files)
        for folder in TreeOracle.allFolders(tree.items) {
            await h.model.select(folder).value
            let expected = ViewerFolderPage(relativePath: folder, purpose: nil, entries: FolderPageOracle.entries(ofFolder: folder, in: tree))
            #expect(h.model.detail == .folder(expected),
                    "clause 14.1: round \(round), files \(files), page of \(folder): expected \(describe(ViewerDetail.folder(expected))), got \(describe(h.model.detail)) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#14.1
// clear-needs: app
@Test("viewer-window#14.1: in the running app, clicking specs shows its page, a name on the page shows that spec's page, and a file's name shows the file",
      .disabled("NOT RUN: needs app: open CLEARView's own folder and click specs in the sidebar: its page shows in the current tab, a Files section if it holds files and a Folders section listing each spec with a line about it; click a spec's name on the page: that spec's page shows, with its sidebar row selected and the folders that hold it open; click a file's name there (requirements.md): the file shows rendered"))
func pageInApp() {}

// MARK: 14.4

private func linesOfPage(_ h: FullHarness, _ folder: String) async -> [String: String] {
    await h.model.select(folder).value
    guard let shown = page(h.model.detail) else {
        Issue.record("instrument fault: expected the page of \(folder), got \(describe(h.model.detail))")
        return [:]
    }
    return Dictionary(shown.entries.map { ($0.name, $0.summary) }, uniquingKeysWith: { first, _ in first })
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: a folder's line is the summary of its README")
func lineReadme() async {
    let h = FullHarness()
    await h.openFolder(files: ["docs/api/README.md", "docs/api/endpoints.md"])
    h.reader.gate.set(fileURL("docs/api/README.md"), .success("# API\n\nThe API reference, generated from the code."))
    let lines = await linesOfPage(h, "docs")
    #expect(lines["api"] == "The API reference, generated from the code.", "clause 14.4: expected the README's summary, got \(describe(lines["api"]))")
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: a README is found in any letter case, as .md or .markdown")
func lineReadmeCase() async {
    let h = FullHarness()
    await h.openFolder(files: ["d/a/readme.MD", "d/b/ReadMe.markdown", "d/c/README.txt.md", "d/c/z.md"])
    h.reader.gate.set(fileURL("d/a/readme.MD"), .success("Lower."))
    h.reader.gate.set(fileURL("d/b/ReadMe.markdown"), .success("Mixed."))
    h.reader.gate.set(fileURL("d/c/README.txt.md"), .success("Not a README."))
    let lines = await linesOfPage(h, "d")
    #expect(lines["a"] == "Lower.", "clause 14.4: expected readme.MD's summary, got \(describe(lines["a"]))")
    #expect(lines["b"] == "Mixed.", "clause 14.4: expected ReadMe.markdown's summary, got \(describe(lines["b"]))")
    #expect(lines["c"] == "2 files", "clause 14.4: expected \"2 files\" for a folder with no README, got \(describe(lines["c"]))")
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: with several READMEs, the line is the summary of the first of them in the sidebar's order")
func lineFirstReadme() async {
    let h = FullHarness()
    let tree = await h.openFolder(files: ["d/x/readme.md", "d/x/README.markdown", "d/x/ReadMe.MD", "d/x/a.md"])
    for path in ["d/x/readme.md", "d/x/README.markdown", "d/x/ReadMe.MD"] { h.reader.gate.set(fileURL(path), .success("Summary of \(path).")) }
    h.reader.gate.set(fileURL("d/x/a.md"), .success("Not a README."))
    let order = (FolderPageOracle.items(ofFolder: "d/x", in: tree.items) ?? []).compactMap { item -> String? in
        if case .file(let file) = item, ["readme.md", "readme.markdown"].contains(file.name.lowercased()) { return file.relativePath }
        return nil
    }
    guard order.count == 3 else { Issue.record("instrument fault: expected three READMEs in the tree, got \(order)"); return }
    let lines = await linesOfPage(h, "d")
    let expected = "Summary of \(order[0])."
    #expect(lines["x"] == expected, "clause 14.4: expected the summary of the first README in the sidebar's order (\(order)), \(expected.debugDescription), got \(describe(lines["x"]))")
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: without a README, a folder's line counts what it holds")
func lineCounts() async {
    let h = FullHarness()
    await h.openFolder(files: ["d/only/2026/a.md", "d/mix/a.md", "d/mix/b.md", "d/mix/c/z.md", "d/one/a.md", "d/many/a/x.md", "d/many/b/x.md", "d/many/c/x.md",
                               "d/files/a.md", "d/files/b.md"])
    let lines = await linesOfPage(h, "d")
    let expected = ["only": "1 folder", "mix": "2 files and 1 folder", "one": "1 file", "many": "3 folders", "files": "2 files"]
    #expect(lines == expected, "clause 14.4: expected \(expected), got \(lines)")
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: a summary that is \"\", or a README that can't be read, gives way to the next line")
func lineGivesWay() async {
    let h = FullHarness()
    await h.openFolder(files: ["d/empty/README.md", "d/empty/a.md", "d/gone/README.md", "d/code/README.md", "d/code/a.md", "d/code/b.md"])
    h.reader.gate.set(fileURL("d/empty/README.md"), .success(""))
    h.reader.gate.set(fileURL("d/gone/README.md"), .failure(.notFound))
    h.reader.gate.set(fileURL("d/code/README.md"), .success("```\nonly code\n```\n"))
    let lines = await linesOfPage(h, "d")
    #expect(lines["empty"] == "2 files", "clause 14.4: an empty README: expected \"2 files\", got \(describe(lines["empty"]))")
    #expect(lines["gone"] == "1 file", "clause 14.4: an unreadable README: expected \"1 file\", got \(describe(lines["gone"]))")
    #expect(lines["code"] == "3 files", "clause 14.4: a README with no summary: expected \"3 files\", got \(describe(lines["code"]))")
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: in a tree that isn't a CLEAR project's, a spec's folder has no requirements.md line, and counts")
func lineNotClear() async {
    let h = FullHarness()
    await h.openFolder(files: Array(clearFiles.filter { $0 != "clear/rules.md" }))
    h.reader.gate.set(fileURL("specs/viewer-window/requirements.md"), .success("# Viewer window\n\nCLEARView's windows."))
    let specs = await linesOfPage(h, "specs")
    #expect(specs["viewer-window"] == "1 file and 2 folders", "clause 14.4: expected \"1 file and 2 folders\", got \(describe(specs["viewer-window"]))")
    let spec = await linesOfPage(h, "specs/viewer-window")
    #expect(spec["deltas"] == "1 file" && spec["findings"] == "1 file", "clause 14.4: expected \"1 file\" for deltas and findings, got \(spec)")
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: in a CLEAR project, a spec's folder has the summary of its requirements.md, and a folder with no README the first sentence of what it is for")
func lineClear() async {
    let h = FullHarness()
    await h.openFolder(files: clearFiles)
    h.reader.gate.set(fileURL("specs/viewer-window/requirements.md"), .success("# Viewer window\n\nCLEARView's windows. Each has a sidebar."))
    let specs = await linesOfPage(h, "specs")
    #expect(specs["viewer-window"] == "CLEARView's windows. Each has a sidebar.", "clause 14.4: expected the requirements.md summary, got \(describe(specs["viewer-window"]))")
    #expect(specs["policies"] == FolderPurposeOracle.policies, "clause 14.4: expected the first sentence of what policies is for, got \(describe(specs["policies"]))")
    let spec = await linesOfPage(h, "specs/viewer-window")
    #expect(spec["deltas"] == "Every change to this spec's clauses, one file per change: why it was made, which clauses it adds, supersedes or retires, and the questions it leaves for the owner.",
            "clause 14.4: expected the first sentence of what deltas is for, got \(describe(spec["deltas"]))")
    #expect(spec["findings"] == FolderPurposeOracle.findings, "clause 14.4: expected the first sentence of what findings is for, got \(describe(spec["findings"]))")
    let docs = await linesOfPage(h, "docs")
    #expect(docs["clear-rewrite-notes"] == FolderPurposeOracle.notes, "clause 14.4: expected the first sentence of what the notes folder is for, got \(describe(docs["clear-rewrite-notes"]))")
    let clear = await linesOfPage(h, "clear")
    #expect(clear["roles"] == FolderPurposeOracle.roles, "clause 14.4: expected the first sentence of what roles is for, got \(describe(clear["roles"]))")
    #expect(clear["deltas"] == FolderPurposeOracle.clearDeltas, "clause 14.4: expected the first sentence of what clear/deltas is for, got \(describe(clear["deltas"]))")
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: in a CLEAR project, requirements.md comes before a README, a README before what the folder is for, and each gives way when empty or unreadable")
func lineClearOrder() async {
    let files = clearFiles + ["specs/both/requirements.md", "specs/both/README.md", "specs/readonly/README.md", "specs/none/a.md", "specs/empty/requirements.md", "specs/empty/README.md",
                              "docs/x-notes/README.md"]
    let h = FullHarness()
    await h.openFolder(files: files)
    h.reader.gate.set(fileURL("specs/both/requirements.md"), .success("From requirements."))
    h.reader.gate.set(fileURL("specs/both/README.md"), .success("From README."))
    h.reader.gate.set(fileURL("specs/readonly/README.md"), .success("Only README."))
    h.reader.gate.set(fileURL("specs/empty/requirements.md"), .failure(.unreadable))
    h.reader.gate.set(fileURL("specs/empty/README.md"), .success("```\ncode\n```"))
    h.reader.gate.set(fileURL("docs/x-notes/README.md"), .success("Notes README."))
    let specs = await linesOfPage(h, "specs")
    #expect(specs["both"] == "From requirements.", "clause 14.4: expected requirements.md before the README, got \(describe(specs["both"]))")
    #expect(specs["readonly"] == "Only README.", "clause 14.4: expected the README, got \(describe(specs["readonly"]))")
    #expect(specs["none"] == FolderPurposeOracle.spec, "clause 14.4: expected the first sentence of what a spec is for, got \(describe(specs["none"]))")
    #expect(specs["empty"] == FolderPurposeOracle.spec, "clause 14.4: expected both to give way to what a spec is for, got \(describe(specs["empty"]))")
    let docs = await linesOfPage(h, "docs")
    #expect(docs["x-notes"] == "Notes README.", "clause 14.4: expected a README before what a notes folder is for, got \(describe(docs["x-notes"]))")
}

// clear-clause: viewer-window#14.4
@Test("viewer-window#14.4: a README that sits inside a subfolder is not its folder's line")
func lineReadmeOnlyDirect() async {
    let h = FullHarness()
    await h.openFolder(files: ["d/a/sub/README.md", "d/a/x.md"])
    h.reader.gate.set(fileURL("d/a/sub/README.md"), .success("Deep README."))
    let lines = await linesOfPage(h, "d")
    #expect(lines["a"] == "1 file and 1 folder", "clause 14.4: expected \"1 file and 1 folder\", got \(describe(lines["a"]))")
}

// MARK: 14.5

private func purpose(_ path: String, _ tree: ProjectTree) -> String? { ViewerWindowUnit.folderPurpose(path, in: tree) }

// clear-clause: viewer-window#14.5
@Test("viewer-window#14.5: each of CLEAR's folders has a paragraph starting with its sentence, the path deciding before the name")
func purposeExamples() {
    let t = clearTree(clearFiles + ["specs/deltas/a.md", "specs/release-notes/a.md", "units/clear/a.md"])
    let cases: [(String, String)] = [("specs/viewer-window/deltas", "Every change to this spec's clauses"), ("specs/deltas", "A spec:"),
                                     ("clear/deltas", "The changes to the process itself"), ("specs/release-notes", "A spec:")]
    for (path, start) in cases {
        let actual = purpose(path, t)
        #expect(actual?.hasPrefix(start) == true, "clause 14.5: \(path): expected a paragraph starting \(start.debugDescription), got \(describe(actual))")
    }
    for path in ["vendor", "units/clear"] {
        let actual = purpose(path, t)
        #expect(actual == nil, "clause 14.5: \(path): expected nil, got \(describe(actual))")
    }
}

// clear-clause: viewer-window#14.5
@Test("viewer-window#14.5: a paragraph starts with the sentence the clause gives for each kind of CLEAR folder")
func purposeSentences() {
    let t = clearTree(clearFiles + ["clear/findings/a.md", "units/a/Notes/a.md"])
    let cases: [(String, String)] = [("clear", FolderPurposeOracle.clear), ("clear/roles", FolderPurposeOracle.roles), ("clear/deltas", FolderPurposeOracle.clearDeltas),
                                     ("docs", FolderPurposeOracle.docs), ("specs", FolderPurposeOracle.specs), ("specs/policies", FolderPurposeOracle.policies),
                                     ("specs/viewer-window", FolderPurposeOracle.spec), ("specs/policies/web-content-safety", FolderPurposeOracle.spec),
                                     ("specs/viewer-window/deltas", FolderPurposeOracle.deltas), ("specs/viewer-window/findings", FolderPurposeOracle.findings),
                                     ("clear/findings", FolderPurposeOracle.findings), ("docs/clear-rewrite-notes", FolderPurposeOracle.notes), ("units/a/Notes", FolderPurposeOracle.notes)]
    for (path, sentence) in cases {
        let actual = purpose(path, t)
        #expect(actual?.hasPrefix(sentence) == true, "clause 14.5: \(path): expected a paragraph starting \(sentence.debugDescription), got \(describe(actual))")
    }
}

// clear-clause: viewer-window#14.5
@Test("viewer-window#14.5: the same tree without clear/rules.md has no purpose for any folder")
func purposeNotClear() {
    let t = clearTree(clearFiles.filter { $0 != "clear/rules.md" })
    for path in TreeOracle.allFolders(t.items) {
        let actual = purpose(path, t)
        #expect(actual == nil, "clause 14.5: \(path) without clear/rules.md: expected nil, got \(describe(actual))")
    }
}

// clear-clause: viewer-window#14.5
@Test("viewer-window#14.5: property: a folder has a purpose exactly when 5.9 gives it a symbol of its own, and it starts with that kind's sentence")
func purposeProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 145)
    let names = ["clear", "roles", "docs", "specs", "policies", "deltas", "findings", "notes", "Release-Notes", "a", "b", "vendor", "units", "x"]
    let fileNames = ["a.md", "rules.md", "README.md"]
    for round in 0..<200 {
        var files: [String] = []
        for _ in 0..<Int.random(in: 1...10, using: &rng) {
            let depth = Int.random(in: 0...4, using: &rng)
            files.append((0..<depth).map { _ in names.randomElement(using: &rng)! }.joined(separator: "/") + (depth > 0 ? "/" : "") + fileNames.randomElement(using: &rng)!)
        }
        if Int.random(in: 0..<3, using: &rng) == 0 { files.append("clear/rules.md") }
        let t = clearTree(files)
        let lists = TreeOracle.allFiles(t.items).contains { $0.relativePath == "clear/rules.md" }
        for path in TreeOracle.allFolders(t.items) {
            let expected = FolderPurposeOracle.sentence(path, listsRules: lists)
            let actual = purpose(path, t)
            let note = "round \(round), rules listed \(lists), \(path), files \(files) \(seedNote(rng))"
            if let expected {
                #expect(actual?.hasPrefix(expected) == true, "clause 14.5: \(note): expected a paragraph starting \(expected.debugDescription), got \(describe(actual))")
            } else {
                #expect(actual == nil, "clause 14.5: \(note): expected nil, got \(describe(actual))")
            }
        }
    }
}

// clear-clause: viewer-window#14.5, viewer-window#14.1
@Test("viewer-window#14.5: a folder's page in a CLEAR project says what the folder is for, and in other trees nothing")
func purposeOnPage() async {
    let h = FullHarness()
    let tree = await h.openFolder(files: clearFiles)
    for folder in TreeOracle.allFolders(tree.items) {
        await h.model.select(folder).value
        let expected = ViewerWindowUnit.folderPurpose(folder, in: tree)
        #expect(page(h.model.detail)?.purpose == expected, "clause 14.5: page of \(folder): expected the purpose \(describe(expected)), got \(describe(page(h.model.detail)?.purpose))")
    }
    #expect(page(h.model.detail) != nil, "clause 14.5: instrument fault: expected a page at the end")
    await h.model.select("docs").value
    #expect(page(h.model.detail)?.purpose?.hasPrefix(FolderPurposeOracle.docs) == true, "clause 14.5: expected the page of docs to start with its sentence, got \(describe(page(h.model.detail)?.purpose))")
    let plain = FullHarness()
    await plain.openFolder(files: clearFiles.filter { $0 != "clear/rules.md" })
    await plain.model.select("docs").value
    #expect(page(plain.model.detail)?.purpose == nil, "clause 14.5: expected no purpose without clear/rules.md, got \(describe(page(plain.model.detail)?.purpose))")
}

// clear-clause: viewer-window#14.5
// clear-needs: app
@Test("viewer-window#14.5: in the running app, the page of clear in CLEARView's own folder starts by saying what CLEAR is",
      .disabled("NOT RUN: needs app: open CLEARView's own folder and click clear in the sidebar: the page starts with a paragraph beginning \"This project is built under CLEAR:\", before its Files and Folders; click docs, specs, specs/policies and a spec: each starts with a paragraph saying what the folder is for; open a folder that isn't a CLEAR project (no clear/rules.md): its folders' pages have no such paragraph"))
func purposeInApp() {}

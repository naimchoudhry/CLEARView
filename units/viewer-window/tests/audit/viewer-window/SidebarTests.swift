import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 5: sidebar and selection.

// clear-clause: viewer-window#5.1
// clear-needs: app
@Test("viewer-window#5.1: the sidebar lists the tree under the project's name with folder and document rows",
      .disabled("NOT RUN: needs app: (1) open a folder whose tree is named \"Markdown Studio\" with README.md, specs and specs/a/requirements.md; the sidebar shows the heading \"Markdown Studio\", the row README.md with a document icon, and a closed folder row specs with a folder icon and disclosure triangle. (2) Must not show a row or selected row of an earlier tree: open a folder whose first file is AGENTS.md, then another whose first file is README.md, then select another file; only that file's row is shown selected and no row shows AGENTS.md"))
func sidebarListing() {}

// clear-clause: viewer-window#5.2
@Test("viewer-window#5.2: closing and opening a folder keeps the folders inside it as they were")
func setFolderKeepsInner() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["specs/a/requirements.md", "specs/b/x.md"])
    #expect(h.model.expandedFolders == ["specs", "specs/a"], "clause 5.2: instrument fault: expected {specs, specs/a} at the start, got \(h.model.expandedFolders)")
    h.model.setFolder("specs", expanded: false)
    #expect(h.model.expandedFolders == ["specs/a"], "clause 5.2: expected {specs/a}, got \(h.model.expandedFolders)")
    h.model.setFolder("specs", expanded: true)
    #expect(h.model.expandedFolders == ["specs", "specs/a"], "clause 5.2: expected {specs, specs/a}, got \(h.model.expandedFolders)")
}

// clear-clause: viewer-window#5.2
@Test("viewer-window#5.2: a path that isn't a listed folder changes nothing")
func setFolderUnlisted() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    let before = h.model.expandedFolders
    for path in ["nope", "README.md", "specs/a/requirements.md", "", "specs/", "specs/zzz"] {
        h.model.setFolder(path, expanded: true)
        #expect(h.model.expandedFolders == before, "clause 5.2: setFolder(\(path), expanded: true): expected \(before), got \(h.model.expandedFolders)")
        h.model.setFolder(path, expanded: false)
        #expect(h.model.expandedFolders == before, "clause 5.2: setFolder(\(path), expanded: false): expected \(before), got \(h.model.expandedFolders)")
    }
}

// clear-clause: viewer-window#5.2
@Test("viewer-window#5.2: property: opening and closing folders changes only that folder")
func setFolderProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 52)
    for round in 0..<120 {
        let h = Harness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        let folders = TreeOracle.allFolders(tree.items)
        guard !folders.isEmpty else { continue }
        var expected = h.model.expandedFolders
        for step in 0..<20 {
            let folder = folders.randomElement(using: &rng)!
            let expand = Bool.random(using: &rng)
            expected = ViewerOracle.setFolder(expected, folder, expanded: expand)
            h.model.setFolder(folder, expanded: expand)
            #expect(h.model.expandedFolders == expected,
                    "clause 5.2: round \(round) step \(step), files \(files), setFolder(\(folder), expanded: \(expand)): expected \(expected), got \(h.model.expandedFolders) \(seedNote(rng))")
        }
        #expect(h.model.selection == tree.firstFile?.relativePath, "clause 5.2: expected the selection untouched, got \(describe(h.model.selection)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#5.3
@Test("viewer-window#5.3: selecting a file reads it once and shows its text")
func selectReadsAndShows() async {
    let h = Harness()
    let root = url("/tmp/P")
    await h.openFolder(root, files: ["README.md", "specs/a/requirements.md"])
    let file = url("/tmp/P/specs/a/requirements.md")
    h.reader.gate.set(file, .success("# Requirements"))
    await h.model.select("specs/a/requirements.md").value
    #expect(h.reader.gate.callCount(file) == 1, "clause 5.3: expected the reader asked for \(file.path) once, got \(h.reader.gate.callCount(file))")
    #expect(h.model.selection == "specs/a/requirements.md", "clause 5.3: expected selection specs/a/requirements.md, got \(describe(h.model.selection))")
    let expected = MarkdownDocument(text: "# Requirements", relativePath: "specs/a/requirements.md")
    #expect(h.model.detail == .document(expected), "clause 5.3: expected \(describe(expected)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.3
@Test("viewer-window#5.3: selecting a folder or an unlisted path changes nothing")
func selectUnlistedDoesNothing() async {
    let h = Harness()
    let root = url("/tmp/P")
    await h.openFolder(root, files: ["README.md", "specs/a/requirements.md"])
    await h.model.select("specs/a/requirements.md").value
    let selection = h.model.selection, detail = h.model.detail, reads = h.reader.gate.calls
    for path in ["specs", "specs/a", "nope.md", "", "../README.md", "/tmp/P/README.md", "README.md/"] {
        await h.model.select(path).value
        #expect(h.model.selection == selection, "clause 5.3: select(\(path)): expected selection \(describe(selection)), got \(describe(h.model.selection))")
        #expect(h.model.detail == detail, "clause 5.3: select(\(path)): expected detail unchanged, got \(describe(h.model.detail))")
    }
    #expect(h.reader.gate.calls == reads, "clause 5.3: expected no read for unlisted paths, got \(h.reader.gate.calls)")
}

// clear-clause: viewer-window#5.3
@Test("viewer-window#5.3: a file is read again each time it is selected")
func selectReadsAgain() async {
    let h = Harness()
    let root = url("/tmp/P")
    await h.openFolder(root, files: ["a.md", "b.md"])
    let a = url("/tmp/P/a.md"), b = url("/tmp/P/b.md")
    h.reader.gate.set(a, .success("one"))
    await h.model.select("a.md").value
    h.reader.gate.set(b, .success("bee"))
    await h.model.select("b.md").value
    h.reader.gate.set(a, .success("two"))
    await h.model.select("a.md").value
    #expect(h.model.detail == .document(MarkdownDocument(text: "two", relativePath: "a.md")), "clause 5.3: expected \"two\", got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.3
@Test("viewer-window#5.3: selecting the selected file again reads it again")
func selectSameReadsAgain() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    let a = url("/tmp/P/a.md")
    h.reader.gate.set(a, .success("one"))
    await h.model.select("a.md").value
    #expect(h.model.detail == .document(MarkdownDocument(text: "one", relativePath: "a.md")), "clause 5.3: instrument fault: expected \"one\", got \(describe(h.model.detail))")
    let before = h.reader.gate.callCount(a)
    h.reader.gate.set(a, .success("two"))
    await h.model.select("a.md").value
    #expect(h.reader.gate.callCount(a) == before + 1, "clause 5.3: expected the reader asked again (\(before + 1) calls), got \(h.reader.gate.callCount(a))")
    #expect(h.model.detail == .document(MarkdownDocument(text: "two", relativePath: "a.md")), "clause 5.3: expected \"two\", got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.3
@Test("viewer-window#5.3: selecting the same unchanged file again gives an equal detail")
func selectSameUnchanged() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    h.reader.gate.set(url("/tmp/P/a.md"), .success("one"))
    await h.model.select("a.md").value
    let before = h.model.detail
    await h.model.select("a.md").value
    #expect(h.model.detail == before, "clause 5.3: expected detail \(describe(before)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.3
@Test("viewer-window#5.3: selecting while a folder is loading changes nothing and doesn't ask the reader")
func selectWhileLoading() async {
    let h = Harness()
    let root = url("/tmp/P")
    h.stage(folder: root, files: ["README.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await waitForScan(h, root, clause: "5.3")
    let detail = h.model.detail
    await h.model.select("README.md").value
    #expect(h.model.selection == nil, "clause 5.3: expected no selection while loading, got \(describe(h.model.selection))")
    #expect(h.model.detail == detail, "clause 5.3: expected detail unchanged, got \(describe(h.model.detail))")
    #expect(h.reader.gate.calls.isEmpty, "clause 5.3: expected the reader not asked, got \(h.reader.gate.calls)")
    h.scanner.gate.release(root)
    await task.value
}

// clear-clause: viewer-window#5.3
@Test("viewer-window#5.3: property: selecting any listed file shows it, any other path changes nothing")
func selectProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 53)
    for round in 0..<120 {
        let h = Harness()
        let files = TreeGenerator.randomFiles(&rng)
        let root = url("/tmp/P")
        let tree = await h.openFolder(root, files: files)
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath)
        let candidates = listed + TreeOracle.allFolders(tree.items) + ["nope.md", "x/y.md", "README"]
        for _ in 0..<8 {
            let path = candidates.randomElement(using: &rng)!
            let before = (h.model.selection, h.model.detail)
            await h.model.select(path).value
            if listed.contains(path) {
                let expected = MarkdownDocument(text: "text of /tmp/P/\(path)", relativePath: path)
                #expect(h.model.selection == path && h.model.detail == .document(expected),
                        "clause 5.3: round \(round), files \(files), select(\(path)): expected \(describe(expected)), got \(describe(h.model.detail)) \(seedNote(rng))")
            } else {
                #expect(h.model.selection == before.0 && h.model.detail == before.1,
                        "clause 5.3: round \(round), select(\(path)) of an unlisted path: expected no change, got \(describe(h.model.selection)) \(seedNote(rng))")
            }
        }
    }
}

// clear-clause: viewer-window#5.4
@Test("viewer-window#5.4: a link to a listed file opens its folders, selects it and shows it")
func linkedFileListed() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "clear/rules.md", "specs/a/requirements.md", "specs/b/x.md"])
    h.model.setFolder("clear", expanded: true)
    #expect(h.model.expandedFolders == ["clear"], "clause 5.4: instrument fault: expected {clear} at the start, got \(h.model.expandedFolders)")
    await h.model.openLinkedFile("specs/b/x.md").value
    #expect(h.model.selection == "specs/b/x.md", "clause 5.4: expected selection specs/b/x.md, got \(describe(h.model.selection))")
    let folders: Set<String> = ["clear", "specs", "specs/b"]
    #expect(h.model.expandedFolders == folders, "clause 5.4: expected \(folders), got \(h.model.expandedFolders)")
    let expected = MarkdownDocument(text: "text of /tmp/P/specs/b/x.md", relativePath: "specs/b/x.md")
    #expect(h.model.detail == .document(expected), "clause 5.4: expected \(describe(expected)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.4
@Test("viewer-window#5.4: a link to a file the tree doesn't list changes nothing")
func linkedFileUnlisted() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    let before = (h.model.selection, h.model.detail, h.model.expandedFolders, h.model.state)
    let reads = h.reader.gate.calls
    await h.model.openLinkedFile("src/main.swift").value
    #expect(h.model.selection == before.0, "clause 5.4: expected selection \(describe(before.0)), got \(describe(h.model.selection))")
    #expect(h.model.detail == before.1, "clause 5.4: expected detail unchanged, got \(describe(h.model.detail))")
    #expect(h.model.expandedFolders == before.2, "clause 5.4: expected expandedFolders \(before.2), got \(h.model.expandedFolders)")
    #expect(h.model.state == before.3, "clause 5.4: expected state unchanged, got \(describe(h.model.state))")
    #expect(h.reader.gate.calls == reads, "clause 5.4: expected no read, got \(h.reader.gate.calls)")
}

// clear-clause: viewer-window#5.4
@Test("viewer-window#5.4: property: a link to a listed file shows it with its folders open and others kept; any other string changes nothing")
func linkedFileProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 54)
    for round in 0..<120 {
        let h = Harness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath)
        for folder in TreeOracle.allFolders(tree.items) where Bool.random(using: &rng) {
            h.model.setFolder(folder, expanded: Bool.random(using: &rng))
        }
        let others = ["nope.md", "", "/", "../x.md", "a//b.md", "\u{0}", "specs", "ünï.md", String(repeating: "a/", count: 50)]
        let link = (listed + others).randomElement(using: &rng)!
        let beforeFolders = h.model.expandedFolders
        let before = (h.model.selection, h.model.detail)
        await h.model.openLinkedFile(link).value
        if listed.contains(link) {
            let expected = MarkdownDocument(text: "text of /tmp/P/\(link)", relativePath: link)
            #expect(h.model.selection == link && h.model.detail == .document(expected),
                    "clause 5.4: round \(round), files \(files), link \(link): expected \(describe(expected)), got \(describe(h.model.detail)) \(seedNote(rng))")
            let need = beforeFolders.union(TreeOracle.ancestorFolders(of: link))
            #expect(h.model.expandedFolders == need,
                    "clause 5.4: round \(round), link \(link): expected expandedFolders to be \(need), got \(h.model.expandedFolders) \(seedNote(rng))")
        } else {
            #expect(h.model.selection == before.0 && h.model.detail == before.1 && h.model.expandedFolders == beforeFolders,
                    "clause 5.4: round \(round), link \(link): expected no change, got selection \(describe(h.model.selection)), folders \(h.model.expandedFolders) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#5.5
@Test("viewer-window#5.5: selecting another file before the earlier read finishes shows only the later file")
func laterSelectionWins() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "a.md", "b.md"])
    let a = url("/tmp/P/a.md"), b = url("/tmp/P/b.md")
    h.reader.gate.set(a, .success("A"))
    h.reader.gate.set(b, .success("B"))
    h.reader.gate.hold(a)
    let taskA = h.model.select("a.md")
    await waitForRead(h, a, clause: "5.5")
    await h.model.select("b.md").value
    let expected = ViewerDetail.document(MarkdownDocument(text: "B", relativePath: "b.md"))
    #expect(h.model.detail == expected, "clause 5.5: expected \(describe(expected)), got \(describe(h.model.detail))")
    h.reader.gate.release(a)
    await taskA.value
    #expect(h.model.detail == expected, "clause 5.5: expected still \(describe(expected)) after a.md's read returned, got \(describe(h.model.detail))")
    #expect(h.model.selection == "b.md", "clause 5.5: expected selection b.md, got \(describe(h.model.selection))")
}

// clear-clause: viewer-window#5.5
@Test("viewer-window#5.5: an earlier read finishing first never shows its text; a failing earlier read never shows its error")
func earlierReadNeverShown() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "a.md", "b.md", "c.md"])
    let a = url("/tmp/P/a.md"), b = url("/tmp/P/b.md"), c = url("/tmp/P/c.md")
    h.reader.gate.set(a, .success("A"))
    h.reader.gate.set(b, .success("B"))
    h.reader.gate.hold(a)
    h.reader.gate.hold(b)
    let taskA = h.model.select("a.md")
    await waitForRead(h, a, clause: "5.5")
    let taskB = h.model.select("b.md")
    await waitForRead(h, b, clause: "5.5")
    h.reader.gate.release(a)
    await taskA.value
    #expect(h.model.detail != .document(MarkdownDocument(text: "A", relativePath: "a.md")),
            "clause 5.5: expected a.md's text not shown after b.md was selected, got \(describe(h.model.detail))")
    h.reader.gate.release(b)
    await taskB.value
    let expected = ViewerDetail.document(MarkdownDocument(text: "B", relativePath: "b.md"))
    #expect(h.model.detail == expected, "clause 5.5: expected \(describe(expected)), got \(describe(h.model.detail))")
    // An earlier read that fails after the later one succeeded.
    h.reader.gate.set(c, .failure(.notFound))
    h.reader.gate.hold(c)
    let taskC = h.model.select("c.md")
    await waitForRead(h, c, clause: "5.5")
    await h.model.select("b.md").value
    h.reader.gate.release(c)
    await taskC.value
    #expect(h.model.detail == expected, "clause 5.5: expected \(describe(expected)) after c.md's failure, got \(describe(h.model.detail))")
    #expect(h.model.selection == "b.md", "clause 5.5: expected selection b.md, got \(describe(h.model.selection))")
}

// clear-clause: viewer-window#5.6
@Test("viewer-window#5.6: a file that can't be read is named in the detail pane and the sidebar stays")
func unreadableFile() async {
    let h = Harness()
    let tree = await h.openFolder(url("/tmp/P"), files: ["README.md", "a.md"])
    h.reader.gate.set(url("/tmp/P/a.md"), .failure(.notFound))
    await h.model.select("a.md").value
    let expected = ViewerDetail.message(ViewerOracle.cantReadNotFound("a.md"))
    #expect(h.model.detail == expected, "clause 5.6: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.state == .open(tree), "clause 5.6: expected the tree unchanged, got \(describe(h.model.state))")
    #expect(h.model.selection == "a.md", "clause 5.6: expected selection a.md, got \(describe(h.model.selection))")
}

// clear-clause: viewer-window#5.6
@Test("viewer-window#5.6: a file without permission is named, with the permission message")
func unreadableFilePermission() async {
    let h = Harness()
    let tree = await h.openFolder(url("/tmp/P"), files: ["README.md", "a.md"])
    h.reader.gate.set(url("/tmp/P/a.md"), .failure(.unreadable))
    await h.model.select("a.md").value
    let expected = ViewerDetail.message(ViewerOracle.cantReadUnreadable("a.md"))
    #expect(h.model.detail == expected, "clause 5.6: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.state == .open(tree), "clause 5.6: expected the tree unchanged, got \(describe(h.model.state))")
}

// clear-clause: viewer-window#5.6
@Test("viewer-window#5.6: any other error gets the not-found text")
func otherErrorsGetNotFoundText() async {
    for error in [ProjectFilesError.notMarkdown, .cancelled] {
        let h = Harness()
        let tree = await h.openFolder(url("/tmp/P"), files: ["README.md", "a.md"])
        h.reader.gate.set(url("/tmp/P/a.md"), .failure(error))
        await h.model.select("a.md").value
        let expected = ViewerDetail.message(ViewerOracle.cantReadNotFound("a.md"))
        #expect(h.model.detail == expected, "clause 5.6: error \(error): expected \(describe(expected)), got \(describe(h.model.detail))")
        #expect(h.model.state == .open(tree), "clause 5.6: error \(error): expected the tree unchanged, got \(describe(h.model.state))")
    }
}

// clear-clause: viewer-window#5.6
@Test("viewer-window#5.6: the first file failing to read at open is named too")
func firstFileUnreadable() async {
    let h = Harness()
    h.reader.gate.set(url("/tmp/P/a.md"), .failure(.notFound))
    let tree = await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    #expect(tree.firstFile?.relativePath == "a.md", "instrument fault: expected a.md to be the first file in list order, got \(describe(tree.firstFile?.relativePath))")
    let expected = ViewerDetail.message(ViewerOracle.cantReadNotFound("a.md"))
    #expect(h.model.detail == expected, "clause 5.6: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.state == .open(tree), "clause 5.6: expected the tree open, got \(describe(h.model.state))")
}

// clear-clause: viewer-window#5.7
@Test("viewer-window#5.7: with a folder open and nothing selected the detail pane asks for a file")
func noFileSelected() async {
    let h = Harness()
    let tree = await h.openFolder(url("/tmp/P"), files: ["README.md", "a.md"])
    await h.model.select(nil).value
    #expect(h.model.selection == nil, "clause 5.7: expected no selection, got \(describe(h.model.selection))")
    let expected = ViewerDetail.message(ViewerOracle.noFileSelected)
    #expect(h.model.detail == expected, "clause 5.7: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.state == .open(tree), "clause 5.7: expected the tree open, got \(describe(h.model.state))")
}

import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 5: sidebar and selection.

// clear-clause: viewer-window#5.15
// clear-needs: app
@Test("viewer-window#5.15: the sidebar lists the opened tree in order under a heading with the window's title, folders as rows with a folder icon and a disclosure triangle, files as rows with a document icon",
      .disabled("NOT RUN: needs app: open any folder that lists Markdown files: the sidebar's list has a heading showing the same text as the window's title; each folder is a row with a folder icon and a disclosure triangle, each file a row with a document icon, in the tree's order"))
func sidebarListing() {}

// clear-clause: viewer-window#5.15
// clear-needs: app
@Test("viewer-window#5.15: example: a tree named Markdown Studio listing README.md, specs and specs/a/requirements.md shows the heading Markdown Studio, the row README.md and a closed folder row specs",
      .disabled("NOT RUN: needs app: open a folder named \"Markdown Studio\" (not a CLEAR project) with README.md, specs and specs/a/requirements.md; the sidebar shows the heading \"Markdown Studio\", the row README.md with a document icon, and a closed folder row specs with a folder icon and disclosure triangle"))
func sidebarListingExample() {}

// clear-clause: viewer-window#5.15
// clear-needs: app
@Test("viewer-window#5.15: example: opening /tmp/days, a CLEAR project whose README's heading is README, shows the heading days, as the window's title",
      .disabled("NOT RUN: needs app: open a folder named days that lists clear/rules.md and whose README.md starts with the heading \"# README\": the sidebar's heading reads \"days\", the same as the window's title, not \"README\""))
func sidebarHeadingClearProject() {}

// clear-clause: viewer-window#5.15
// clear-needs: app
@Test("viewer-window#5.15: must not show a row, or a selected row, of a tree opened before; example: AGENTS.md, then README.md, then another file selected",
      .disabled("NOT RUN: needs app: open a folder whose first file is AGENTS.md, then another whose first file is README.md, then select another file; only that file's row is shown selected, and no row shows AGENTS.md"))
func sidebarNoEarlierTree() {}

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

// clear-clause: viewer-window#5.10
@Test("viewer-window#5.10: selecting a file reads it once and shows its text")
func selectReadsAndShows() async {
    let h = Harness()
    let root = url("/tmp/P")
    await h.openFolder(root, files: ["README.md", "specs/a/requirements.md"])
    let file = url("/tmp/P/specs/a/requirements.md")
    h.reader.gate.set(file, .success("# Requirements"))
    await h.model.select("specs/a/requirements.md").value
    #expect(h.reader.gate.callCount(file) == 1, "clause 5.10: expected the reader asked for \(file.path) once, got \(h.reader.gate.callCount(file))")
    #expect(h.model.selection == "specs/a/requirements.md", "clause 5.10: expected selection specs/a/requirements.md, got \(describe(h.model.selection))")
    let expected = MarkdownDocument(text: "# Requirements", relativePath: "specs/a/requirements.md")
    #expect(h.model.detail == .document(expected), "clause 5.10: expected \(describe(expected)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.10, viewer-window#14.1
@Test("viewer-window#5.10: selecting a listed folder selects it and shows its page")
func selectFolderShowsPage() async {
    let h = Harness()
    let tree = await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md", "specs/b.md"])
    await h.model.select("README.md").value
    await h.model.select("specs").value
    #expect(h.model.selection == "specs", "clause 5.10: expected selection specs, got \(describe(h.model.selection))")
    let expected = ViewerDetail.folder(ViewerFolderPage(relativePath: "specs", purpose: nil, entries: FolderPageOracle.entries(ofFolder: "specs", in: tree)))
    #expect(h.model.detail == expected, "clause 5.10: expected \(describe(expected)), got \(describe(h.model.detail))")
    await h.model.select("specs/a").value
    #expect(h.model.selection == "specs/a", "clause 5.10: expected selection specs/a, got \(describe(h.model.selection))")
    if case .folder(let page) = h.model.detail {
        #expect(page.relativePath == "specs/a", "clause 5.10: expected the page of specs/a, got the page of \(page.relativePath)")
    } else {
        Issue.record("clause 5.10: expected .folder for specs/a, got \(describe(h.model.detail))")
    }
}

// clear-clause: viewer-window#5.10
@Test("viewer-window#5.10: selecting an unlisted path changes nothing")
func selectUnlistedDoesNothing() async {
    let h = Harness()
    let root = url("/tmp/P")
    await h.openFolder(root, files: ["README.md", "specs/a/requirements.md"])
    await h.model.select("specs/a/requirements.md").value
    let selection = h.model.selection, detail = h.model.detail, reads = h.reader.gate.calls
    for path in ["nope.md", "nope", "", "../README.md", "/tmp/P/README.md", "README.md/", "specs/", "specs//a", "specs/zzz", "SPECS"] {
        await h.model.select(path).value
        #expect(h.model.selection == selection, "clause 5.10: select(\(path)): expected selection \(describe(selection)), got \(describe(h.model.selection))")
        #expect(h.model.detail == detail, "clause 5.10: select(\(path)): expected detail unchanged, got \(describe(h.model.detail))")
    }
    #expect(h.reader.gate.calls == reads, "clause 5.10: expected no read for unlisted paths, got \(h.reader.gate.calls)")
}

// clear-clause: viewer-window#5.10
@Test("viewer-window#5.10: a file is read again each time it is selected")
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
    #expect(h.model.detail == .document(MarkdownDocument(text: "two", relativePath: "a.md")), "clause 5.10: expected \"two\", got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.10
@Test("viewer-window#5.10: selecting the selected file again reads it again")
func selectSameReadsAgain() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    let a = url("/tmp/P/a.md")
    h.reader.gate.set(a, .success("one"))
    await h.model.select("a.md").value
    #expect(h.model.detail == .document(MarkdownDocument(text: "one", relativePath: "a.md")), "clause 5.10: instrument fault: expected \"one\", got \(describe(h.model.detail))")
    let before = h.reader.gate.callCount(a)
    h.reader.gate.set(a, .success("two"))
    await h.model.select("a.md").value
    #expect(h.reader.gate.callCount(a) == before + 1, "clause 5.10: expected the reader asked again (\(before + 1) calls), got \(h.reader.gate.callCount(a))")
    #expect(h.model.detail == .document(MarkdownDocument(text: "two", relativePath: "a.md")), "clause 5.10: expected \"two\", got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.10
@Test("viewer-window#5.10: selecting the same unchanged file again gives an equal detail")
func selectSameUnchanged() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    h.reader.gate.set(url("/tmp/P/a.md"), .success("one"))
    await h.model.select("a.md").value
    let before = h.model.detail
    await h.model.select("a.md").value
    #expect(h.model.detail == before, "clause 5.10: expected detail \(describe(before)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.10
@Test("viewer-window#5.10: selecting while a folder is loading changes nothing and doesn't ask the reader")
func selectWhileLoading() async {
    let h = Harness()
    let root = url("/tmp/P")
    h.stage(folder: root, files: ["README.md", "specs/a.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await waitForScan(h, root, clause: "5.10")
    let detail = h.model.detail
    for path in ["README.md", "specs"] {
        await h.model.select(path).value
        #expect(h.model.selection == nil, "clause 5.10: select(\(path)): expected no selection while loading, got \(describe(h.model.selection))")
        #expect(h.model.detail == detail, "clause 5.10: select(\(path)): expected detail unchanged, got \(describe(h.model.detail))")
    }
    #expect(h.reader.gate.calls.isEmpty, "clause 5.10: expected the reader not asked, got \(h.reader.gate.calls)")
    h.scanner.gate.release(root)
    await task.value
}

// clear-clause: viewer-window#5.10
@Test("viewer-window#5.10: property: selecting any listed file shows it, any listed folder shows its page, any other path changes nothing")
func selectProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 53)
    for round in 0..<120 {
        let h = Harness()
        let files = TreeGenerator.randomFiles(&rng)
        let root = url("/tmp/P")
        let tree = await h.openFolder(root, files: files)
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath)
        let folders = TreeOracle.allFolders(tree.items)
        let candidates = listed + folders + ["nope.md", "x/y.md", "README", "", "specs/", "a.md/"]
        for _ in 0..<8 {
            let path = candidates.randomElement(using: &rng)!
            let before = (h.model.selection, h.model.detail)
            await h.model.select(path).value
            if listed.contains(path) {
                let expected = MarkdownDocument(text: "text of /tmp/P/\(path)", relativePath: path)
                #expect(h.model.selection == path && h.model.detail == .document(expected),
                        "clause 5.10: round \(round), files \(files), select(\(path)): expected \(describe(expected)), got \(describe(h.model.detail)) \(seedNote(rng))")
            } else if folders.contains(path) {
                let page = ViewerFolderPage(relativePath: path, purpose: nil, entries: FolderPageOracle.entries(ofFolder: path, in: tree))
                #expect(h.model.selection == path && h.model.detail == .folder(page),
                        "clause 5.10: round \(round), files \(files), select(\(path)): expected \(describe(ViewerDetail.folder(page))), got \(describe(h.model.detail)) \(seedNote(rng))")
            } else {
                #expect(h.model.selection == before.0 && h.model.detail == before.1,
                        "clause 5.10: round \(round), select(\(path)) of an unlisted path: expected no change, got \(describe(h.model.selection)) \(seedNote(rng))")
            }
        }
    }
}

// clear-clause: viewer-window#5.10
// clear-needs: app
@Test("viewer-window#5.10: in the running app, clicking a folder's row shows its page in the current tab, with the row selected",
      .disabled("NOT RUN: needs app: open a folder with files and folders in it; click a file's row: its text shows; click a folder's row (not its disclosure triangle): the folder's page shows in the same tab in place of the file, the folder's row is selected (highlighted), the tab's title and the window's subtitle read the folder's path, and the Edit in Markdown Studio button is dimmed; click the file's row again: the file shows"))
func selectFolderByHand() {}

// clear-clause: viewer-window#5.11
@Test("viewer-window#5.11: a link to a listed file opens its folders, selects it and shows it")
func linkedFileListed() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "clear/rules.md", "specs/a/requirements.md", "specs/b/x.md"])
    h.model.setFolder("clear", expanded: true)
    #expect(h.model.expandedFolders == ["clear"], "clause 5.11: instrument fault: expected {clear} at the start, got \(h.model.expandedFolders)")
    await h.model.openLinkedFile("specs/b/x.md").value
    #expect(h.model.selection == "specs/b/x.md", "clause 5.11: expected selection specs/b/x.md, got \(describe(h.model.selection))")
    let folders: Set<String> = ["clear", "specs", "specs/b"]
    #expect(h.model.expandedFolders == folders, "clause 5.11: expected \(folders), got \(h.model.expandedFolders)")
    let expected = MarkdownDocument(text: "text of /tmp/P/specs/b/x.md", relativePath: "specs/b/x.md")
    #expect(h.model.detail == .document(expected), "clause 5.11: expected \(describe(expected)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.11
@Test("viewer-window#5.11: a link to a listed folder opens the folders that hold it, selects it and shows its page")
func linkedFolderListed() async {
    let h = Harness()
    let tree = await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md", "specs/b/x.md"])
    #expect(h.model.expandedFolders == [], "clause 5.11: instrument fault: expected no open folders, got \(h.model.expandedFolders)")
    await h.model.openLinkedFile("specs/b").value
    #expect(h.model.selection == "specs/b", "clause 5.11: expected selection specs/b, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders == ["specs"], "clause 5.11: expected expandedFolders {specs}, got \(h.model.expandedFolders)")
    let page = ViewerFolderPage(relativePath: "specs/b", purpose: nil, entries: FolderPageOracle.entries(ofFolder: "specs/b", in: tree))
    #expect(h.model.detail == .folder(page), "clause 5.11: expected \(describe(ViewerDetail.folder(page))), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#5.11
@Test("viewer-window#5.11: a link to anything the tree doesn't list changes nothing")
func linkedFileUnlisted() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    let before = (h.model.selection, h.model.detail, h.model.expandedFolders, h.model.state)
    let reads = h.reader.gate.calls
    for link in ["src/main.swift", "src", "specs/zzz"] {
        await h.model.openLinkedFile(link).value
        #expect(h.model.selection == before.0, "clause 5.11: link \(link): expected selection \(describe(before.0)), got \(describe(h.model.selection))")
        #expect(h.model.detail == before.1, "clause 5.11: link \(link): expected detail unchanged, got \(describe(h.model.detail))")
        #expect(h.model.expandedFolders == before.2, "clause 5.11: link \(link): expected expandedFolders \(before.2), got \(h.model.expandedFolders)")
        #expect(h.model.state == before.3, "clause 5.11: link \(link): expected state unchanged, got \(describe(h.model.state))")
    }
    #expect(h.reader.gate.calls == reads, "clause 5.11: expected no read, got \(h.reader.gate.calls)")
}

// clear-clause: viewer-window#5.11
@Test("viewer-window#5.11: property: a link to a listed file or folder shows it with its folders open and others kept; any other string changes nothing")
func linkedFileProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 54)
    for round in 0..<120 {
        let h = Harness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath)
        let folders = TreeOracle.allFolders(tree.items)
        for folder in folders where Bool.random(using: &rng) {
            h.model.setFolder(folder, expanded: Bool.random(using: &rng))
        }
        let others = ["nope.md", "", "/", "../x.md", "a//b.md", "\u{0}", "ünï.md", String(repeating: "a/", count: 50)]
        let link = (listed + folders + others).randomElement(using: &rng)!
        let beforeFolders = h.model.expandedFolders
        let before = (h.model.selection, h.model.detail)
        await h.model.openLinkedFile(link).value
        if listed.contains(link) || folders.contains(link) {
            let expected: ViewerDetail = listed.contains(link)
                ? .document(MarkdownDocument(text: "text of /tmp/P/\(link)", relativePath: link))
                : .folder(ViewerFolderPage(relativePath: link, purpose: nil, entries: FolderPageOracle.entries(ofFolder: link, in: tree)))
            #expect(h.model.selection == link && h.model.detail == expected,
                    "clause 5.11: round \(round), files \(files), link \(link): expected \(describe(expected)), got \(describe(h.model.detail)) \(seedNote(rng))")
            let need = beforeFolders.union(TreeOracle.ancestorFolders(of: link))
            #expect(h.model.expandedFolders == need,
                    "clause 5.11: round \(round), link \(link): expected expandedFolders to be \(need), got \(h.model.expandedFolders) \(seedNote(rng))")
        } else {
            #expect(h.model.selection == before.0 && h.model.detail == before.1 && h.model.expandedFolders == beforeFolders,
                    "clause 5.11: round \(round), link \(link): expected no change, got selection \(describe(h.model.selection)), folders \(h.model.expandedFolders) \(seedNote(rng))")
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

// clear-clause: viewer-window#5.12
@Test("viewer-window#5.12: with a folder open and nothing selected the detail pane asks for a file")
func noFileSelected() async {
    let h = Harness()
    let tree = await h.openFolder(url("/tmp/P"), files: ["README.md", "a.md"])
    await h.model.select(nil).value
    #expect(h.model.selection == nil, "clause 5.12: expected no selection, got \(describe(h.model.selection))")
    let expected = ViewerDetail.message(ViewerOracle.noFileSelected)
    #expect(h.model.detail == expected, "clause 5.12: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.state == .open(tree), "clause 5.12: expected the tree open, got \(describe(h.model.state))")
}

// clear-clause: viewer-window#5.12
@Test("viewer-window#5.12: selecting nil after a folder's page asks for a file again")
func noFileAfterFolder() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a.md"])
    await h.model.select("specs").value
    await h.model.select(nil).value
    #expect(h.model.selection == nil, "clause 5.12: expected no selection, got \(describe(h.model.selection))")
    #expect(h.model.detail == .message(ViewerOracle.noFileSelected), "clause 5.12: expected No File Selected, got \(describe(h.model.detail))")
}

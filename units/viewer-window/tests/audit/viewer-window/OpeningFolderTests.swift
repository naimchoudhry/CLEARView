import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirements 3 and 4: opening a folder, opening a single file.

// clear-clause: viewer-window#3.1
@Test("viewer-window#3.1: a folder is loading until its scan returns")
func loadingWhileScanning() async {
    let h = Harness()
    let root = url("/tmp/P")
    h.stage(folder: root, files: ["README.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await waitForScan(h, root, clause: "3.1")
    #expect(h.model.state == .loading(root), "clause 3.1: expected loading(/tmp/P), got \(describe(h.model.state))")
    h.scanner.gate.release(root)
    await task.value
}

// clear-clause: viewer-window#3.1
@Test("viewer-window#3.1: after the scan the tree is open and its first file is selected")
func openSelectsFirstFile() async {
    let h = Harness()
    let root = url("/tmp/P")
    let tree = await h.openFolder(root, files: ["README.md", "specs/a/requirements.md"])
    #expect(h.model.state == .open(tree), "clause 3.1: expected open(tree), got \(describe(h.model.state))")
    #expect(h.model.selection == "README.md", "clause 3.1: expected selection README.md, got \(describe(h.model.selection))")
    let expected = MarkdownDocument(text: "text of /tmp/P/README.md", relativePath: "README.md")
    #expect(h.model.detail == .document(expected), "clause 3.1: expected the first file shown, \(describe(expected)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#3.2
@Test("viewer-window#3.2: only the folders holding the first file start open")
func startsWithFirstFileFoldersOpen() async {
    let h = Harness()
    let root = url("/tmp/P")
    // `clear/rules.md` sorts before `specs/…`, so the first file is made to be in specs/a by leaving the others empty
    // of files: folders `clear` and `specs/b` hold no listed file in front of it.
    let files = ["specs/a/requirements.md"]
    let tree = TreeOracle.folderTree(root: root, name: "P", files: files)
    // Add empty folders `clear` and `specs/b` by hand, in list order after the file folders.
    guard case .folder(let specs) = tree.items[0], case .folder(let a) = specs.items[0] else {
        Issue.record("instrument fault: tree builder did not give specs/a"); return
    }
    func folder(_ name: String, _ path: String, _ items: [ProjectItem] = []) -> ProjectItem {
        .folder(ProjectFolder(name: name, relativePath: path, items: items))
    }
    let built = ProjectTree(kind: .folder, root: root, name: "P",
                            items: [folder("clear", "clear"),
                                    folder("specs", "specs", [.folder(a), folder("b", "specs/b")])],
                            firstFile: tree.firstFile)
    h.scanner.gate.set(root, .success(built))
    await h.model.open([root]).value
    #expect(h.model.selection == "specs/a/requirements.md", "clause 3.2: expected selection specs/a/requirements.md, got \(describe(h.model.selection))")
    let expected: Set<String> = ["specs", "specs/a"]
    #expect(h.model.expandedFolders == expected, "clause 3.2: expected \(expected), got \(h.model.expandedFolders)")
}

// clear-clause: viewer-window#3.2
@Test("viewer-window#3.2: with the first file at the top, no folder starts open")
func startsWithNoFolderOpen() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    #expect(h.model.expandedFolders == [], "clause 3.2: expected no open folder, got \(h.model.expandedFolders)")
}

// clear-clause: viewer-window#3.2
@Test("viewer-window#3.2: property: exactly the folders holding the first file start open")
func startsOpenProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 32)
    for round in 0..<150 {
        let h = Harness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        let expected = tree.firstFile.map { TreeOracle.ancestorFolders(of: $0.relativePath) } ?? []
        #expect(h.model.selection == tree.firstFile?.relativePath,
                "clause 3.1: round \(round), files \(files): expected selection \(describe(tree.firstFile?.relativePath)), got \(describe(h.model.selection)) \(seedNote(rng))")
        #expect(h.model.expandedFolders == expected,
                "clause 3.2: round \(round), files \(files): expected \(expected), got \(h.model.expandedFolders) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#3.8
@Test("viewer-window#3.8: a folder whose tree lists no files selects nothing and says so")
func emptyFolder() async {
    let h = Harness()
    let root = url("/tmp/Empty")
    let tree = await h.openFolder(root, files: [])
    #expect(h.model.state == .open(tree), "clause 3.8: expected open(empty tree), got \(describe(h.model.state))")
    #expect(h.model.selection == nil, "clause 3.8: expected no selection, got \(describe(h.model.selection))")
    let expected = ViewerDetail.message(ViewerOracle.noMarkdownFiles(folderName: "Empty"))
    #expect(h.model.detail == expected, "clause 3.8: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.reader.gate.calls.isEmpty, "clause 3.8: expected nothing read, got \(h.reader.gate.calls)")
}

// clear-clause: viewer-window#3.8
@Test("viewer-window#3.8: the empty folder is named by its own name, not the tree's, and selecting nil keeps the message")
func emptyFolderOwnName() async {
    let h = Harness()
    let root = url("/tmp/Empty")
    let tree = await h.openFolder(root, name: "Tools", files: [])
    let expected = ViewerDetail.message(ViewerOracle.noMarkdownFiles(folderName: "Empty"))
    #expect(h.model.detail == expected, "clause 3.8: expected \(describe(expected)), got \(describe(h.model.detail))")
    await h.model.select(nil).value
    #expect(h.model.detail == expected, "clause 3.8: expected the same message after select(nil), got \(describe(h.model.detail))")
    #expect(h.model.state == .open(tree), "clause 3.8: expected the tree open, got \(describe(h.model.state))")
}

// clear-clause: viewer-window#3.8, viewer-window#5.12
@Test("viewer-window#3.8: example, a tree listing clear/VERSION and no first file selects nothing and asks for a file")
func filesButNoFirstFile() async {
    let h = Harness()
    let root = url("/tmp/P")
    let version = ProjectFile(name: "VERSION", relativePath: "clear/VERSION", url: root.appendingPathComponent("clear/VERSION"))
    let folder = ProjectFolder(name: "clear", relativePath: "clear", items: [.file(version)])
    let tree = ProjectTree(kind: .folder, root: root, name: "P", items: [.folder(folder)], firstFile: nil)
    h.scanner.gate.set(root, .success(tree))
    await h.model.open([root]).value
    #expect(h.model.state == .open(tree), "clause 3.8: expected open(tree), got \(describe(h.model.state))")
    #expect(h.model.selection == nil, "clause 3.8: expected no selection, got \(describe(h.model.selection))")
    let expected = ViewerDetail.message(ViewerOracle.noFileSelected)
    #expect(h.model.detail == expected, "clause 3.8: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.reader.gate.calls.isEmpty, "clause 3.8: expected nothing read, got \(h.reader.gate.calls)")
}

// clear-clause: viewer-window#3.4
@Test("viewer-window#3.4: an unreadable folder fails with the permission message")
func failedUnreadable() async { await failedOpen(.unreadable, name: "Locked") }

// clear-clause: viewer-window#3.4
@Test("viewer-window#3.4: a missing folder fails with the no-longer-exists message")
func failedNotFound() async { await failedOpen(.notFound, name: "Gone") }

// clear-clause: viewer-window#3.4
@Test("viewer-window#3.4: a file that isn't Markdown fails with the not-a-Markdown-file message")
func failedNotMarkdown() async { await failedOpen(.notMarkdown, name: "a.txt") }

func failedOpen(_ error: ProjectFilesError, name: String) async {
    let h = Harness()
    let target = url("/tmp/\(name)")
    h.scanner.gate.set(target, .failure(error))
    await h.model.open([target]).value
    #expect(h.model.state == .failed(target, error), "clause 3.4: expected failed(\(target.path), \(error)), got \(describe(h.model.state))")
    let expected = ViewerDetail.message(ViewerOracle.cantOpen(target, error))
    #expect(h.model.detail == expected, "clause 3.4: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.selection == nil, "clause 3.4: expected nothing selected, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders == [], "clause 3.4: expected nothing in the sidebar, got \(h.model.expandedFolders)")
}

// clear-clause: viewer-window#3.4
@Test("viewer-window#3.4: a cancelled open that no newer open superseded fails with the cancelled message")
func failedCancelled() async { await failedOpen(.cancelled, name: "P") }

// clear-clause: viewer-window#3.4
@Test("viewer-window#3.4: a failed open replaces an open folder, leaving nothing in the sidebar")
func failedOpenReplacesTree() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["a.md", "d/b.md"])
    let target = url("/tmp/Locked")
    h.scanner.gate.set(target, .failure(.unreadable))
    await h.model.open([target]).value
    #expect(h.model.state == .failed(target, .unreadable), "clause 3.4: expected failed(/tmp/Locked, unreadable), got \(describe(h.model.state))")
    #expect(h.model.selection == nil, "clause 3.4: expected no selection, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders == [], "clause 3.4: expected no open folders, got \(h.model.expandedFolders)")
}

// clear-clause: viewer-window#3.6
@Test("viewer-window#3.6: while loading, nothing is selected or listed and a progress message shows")
func loadingMessage() async {
    let h = Harness()
    let root = url("/tmp/P")
    h.stage(folder: root, files: ["README.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await waitForScan(h, root, clause: "3.6")
    #expect(h.model.selection == nil, "clause 3.6: expected no selection, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders == [], "clause 3.6: expected no open folders, got \(h.model.expandedFolders)")
    let expected = ViewerDetail.message(ViewerOracle.opening(root))
    #expect(h.model.detail == expected, "clause 3.6: expected \(describe(expected)), got \(describe(h.model.detail))")
    h.scanner.gate.release(root)
    await task.value
}

// clear-clause: viewer-window#3.6
@Test("viewer-window#3.6: loading replaces what was open, selection and open folders included")
func loadingReplacesOpen() async {
    let h = Harness()
    await h.openFolder(url("/tmp/A"), files: ["specs/a/x.md", "README.md"])
    await h.model.select("README.md").value
    h.model.setFolder("specs", expanded: true)
    let b = url("/tmp/B")
    h.stage(folder: b, files: ["b.md"])
    h.scanner.gate.hold(b)
    let task = h.model.open([b])
    await waitForScan(h, b, clause: "3.6")
    #expect(h.model.selection == nil, "clause 3.6: expected no selection, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders == [], "clause 3.6: expected no open folders, got \(h.model.expandedFolders)")
    let expected = ViewerDetail.message(ViewerOracle.opening(b))
    #expect(h.model.detail == expected, "clause 3.6: expected \(describe(expected)), got \(describe(h.model.detail))")
    h.scanner.gate.release(b)
    await task.value
}

// clear-clause: viewer-window#3.5
@Test("viewer-window#3.5: opening again cancels the earlier scan and shows only the newer result")
func newerOpenWins() async {
    let h = Harness()
    let a = url("/tmp/A"), b = url("/tmp/B")
    h.stage(folder: a, files: ["a.md"])
    h.scanner.gate.hold(a)
    let taskA = h.model.open([a])
    await waitForScan(h, a, clause: "3.5")
    let treeB = await h.openFolder(b, files: ["b.md"])
    #expect(h.model.state == .open(treeB), "clause 3.5: expected /tmp/B's tree, got \(describe(h.model.state))")
    h.scanner.gate.release(a)
    await taskA.value
    #expect(h.model.state == .open(treeB), "clause 3.5: expected still /tmp/B's tree after A's scan returned, got \(describe(h.model.state))")
    #expect(h.model.selection == "b.md", "clause 3.5: expected selection b.md, got \(describe(h.model.selection))")
    #expect(h.scanner.gate.cancelledCount(a) == 1, "clause 3.5: expected /tmp/A's scan cancelled once, got \(h.scanner.gate.cancelledCount(a))")
    #expect(h.scanner.gate.cancelledCount(b) == 0, "clause 3.5: expected /tmp/B's scan not cancelled, got \(h.scanner.gate.cancelledCount(b))")
}

// clear-clause: viewer-window#3.5
@Test("viewer-window#3.5: an earlier scan returning a tree first never shows it")
func earlierTreeNeverShown() async {
    let h = Harness()
    let a = url("/tmp/A"), b = url("/tmp/B")
    h.stage(folder: a, files: ["a.md"])
    h.stage(folder: b, files: ["b.md"])
    h.scanner.gate.hold(a)
    h.scanner.gate.hold(b)
    let taskA = h.model.open([a])
    await waitForScan(h, a, clause: "3.5")
    let taskB = h.model.open([b])
    await waitForScan(h, b, clause: "3.5")
    h.scanner.gate.release(a)
    await taskA.value
    #expect(h.model.state == .loading(b), "clause 3.5: expected loading(/tmp/B) after A's tree returned first, got \(describe(h.model.state))")
    #expect(h.model.selection == nil, "clause 3.5: expected no selection from A's tree, got \(describe(h.model.selection))")
    h.scanner.gate.release(b)
    await taskB.value
    #expect(h.model.selection == "b.md", "clause 3.5: expected selection b.md, got \(describe(h.model.selection))")
    if case .open(let tree) = h.model.state {
        #expect(tree.name == "B", "clause 3.5: expected /tmp/B's tree, got \(tree.name)")
    } else {
        Issue.record("clause 3.5: expected an open tree, got \(describe(h.model.state))")
    }
}

// clear-clause: viewer-window#3.5
@Test("viewer-window#3.5: an earlier scan failing after a newer open never shows its failure")
func earlierFailureNeverShown() async {
    let h = Harness()
    let a = url("/tmp/A"), b = url("/tmp/B")
    h.scanner.gate.set(a, .failure(.unreadable))
    h.scanner.gate.hold(a)
    let taskA = h.model.open([a])
    await waitForScan(h, a, clause: "3.5")
    let treeB = await h.openFolder(b, files: ["b.md"])
    h.scanner.gate.release(a)
    await taskA.value
    #expect(h.model.state == .open(treeB), "clause 3.5: expected /tmp/B's tree after A's failure, got \(describe(h.model.state))")
    #expect(h.model.windowTitle == "B", "clause 3.5: expected title B, got \(h.model.windowTitle)")
    // The scan that was cancelled may report `.cancelled`; that, too, must not show.
    let c = url("/tmp/C"), d = url("/tmp/D")
    h.scanner.gate.set(c, .failure(.cancelled))
    h.scanner.gate.hold(c)
    let taskC = h.model.open([c])
    await waitForScan(h, c, clause: "3.5")
    let treeD = await h.openFolder(d, files: ["d.md"])
    h.scanner.gate.release(c)
    await taskC.value
    #expect(h.model.state == .open(treeD), "clause 3.5: expected /tmp/D's tree after C's cancelled error, got \(describe(h.model.state))")
}

// clear-clause: viewer-window#3.5
@Test("viewer-window#3.5: an earlier open's first-file read returning after a newer open never replaces it")
func earlierFirstFileReadNeverShown() async {
    let h = Harness()
    let a = url("/tmp/A"), b = url("/tmp/B")
    h.stage(folder: a, files: ["a.md"])
    h.reader.gate.set(url("/tmp/A/a.md"), .success("old A"))
    h.reader.gate.hold(url("/tmp/A/a.md"))
    let taskA = h.model.open([a])
    await waitForRead(h, url("/tmp/A/a.md"), clause: "3.5")
    let treeB = await h.openFolder(b, files: ["b.md"])
    h.reader.gate.release(url("/tmp/A/a.md"))
    await taskA.value
    #expect(h.model.state == .open(treeB), "clause 3.5: expected /tmp/B's tree, got \(describe(h.model.state))")
    #expect(h.model.selection == "b.md", "clause 3.5: expected selection b.md, got \(describe(h.model.selection))")
    let expected = ViewerDetail.document(MarkdownDocument(text: "text of /tmp/B/b.md", relativePath: "b.md"))
    #expect(h.model.detail == expected, "clause 3.5: expected \(describe(expected)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#3.5, viewer-window#5.12
@Test("viewer-window#3.5: a read held across select(nil) never replaces the No File Selected message")
func readAcrossSelectNil() async {
    let h = Harness()
    await h.openFolder(url("/tmp/P"), files: ["a.md", "b.md"])
    let b = url("/tmp/P/b.md")
    h.reader.gate.set(b, .success("B"))
    h.reader.gate.hold(b)
    let task = h.model.select("b.md")
    await waitForRead(h, b, clause: "3.5")
    await h.model.select(nil).value
    h.reader.gate.release(b)
    await task.value
    let expected = ViewerDetail.message(ViewerOracle.noFileSelected)
    #expect(h.model.detail == expected, "clause 5.12: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.selection == nil, "clause 5.12: expected no selection, got \(describe(h.model.selection))")
}

// clear-clause: viewer-window#4.1
@Test("viewer-window#4.1: opening a Markdown file lists just that file, selects it and shows it")
func openSingleFile() async {
    let h = Harness()
    let file = url("/tmp/P/notes.md")
    let tree = TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")
    h.scanner.gate.set(file, .success(tree))
    h.reader.gate.set(url("/tmp/P/notes.md"), .success("# Notes"))
    await h.model.open([file]).value
    #expect(h.model.state == .open(tree), "clause 4.1: expected open(single-file tree), got \(describe(h.model.state))")
    #expect(h.model.selection == "notes.md", "clause 4.1: expected selection notes.md, got \(describe(h.model.selection))")
    let expected = MarkdownDocument(text: "# Notes", relativePath: "notes.md")
    #expect(h.model.detail == .document(expected), "clause 4.1: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.reader.gate.calls == ["/tmp/P/notes.md"], "clause 4.1: expected the file read once, got \(h.reader.gate.calls)")
}

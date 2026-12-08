import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract

// Requirement 8: editing in Markdown Studio from the sidebar's shortcut menu (clauses 8.5 to 8.7).

/// The model's observable state that the sidebar's Edit items must not change.
private func menuSnapshot(_ h: WatchHarness) -> String {
    "tabs \(FullHarness.text(of: h.model)), selection \(describe(h.model.selection)), expanded \(h.model.expandedFolders.sorted()), detail \(describe(h.model.detail))"
}

private func requestPaths(_ h: WatchHarness) -> [[String]] { h.editor.requests.map { $0.map(\.path) } }

private let specFiles = ["README.md", "specs/a/requirements.md", "specs/a/deltas/CV-1-add.md"]

/// Opens `/tmp/P` for `files`, then holds back and fails a scan of `/tmp/Q`, calling `body` while it loads and again
/// after it failed, and then with nothing open at all.
@MainActor
private func inStatesWithoutMenu(clause: String, files: [String], installed: Bool = true,
                                 _ body: (WatchHarness, String) async -> Void) async {
    let h = WatchHarness(markdownStudioInstalled: installed)
    await h.openFolder(url("/tmp/P"), files: files)
    let q = url("/tmp/Q")
    h.scanner.gate.hold(q)
    h.scanner.gate.set(q, .failure(.notFound))
    let task = h.model.open([q])
    _ = await waitUntil(clause: clause, "the scanner was asked for /tmp/Q") { h.scanner.gate.callCount(q) >= 1 }
    await body(h, "while /tmp/Q loads")
    h.scanner.gate.release(q)
    _ = await finishes(task, clause: clause, "opening /tmp/Q, which fails with .notFound")
    await body(h, "after /tmp/Q failed to open")
    let nothing = WatchHarness(markdownStudioInstalled: installed)
    await body(nothing, "with nothing open")
}

// MARK: 8.5

// clear-clause: viewer-window#8.5
@Test("viewer-window#8.5: with Markdown Studio installed a file offers Edit, a folder with files of its own offers Edit All Files, others none")
func menuItemsInstalled() async {
    let h = WatchHarness(markdownStudioInstalled: true)
    await h.openFolder(url("/tmp/P"), files: specFiles)
    let expected: [(String, ViewerEditMenuItem)] = [
        ("README.md", .editFile), ("specs/a", .editAllFiles), ("specs/a/deltas", .editAllFiles),
        ("specs", .hidden), ("nope.md", .hidden),
    ]
    for (path, item) in expected {
        let actual = h.model.editMenuItem(for: path)
        #expect(actual == item, "clause 8.5: editMenuItem(for: \(path.debugDescription)): expected \(item), got \(actual)")
    }
}

// clear-clause: viewer-window#8.5
@Test("viewer-window#8.5: with Markdown Studio not installed every path's menu item is hidden")
func menuItemsNotInstalled() async {
    let h = WatchHarness(markdownStudioInstalled: false)
    await h.openFolder(url("/tmp/P"), files: specFiles)
    for path in ["README.md", "specs/a", "specs/a/deltas", "specs", "nope.md"] {
        let actual = h.model.editMenuItem(for: path)
        #expect(actual == .hidden, "clause 8.5: not installed, editMenuItem(for: \(path.debugDescription)): expected .hidden, got \(actual)")
    }
    // makeModel(scanner:reader:) finds no Markdown Studio.
    let plain = Harness()
    await plain.openFolder(url("/tmp/P"), files: specFiles)
    for path in ["README.md", "specs/a", "specs/a/deltas", "specs", "nope.md"] {
        let actual = plain.model.editMenuItem(for: path)
        #expect(actual == .hidden, "clause 8.5: makeModel(scanner:reader:), editMenuItem(for: \(path.debugDescription)): expected .hidden, got \(actual)")
    }
}

// clear-clause: viewer-window#8.5
@Test("viewer-window#8.5: while another folder loads, after it failed to open, and with nothing open, the item is hidden")
func menuItemsLoadingFailedNothingOpen() async {
    await inStatesWithoutMenu(clause: "8.5", files: specFiles) { h, state in
        for path in ["README.md", "specs/a", "specs/a/deltas", "specs"] {
            let actual = h.model.editMenuItem(for: path)
            #expect(actual == .hidden, "clause 8.5: \(state), editMenuItem(for: \(path.debugDescription)): expected .hidden, got \(actual)")
        }
    }
    let nothing = WatchHarness()
    #expect(nothing.model.editMenuItem(for: "README.md") == .hidden, "clause 8.5: with nothing open, editMenuItem(for: \"README.md\"): expected .hidden, got \(nothing.model.editMenuItem(for: "README.md"))")
}

// clear-clause: viewer-window#8.5
@Test("viewer-window#8.5: an editor found after the model was made shows the items from the next file shown")
func menuItemsAvailabilityChecked() async {
    let h = WatchHarness(markdownStudioInstalled: false)
    #expect(h.model.editMenuItem(for: "README.md") == .hidden, "clause 8.5: not installed when the model is made, nothing open: expected .hidden, got \(h.model.editMenuItem(for: "README.md"))")
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    h.editor.isAvailable = true
    #expect(h.model.editMenuItem(for: "README.md") == .hidden, "clause 8.5: installed since, no file shown since: expected .hidden, got \(h.model.editMenuItem(for: "README.md"))")
    #expect(h.model.editMenuItem(for: "specs/a") == .hidden, "clause 8.5: installed since, no file shown since, folder specs/a: expected .hidden, got \(h.model.editMenuItem(for: "specs/a"))")
    await h.model.select("specs/a/requirements.md").value
    #expect(h.model.detail == h.document("text of /tmp/P/specs/a/requirements.md", "specs/a/requirements.md"), "clause 8.5: instrument fault: expected requirements.md shown, got \(describe(h.model.detail))")
    #expect(h.model.editMenuItem(for: "README.md") == .editFile, "clause 8.5: a file shown after it was installed: expected .editFile, got \(h.model.editMenuItem(for: "README.md"))")
}

// clear-clause: viewer-window#8.5
@Test("viewer-window#8.5: must not offer an item for a folder whose listed files are all in its sub-folders, or for what isn't listed")
func menuItemsMustNotOffer() async {
    var rng = SplitMix64.fromEnvironment(offset: 85)
    for round in 0..<60 {
        let h = WatchHarness(markdownStudioInstalled: true)
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        for folder in TreeOracle.allFolders(tree.items) where EditMenuOracle.directFiles(ofFolder: folder, in: tree)?.isEmpty == true {
            let actual = h.model.editMenuItem(for: folder)
            #expect(actual == .hidden, "clause 8.5: round \(round), files \(files), folder \(folder) holds only folders: expected .hidden, got \(actual) \(seedNote(rng))")
        }
        for path in ["nope.md", "", "/", "README.md/", "x/y.md", "../README.md", "/tmp/P/README.md"] where !EditMenuOracle.isListedFile(path, in: tree) {
            let actual = h.model.editMenuItem(for: path)
            #expect(actual == .hidden, "clause 8.5: round \(round), files \(files), \(path.debugDescription) isn't listed: expected .hidden, got \(actual) \(seedNote(rng))")
        }
        let off = WatchHarness(markdownStudioInstalled: false)
        await off.openFolder(url("/tmp/P"), files: files)
        for path in EditMenuOracle.probes(for: tree) {
            let actual = off.model.editMenuItem(for: path)
            #expect(actual == .hidden, "clause 8.5: round \(round), files \(files), not installed, \(path.debugDescription): expected .hidden, got \(actual) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#8.5
@Test("viewer-window#8.5: property: the item follows the oracle for every listed path and for unlisted ones")
func menuItemsProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 850)
    for round in 0..<120 {
        let installed = Int.random(in: 0..<5, using: &rng) != 0
        let h = WatchHarness(markdownStudioInstalled: installed)
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        for path in EditMenuOracle.probes(for: tree) {
            let expected = EditMenuOracle.item(for: path, in: tree, installed: installed)
            let actual = h.model.editMenuItem(for: path)
            #expect(actual == expected, "clause 8.5: round \(round), files \(files), installed \(installed), \(path.debugDescription): expected \(expected), got \(actual) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#8.5
// clear-needs: app
@Test("viewer-window#8.5: the shortcut menu offers the Edit items after Show in Finder; a folder holding only folders offers none",
      .disabled("NOT RUN: needs app: with Markdown Studio installed, Control-click a file in the sidebar: the menu shows Open in New Tab, a divider, Show in Finder, then Edit in Markdown Studio. Control-click a folder that holds files: Edit All Files in Markdown Studio is in that place. Control-click a folder that holds only folders: the menu shows Open in New Tab, a divider and Show in Finder, and no Edit item"))
func menuItemsInRunningApp() {}

// MARK: 8.6

// clear-clause: viewer-window#8.6
@Test("viewer-window#8.6: Edit in Markdown Studio on a listed file asks the editor once, for that one file, and changes nothing else")
func editFileAsksEditor() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    let before = menuSnapshot(h)
    let expandedBefore = h.model.expandedFolders
    #expect(FullHarness.text(of: h.model) == "[README.md*]", "clause 8.6: instrument fault: expected the tabs [README.md*], got \(FullHarness.text(of: h.model))")
    await h.model.editInMarkdownStudio("specs/a/requirements.md").value
    #expect(h.editor.requests.count == 1, "clause 8.6: expected the editor asked once, got \(h.editor.requests.count) time(s): \(requestPaths(h))")
    #expect(h.editor.requests.first?.count == 1, "clause 8.6: expected one request holding one file URL, got \(requestPaths(h))")
    #expect(h.editor.requests.first?.allSatisfy(\.isFileURL) == true, "clause 8.6: expected a file URL, got \(h.editor.requests)")
    #expect(requestPaths(h) == [["/tmp/P/specs/a/requirements.md"]], "clause 8.6: expected [[/tmp/P/specs/a/requirements.md]], got \(requestPaths(h))")
    #expect(FullHarness.text(of: h.model) == "[README.md*]", "clause 8.6: expected the tabs [README.md*], got \(FullHarness.text(of: h.model))")
    #expect(h.model.selection == "README.md", "clause 8.6: expected selection README.md, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders == expandedBefore, "clause 8.6: expected expandedFolders \(expandedBefore.sorted()), got \(h.model.expandedFolders.sorted())")
    #expect(menuSnapshot(h) == before, "clause 8.6: expected the state \(before), got \(menuSnapshot(h))")
}

// clear-clause: viewer-window#8.6
@Test("viewer-window#8.6: when Markdown Studio can't open the file an alert names the file and gives the reason")
func editFileFailureAlert() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    #expect(h.model.alert == nil, "clause 8.6: instrument fault: expected no alert before choosing, got \(describe(h.model.alert))")
    h.editor.failEdits(with: "The application can't be opened.")
    await h.model.editInMarkdownStudio("specs/a/requirements.md").value
    let expected = ViewerMessage(title: "Can't Open “requirements.md” in Markdown Studio", text: "The application can't be opened.", offersOpenButton: false)
    #expect(h.model.alert == expected, "clause 8.6: expected \(describe(expected)), got \(describe(h.model.alert))")
    h.model.alert = nil
    #expect(h.model.alert == nil, "clause 8.6: expected the alert dismissed by setting nil, got \(describe(h.model.alert))")
}

// clear-clause: viewer-window#8.6
@Test("viewer-window#8.6: a path that isn't listed, or any file with Markdown Studio not installed, doesn't ask the editor")
func editFileNotOffered() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    await h.model.editInMarkdownStudio("nope.md").value
    #expect(h.editor.requests.isEmpty, "clause 8.6: editInMarkdownStudio(\"nope.md\"), not listed: expected no request, got \(requestPaths(h))")
    let off = WatchHarness(markdownStudioInstalled: false)
    await off.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    for path in ["README.md", "specs/a/requirements.md"] {
        await off.model.editInMarkdownStudio(path).value
        #expect(off.editor.requests.isEmpty, "clause 8.6: not installed, editInMarkdownStudio(\(path.debugDescription)): expected no request, got \(requestPaths(off))")
    }
}

// clear-clause: viewer-window#8.6
@Test("viewer-window#8.6: must not ask while the menu doesn't offer the item: loading, failed, nothing open, unlisted paths")
func editFileMustNotAskWhenNotOffered() async {
    await inStatesWithoutMenu(clause: "8.6", files: ["README.md", "specs/a/requirements.md"]) { h, state in
        await h.model.editInMarkdownStudio("README.md").value
        await h.model.editInMarkdownStudio("specs/a/requirements.md").value
        #expect(h.editor.requests.isEmpty, "clause 8.6: \(state): expected no request, got \(requestPaths(h))")
    }
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md"])
    for path in ["", "/", "specs/a/requirements", "README.md/", "../README.md", "/tmp/P/README.md", "specs/../README.md", "nope.md"] {
        await h.model.editInMarkdownStudio(path).value
    }
    #expect(h.editor.requests.isEmpty, "clause 8.6: unlisted paths: expected no request, got \(requestPaths(h))")
}

// clear-clause: viewer-window#8.6
@Test("viewer-window#8.6: must not change the tabs, the selection or the open folders, even when the editor fails")
func editFileMustNotChangeState() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md", "specs/b/x.md"])
    await h.model.select("specs/b/x.md").value
    await h.model.newTab().value
    h.model.setFolder("specs/a", expanded: false)
    let before = menuSnapshot(h)
    await h.model.editInMarkdownStudio("README.md").value
    #expect(menuSnapshot(h) == before, "clause 8.6: after a successful ask: expected \(before), got \(menuSnapshot(h))")
    h.editor.failEdits(with: "The application can't be opened.")
    await h.model.editInMarkdownStudio("specs/a/requirements.md").value
    #expect(menuSnapshot(h) == before, "clause 8.6: after a failed ask: expected \(before), got \(menuSnapshot(h))")
    #expect(requestPaths(h) == [["/tmp/P/README.md"], ["/tmp/P/specs/a/requirements.md"]], "clause 8.6: expected one request per choice, [[/tmp/P/README.md], [/tmp/P/specs/a/requirements.md]], got \(requestPaths(h))")
}

// clear-clause: viewer-window#8.6
@Test("viewer-window#8.6: property: each listed file is asked for by itself alone, once, and the state is unchanged")
func editFileProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 860)
    for round in 0..<120 {
        let h = WatchHarness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath)
        let before = menuSnapshot(h)
        var expected: [[String]] = []
        for _ in 0..<6 {
            let path = listed.randomElement(using: &rng)!
            expected.append(["/tmp/P/" + path])
            await h.model.editInMarkdownStudio(path).value
            await h.model.editInMarkdownStudio(path + "-unlisted").value
        }
        #expect(requestPaths(h) == expected, "clause 8.6: round \(round), files \(files): expected \(expected), got \(requestPaths(h)) \(seedNote(rng))")
        #expect(menuSnapshot(h) == before, "clause 8.6: round \(round), files \(files): expected the state \(before), got \(menuSnapshot(h)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#8.6
// clear-needs: app
@Test("viewer-window#8.6: Edit in Markdown Studio on a file other than the shown one opens it there and leaves CLEARView's tabs as they were",
      .disabled("NOT RUN: needs app: with Markdown Studio installed, Control-click a file other than the shown one in the sidebar and choose Edit in Markdown Studio: the file opens in Markdown Studio, which comes to the front; CLEARView's tabs, selected row and open folders are as they were"))
func editFileInRunningApp() {}

// MARK: 8.7

// clear-clause: viewer-window#8.7
@Test("viewer-window#8.7: Edit All Files on a folder asks once for the files listed directly in it, in the sidebar's order, none from sub-folders")
func editAllFilesAsksEditor() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["specs/a/requirements.md", "specs/a/notes.md", "specs/a/deltas/CV-1-add.md"])
    await h.model.editInMarkdownStudio("specs/a").value
    #expect(h.editor.requests.count == 1, "clause 8.7: expected the editor asked once, got \(h.editor.requests.count) time(s): \(requestPaths(h))")
    #expect(h.editor.requests.first?.count == 2, "clause 8.7: expected one request holding two file URLs, got \(requestPaths(h))")
    #expect(h.editor.requests.first?.allSatisfy(\.isFileURL) == true, "clause 8.7: expected file URLs, got \(h.editor.requests)")
    #expect(requestPaths(h) == [["/tmp/P/specs/a/notes.md", "/tmp/P/specs/a/requirements.md"]], "clause 8.7: expected [[/tmp/P/specs/a/notes.md, /tmp/P/specs/a/requirements.md]], got \(requestPaths(h))")
}

// clear-clause: viewer-window#8.7
@Test("viewer-window#8.7: Edit All Files on a folder whose files are all in its sub-folders doesn't ask the editor")
func editAllFilesFolderOfFolders() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["specs/a/requirements.md", "specs/a/notes.md", "specs/a/deltas/CV-1-add.md"])
    await h.model.editInMarkdownStudio("specs").value
    #expect(h.editor.requests.isEmpty, "clause 8.7: editInMarkdownStudio(\"specs\"), whose files are all in its sub-folders: expected no request, got \(requestPaths(h))")
}

// clear-clause: viewer-window#8.7
@Test("viewer-window#8.7: when Markdown Studio can't open the files an alert names the folder and gives the reason")
func editAllFilesFailureAlert() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["specs/a/requirements.md", "specs/a/notes.md", "specs/a/deltas/CV-1-add.md"])
    #expect(h.model.alert == nil, "clause 8.7: instrument fault: expected no alert before choosing, got \(describe(h.model.alert))")
    h.editor.failEdits(with: "The application can't be opened.")
    await h.model.editInMarkdownStudio("specs/a").value
    let expected = ViewerMessage(title: "Can't Open the Files in “a” in Markdown Studio", text: "The application can't be opened.", offersOpenButton: false)
    #expect(h.model.alert == expected, "clause 8.7: expected \(describe(expected)), got \(describe(h.model.alert))")
    h.model.alert = nil
    #expect(h.model.alert == nil, "clause 8.7: expected the alert dismissed by setting nil, got \(describe(h.model.alert))")
}

// clear-clause: viewer-window#8.7
@Test("viewer-window#8.7: must not ask for a file in a sub-folder or for anything but listed files, or more than once per choice")
func editAllFilesMustNotAskForMore() async {
    let h = WatchHarness()
    let files = ["top.md", "specs/a/requirements.md", "specs/a/notes.md", "specs/a/deltas/CV-1-add.md", "specs/a/deltas/CV-2-add.md", "specs/b/c/deep.md"]
    await h.openFolder(url("/tmp/P"), files: files)
    await h.model.editInMarkdownStudio("specs/a/deltas").value
    #expect(requestPaths(h) == [["/tmp/P/specs/a/deltas/CV-1-add.md", "/tmp/P/specs/a/deltas/CV-2-add.md"]], "clause 8.7: specs/a/deltas: expected one request for its two files, got \(requestPaths(h))")
    await h.model.editInMarkdownStudio("specs/a").value
    #expect(requestPaths(h).last == ["/tmp/P/specs/a/notes.md", "/tmp/P/specs/a/requirements.md"], "clause 8.7: specs/a: expected its own two files only, got \(requestPaths(h).last.map(describe) ?? "no request")")
    #expect(requestPaths(h).count == 2, "clause 8.7: expected one request per choice (2), got \(requestPaths(h).count): \(requestPaths(h))")
    for path in ["specs", "specs/b", "nope", "specs/zzz", "", "/", "specs/", "specs/a/", "../specs/a", "/tmp/P/specs/a", "specs/a/notes"] {
        await h.model.editInMarkdownStudio(path).value
    }
    #expect(requestPaths(h).count == 2, "clause 8.7: folders with no files of their own and unlisted paths: expected no further request, got \(requestPaths(h))")
}

// clear-clause: viewer-window#8.7
@Test("viewer-window#8.7: must not ask while the menu doesn't offer the item: not installed, loading, failed, nothing open")
func editAllFilesMustNotAskWhenNotOffered() async {
    let files = ["specs/a/requirements.md", "specs/a/notes.md", "specs/a/deltas/CV-1-add.md"]
    await inStatesWithoutMenu(clause: "8.7", files: files) { h, state in
        await h.model.editInMarkdownStudio("specs/a").value
        await h.model.editInMarkdownStudio("specs/a/deltas").value
        #expect(h.editor.requests.isEmpty, "clause 8.7: \(state): expected no request, got \(requestPaths(h))")
    }
    let off = WatchHarness(markdownStudioInstalled: false)
    await off.openFolder(url("/tmp/P"), files: files)
    await off.model.editInMarkdownStudio("specs/a").value
    #expect(off.editor.requests.isEmpty, "clause 8.7: not installed: expected no request, got \(requestPaths(off))")
}

// clear-clause: viewer-window#8.7
@Test("viewer-window#8.7: must not change the tabs, the selection or the open folders, even when the editor fails")
func editAllFilesMustNotChangeState() async {
    let h = WatchHarness()
    await h.openFolder(url("/tmp/P"), files: ["README.md", "specs/a/requirements.md", "specs/a/notes.md", "specs/b/x.md"])
    await h.model.select("specs/b/x.md").value
    await h.model.newTab().value
    h.model.setFolder("specs/a", expanded: false)
    let before = menuSnapshot(h)
    await h.model.editInMarkdownStudio("specs/a").value
    #expect(menuSnapshot(h) == before, "clause 8.7: after a successful ask: expected \(before), got \(menuSnapshot(h))")
    h.editor.failEdits(with: "The application can't be opened.")
    await h.model.editInMarkdownStudio("specs/a").value
    #expect(menuSnapshot(h) == before, "clause 8.7: after a failed ask: expected \(before), got \(menuSnapshot(h))")
    #expect(requestPaths(h).count == 2, "clause 8.7: expected one request per choice (2), got \(requestPaths(h))")
}

// clear-clause: viewer-window#8.7
@Test("viewer-window#8.7: property: each folder asks once for exactly its own listed files in the sidebar's order, or not at all")
func editAllFilesProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 870)
    for round in 0..<120 {
        let h = WatchHarness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        let folders = TreeOracle.allFolders(tree.items)
        let before = menuSnapshot(h)
        var expected: [[String]] = []
        for _ in 0..<6 {
            guard let folder = folders.randomElement(using: &rng) else { break }
            let own = EditMenuOracle.directFiles(ofFolder: folder, in: tree)!.map { "/tmp/P/" + $0.relativePath }
            if !own.isEmpty { expected.append(own) }
            await h.model.editInMarkdownStudio(folder).value
            #expect(requestPaths(h) == expected, "clause 8.7: round \(round), files \(files), folder \(folder): expected \(expected), got \(requestPaths(h)) \(seedNote(rng))")
        }
        #expect(menuSnapshot(h) == before, "clause 8.7: round \(round), files \(files): expected the state \(before), got \(menuSnapshot(h)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#8.7
// clear-needs: app
@Test("viewer-window#8.7: Edit All Files for a spec's folder opens its own files in Markdown Studio and none from its sub-folders",
      .disabled("NOT RUN: needs app: with Markdown Studio installed, Control-click a spec's folder in the sidebar and choose Edit All Files in Markdown Studio: its requirements.md opens in Markdown Studio, which comes to the front, and none of the files in its deltas or findings folders; Markdown Studio places each file it opens as its File ▸ Open Documents In setting says"))
func editAllFilesInRunningApp() {}

// MARK: 8.5 to 8.7, input from outside

// clear-clause: viewer-window#8.7, viewer-window#8.6, viewer-window#8.5
@Test("viewer-window#8.7: fuzz: arbitrary path text never crashes, and asks the editor only for listed files and folders' own files")
func editMenuFuzz() async {
    var rng = SplitMix64.fromEnvironment(offset: 87)
    let alphabet = Array("abcREADME./ -_é\u{0}\n\\*?#%")
    for round in 0..<150 {
        let h = WatchHarness()
        let files = TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(url("/tmp/P"), files: files)
        let listed = Set(TreeOracle.allFiles(tree.items).map(\.relativePath))
        for _ in 0..<8 {
            let path = String((0..<Int.random(in: 0...12, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
            let item = h.model.editMenuItem(for: path)
            let expected = EditMenuOracle.item(for: path, in: tree, installed: true)
            #expect(item == expected, "clause 8.5: round \(round), files \(files), \(path.debugDescription): expected \(expected), got \(item) \(seedNote(rng))")
            let before = h.editor.requests.count
            await h.model.editInMarkdownStudio(path).value
            let asked = Array(h.editor.requests.dropFirst(before))
            if listed.contains(path) {
                #expect(requestPaths(h).suffix(asked.count) == [["/tmp/P/" + path]], "clause 8.6: round \(round), \(path.debugDescription): expected one request for it, got \(asked.map { $0.map(\.path) }) \(seedNote(rng))")
            } else if item == .editAllFiles {
                let own = EditMenuOracle.directFiles(ofFolder: path, in: tree)!.map { "/tmp/P/" + $0.relativePath }
                #expect(asked.map { $0.map(\.path) } == [own], "clause 8.7: round \(round), folder \(path.debugDescription): expected \(own), got \(asked.map { $0.map(\.path) }) \(seedNote(rng))")
            } else {
                #expect(asked.isEmpty, "clause 8.5: round \(round), \(path.debugDescription), menu item \(item): expected no request, got \(asked.map { $0.map(\.path) }) \(seedNote(rng))")
            }
        }
    }
}

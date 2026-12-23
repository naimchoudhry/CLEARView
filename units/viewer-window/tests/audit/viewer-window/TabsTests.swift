import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 10: tabs. "The tabs are [a.md, b.md*]" is `FullHarness.tabsText`.

private let abc = ["a.md", "b.md", "c.md"]

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: a new model has no tabs")
func tabNewModel() {
    let h = FullHarness()
    #expect(h.model.tabs.isEmpty, "clause 10.15: expected tabs [], got \(h.tabsText)")
    #expect(h.model.currentTabID == nil, "clause 10.15: expected currentTabID nil, got \(describe(h.model.currentTabID))")
}

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: opening a folder gives one tab showing its first file")
func tabOpenFolder() async {
    let h = FullHarness()
    // README.md sorts before x.md, and files come before folders (project-files#2.15), so it is the first file (#2.16).
    let tree = await h.openFolder(files: ["README.md", "x.md", "specs/a/requirements.md"])
    #expect(tree.firstFile?.relativePath == "README.md", "clause 10.15: instrument fault: expected the staged tree's first file README.md, got \(describe(tree.firstFile?.relativePath))")
    #expect(h.tabsText == "[README.md*]", "clause 10.15: expected the tabs [README.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: opening a single file gives one tab showing it")
func tabOpenSingleFile() async {
    let h = FullHarness()
    let file = url("/tmp/P/notes.md")
    h.scanner.gate.set(file, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await h.model.open([file]).value
    #expect(h.tabsText == "[notes.md*]", "clause 10.15: expected the tabs [notes.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: opening another folder replaces the tabs, and there are none while it loads")
func tabOpenReplaces() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md"], ["a.md", "b.md"], current: 1)
    let oldIDs = Set(h.model.tabs.map(\.id))
    let q = url("/tmp/Q")
    h.stage(folder: q, files: ["x.md"])
    h.scanner.gate.hold(q)
    let task = h.model.open([q])
    await h.waitScanned(q, clause: "10.15")
    #expect(h.model.tabs.isEmpty, "clause 10.15: expected tabs [] while /tmp/Q loads, got \(h.tabsText)")
    #expect(h.model.currentTabID == nil, "clause 10.15: expected currentTabID nil while loading, got \(describe(h.model.currentTabID))")
    h.scanner.gate.release(q)
    await task.value
    #expect(h.tabsText == "[x.md*]", "clause 10.15: expected the tabs [x.md*], got \(h.tabsText)")
    #expect(oldIDs.isDisjoint(with: h.model.tabs.map(\.id)), "clause 10.15: expected the new tab's id not to be one of the old tabs' \(oldIDs.sorted()), got \(h.model.tabs.map(\.id))")
}

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: a folder with no Markdown files has one tab showing none")
func tabEmptyFolder() async {
    let h = FullHarness()
    await h.openFolder(url("/tmp/Empty"), files: [])
    #expect(h.tabsText == "[-*]", "clause 10.15: expected the tabs [-*], got \(h.tabsText)")
    let expected = ViewerDetail.message(ViewerOracle.noMarkdownFiles(folderName: "Empty"))
    #expect(h.model.detail == expected, "clause 10.15: expected \(describe(expected)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: while an open failed there are no tabs")
func tabFailedOpen() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md"], ["a.md", "b.md"], current: 0)
    let locked = url("/tmp/Locked")
    h.scanner.gate.set(locked, .failure(.unreadable))
    await h.model.open([locked]).value
    #expect(h.model.tabs.isEmpty, "clause 10.15: expected tabs [] after a failed open, got \(h.tabsText)")
    #expect(h.model.currentTabID == nil, "clause 10.15: expected currentTabID nil after a failed open, got \(describe(h.model.currentTabID))")
}

// clear-clause: viewer-window#10.15
@Test("viewer-window#10.15: property: opening any tree gives one tab showing its first file, or none")
func tabOpenProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 101)
    for round in 0..<100 {
        let h = FullHarness()
        let files = Bool.random(using: &rng) && round % 10 == 0 ? [] : TreeGenerator.randomFiles(&rng)
        let tree = await h.openFolder(files: files)
        let expected = "[" + (TreeOracle.first(in: tree.items)?.relativePath ?? "-") + "*]"
        #expect(h.tabsText == expected, "clause 10.15: round \(round): expected the tabs \(expected), got \(h.tabsText) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#10.2
@Test("viewer-window#10.2: selecting a file shows it in the current tab")
func tabSelectShowsInCurrent() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    await h.model.select("c.md").value
    #expect(h.tabsText == "[c.md*, b.md]", "clause 10.2: expected the tabs [c.md*, b.md], got \(h.tabsText)")
    #expect(h.model.selection == "c.md", "clause 10.2: expected selection c.md, got \(describe(h.model.selection))")
    #expect(h.model.detail == h.document("c.md"), "clause 10.2: expected c.md's text, got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#10.2
@Test("viewer-window#10.2: following a link shows the file in the current tab")
func tabLinkShowsInCurrent() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 1)
    await h.model.openLinkedFile("c.md").value
    #expect(h.tabsText == "[a.md, c.md*]", "clause 10.2: expected the tabs [a.md, c.md*], got \(h.tabsText)")
    #expect(h.model.detail == h.document("c.md"), "clause 10.2: expected c.md's text, got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#10.2
@Test("viewer-window#10.2: selecting a folder shows its page in the current tab")
func tabSelectFolderShowsInCurrent() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md", "specs/x.md"], ["a.md", "b.md"], current: 0)
    guard let tree = h.tree else { Issue.record("instrument fault: no tree"); return }
    await h.model.select("specs").value
    #expect(h.tabsText == "[specs*, b.md]", "clause 10.2: expected the tabs [specs*, b.md], got \(h.tabsText)")
    #expect(h.model.selection == "specs", "clause 10.2: expected selection specs, got \(describe(h.model.selection))")
    let page = ViewerFolderPage(relativePath: "specs", purpose: nil, entries: FolderPageOracle.entries(ofFolder: "specs", in: tree))
    #expect(h.model.detail == .folder(page), "clause 10.2: expected \(describe(ViewerDetail.folder(page))), got \(describe(h.model.detail))")
    #expect(h.model.windowSubtitle == "specs", "clause 10.2: expected subtitle specs, got \(h.model.windowSubtitle)")
    #expect(h.model.editButton == .disabled, "clause 10.2: expected the Edit button .disabled while a folder's page shows, got \(h.model.editButton)")
}

// clear-clause: viewer-window#10.2
@Test("viewer-window#10.2: following a link to a folder shows its page in the current tab")
func tabLinkFolderShowsInCurrent() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md", "specs/x.md"], ["a.md", "b.md"], current: 1)
    await h.model.openLinkedFile("specs").value
    #expect(h.tabsText == "[a.md, specs*]", "clause 10.2: expected the tabs [a.md, specs*], got \(h.tabsText)")
    if case .folder(let page) = h.model.detail { #expect(page.relativePath == "specs", "clause 10.2: expected the page of specs, got \(page.relativePath)") }
    else { Issue.record("clause 10.2: expected .folder, got \(describe(h.model.detail))") }
}

// clear-clause: viewer-window#10.2
@Test("viewer-window#10.2: each tab's detail is what its pane shows, as read when it was last current")
func tabDetailPerTab() async {
    let h = FullHarness()
    let b = url("/tmp/P/b.md")
    h.reader.gate.set(b, .success("B one"))
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    h.reader.gate.set(b, .success("B two"))
    #expect(h.model.tabs.count == 2, "clause 10.2: instrument fault: expected 2 tabs, got \(h.tabsText)")
    guard h.model.tabs.count == 2 else { return }
    let expected = h.document("b.md", text: "B one")
    #expect(h.model.tabs[1].detail == expected, "clause 10.2: expected tabs[1].detail \(describe(expected)), got \(describe(h.model.tabs[1].detail))")
    #expect(h.model.tabs[0].detail == h.document("a.md"), "clause 10.2: expected tabs[0].detail to show a.md, got \(describe(h.model.tabs[0].detail))")
}

// clear-clause: viewer-window#10.2
@Test("viewer-window#10.2: the selection, detail, subtitle and Edit button follow the current tab")
func tabFollowsCurrent() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "specs/x.md"], ["a.md", "specs/x.md", nil], current: 0)
    #expect(h.model.selection == "a.md" && h.model.windowSubtitle == "a.md" && h.model.editButton == .enabled && h.model.detail == h.document("a.md"),
            "clause 10.2: tab a.md: expected selection a.md, subtitle a.md, .enabled, its text; got \(describe(h.model.selection)), \(h.model.windowSubtitle), \(h.model.editButton), \(describe(h.model.detail))")
    await h.model.selectTab(h.tabID(1)).value
    #expect(h.model.selection == "specs/x.md" && h.model.windowSubtitle == "specs/x.md" && h.model.editButton == .enabled && h.model.detail == h.document("specs/x.md"),
            "clause 10.2: tab specs/x.md: expected selection and subtitle specs/x.md, .enabled, its text; got \(describe(h.model.selection)), \(h.model.windowSubtitle), \(h.model.editButton), \(describe(h.model.detail))")
    await h.model.selectTab(h.tabID(2)).value
    #expect(h.model.selection == nil && h.model.windowSubtitle == "" && h.model.editButton == .disabled && h.model.detail == .message(ViewerOracle.noFileSelected),
            "clause 10.2: tab showing no file: expected selection nil, subtitle \"\", .disabled, No File Selected; got \(describe(h.model.selection)), \(h.model.windowSubtitle), \(h.model.editButton), \(describe(h.model.detail))")
    await h.model.selectTab(h.tabID(1)).value
    await h.model.editInMarkdownStudio().value
    #expect(h.editor.requests == [[url("/tmp/P/specs/x.md")]], "clause 10.2: expected one request for /tmp/P/specs/x.md, got \(h.editor.requests.map { $0.map(\.path) })")
}

// clear-clause: viewer-window#10.3
@Test("viewer-window#10.3: New Tab adds a tab after the current one showing its file, read again")
func tabNewTab() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    let reads = h.readCount("a.md")
    await h.model.newTab().value
    #expect(h.tabsText == "[a.md, a.md*, b.md]", "clause 10.3: expected the tabs [a.md, a.md*, b.md], got \(h.tabsText)")
    #expect(h.readCount("a.md") == reads + 1, "clause 10.3: expected the reader asked for a.md once more (\(reads + 1)), got \(h.readCount("a.md"))")
    #expect(h.model.detail == h.document("a.md"), "clause 10.3: expected a.md's text, got \(describe(h.model.detail))")
    #expect(Set(h.model.tabs.map(\.id)).count == 3, "clause 10.3: expected 3 distinct ids, got \(h.model.tabs.map(\.id))")
}

// clear-clause: viewer-window#10.3
@Test("viewer-window#10.3: New Tab on a tab showing a folder's page adds a tab showing it, made again")
func tabNewTabFolder() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "specs/x.md"], ["specs"], current: 0)
    let reads = h.readCount("specs/x.md")
    await h.model.newTab().value
    #expect(h.tabsText == "[specs, specs*]", "clause 10.3: expected the tabs [specs, specs*], got \(h.tabsText)")
    if case .folder(let page) = h.model.detail { #expect(page.relativePath == "specs", "clause 10.3: expected the page of specs, got \(page.relativePath)") }
    else { Issue.record("clause 10.3: expected the new tab's detail .folder, got \(describe(h.model.detail))") }
    #expect(h.readCount("specs/x.md") > reads, "clause 10.3: expected the page made again (specs/x.md read again), reads \(reads) then \(h.readCount("specs/x.md"))")
}

// clear-clause: viewer-window#10.3
@Test("viewer-window#10.3: New Tab on a tab showing no file adds a tab showing none")
func tabNewTabEmpty() async {
    let h = FullHarness()
    await h.openFolder(url("/tmp/Empty"), files: [])
    await h.model.newTab().value
    #expect(h.tabsText == "[-, -*]", "clause 10.3: expected the tabs [-, -*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.3
@Test("viewer-window#10.3: New Tab with nothing open, or while loading, adds no tab")
func tabNewTabNothingOpen() async {
    let h = FullHarness()
    await h.model.newTab().value
    #expect(h.model.tabs.isEmpty, "clause 10.3: expected tabs [] with nothing open, got \(h.tabsText)")
    let root = url("/tmp/P")
    h.stage(folder: root, files: ["a.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await h.waitScanned(root, clause: "10.3")
    await h.model.newTab().value
    #expect(h.model.tabs.isEmpty, "clause 10.3: expected tabs [] while loading, got \(h.tabsText)")
    h.scanner.gate.release(root)
    await task.value
    #expect(h.tabsText == "[a.md*]", "clause 10.3: expected the tabs [a.md*] once open, got \(h.tabsText)")
}

// clear-clause: viewer-window#10.4
@Test("viewer-window#10.4: opening a file in a new tab adds it after the current one and makes it current")
func tabOpenInNewTab() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    await h.model.openInNewTab("c.md").value
    #expect(h.tabsText == "[a.md, c.md*, b.md]", "clause 10.4: expected the tabs [a.md, c.md*, b.md], got \(h.tabsText)")
    #expect(h.model.selection == "c.md", "clause 10.4: expected selection c.md, got \(describe(h.model.selection))")
    #expect(h.model.detail == h.document("c.md"), "clause 10.4: expected c.md's text, got \(describe(h.model.detail))")
    #expect(h.readCount("c.md") == 1, "clause 10.4: expected the reader asked for c.md once, got \(h.readCount("c.md"))")
}

// clear-clause: viewer-window#10.4
@Test("viewer-window#10.4: a double-click opens the file in a new tab, and the tab that was current shows its earlier file again")
func tabDoubleClick() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md"], current: 0)
    await h.model.select("b.md").value
    await h.model.openInNewTabFromDoubleClick("b.md").value
    #expect(h.tabsText == "[a.md, b.md*]", "clause 10.4: expected the tabs [a.md, b.md*], got \(h.tabsText)")
    #expect(h.model.tabs.first?.detail == h.document("a.md"), "clause 10.4: expected the first tab to show a.md's text, got \(describe(h.model.tabs.first?.detail))")
    #expect(h.model.detail == h.document("b.md"), "clause 10.4: expected b.md's text, got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#10.4
@Test("viewer-window#10.4: a double-click with no click before it adds a tab showing the same file")
func tabDoubleClickWithoutSelect() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md"], current: 0)
    await h.model.openInNewTabFromDoubleClick("a.md").value
    #expect(h.tabsText == "[a.md, a.md*]", "clause 10.4: expected the tabs [a.md, a.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.4
@Test("viewer-window#10.4: opening a folder in a new tab adds a tab showing its page after the current one")
func tabOpenFolderInNewTab() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "specs/x.md"], ["a.md"], current: 0)
    await h.model.openInNewTab("specs").value
    #expect(h.tabsText == "[a.md, specs*]", "clause 10.4: expected the tabs [a.md, specs*], got \(h.tabsText)")
    if case .folder(let page) = h.model.detail { #expect(page.relativePath == "specs", "clause 10.4: expected the page of specs, got \(page.relativePath)") }
    else { Issue.record("clause 10.4: expected .folder, got \(describe(h.model.detail))") }
}

// clear-clause: viewer-window#10.4
@Test("viewer-window#10.4: a double-click on a folder opens its page in a new tab, and the tab that was current shows its earlier file again")
func tabDoubleClickFolder() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "specs/x.md"], ["a.md"], current: 0)
    await h.model.select("specs").value
    await h.model.openInNewTabFromDoubleClick("specs").value
    #expect(h.tabsText == "[a.md, specs*]", "clause 10.4: expected the tabs [a.md, specs*], got \(h.tabsText)")
    #expect(h.model.tabs.first?.detail == h.document("a.md"), "clause 10.4: expected the first tab to show a.md's text again, got \(describe(h.model.tabs.first?.detail))")
}

// clear-clause: viewer-window#10.4
@Test("viewer-window#10.4: opening an unlisted path in a new tab changes nothing")
func tabOpenInNewTabUnlisted() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "specs/x.md"], ["a.md"], current: 0)
    let idsBefore = h.model.tabs.map(\.id)
    let detailBefore = h.model.detail
    for path in ["nope.md", "nope", "specs/zzz", ""] {
        await h.model.openInNewTab(path).value
        #expect(h.tabsText == "[a.md*]", "clause 10.4: openInNewTab(\"\(path)\"): expected the tabs [a.md*], got \(h.tabsText)")
        #expect(h.model.tabs.map(\.id) == idsBefore, "clause 10.4: openInNewTab(\"\(path)\"): expected the ids \(idsBefore), got \(h.model.tabs.map(\.id))")
        #expect(h.model.detail == detailBefore, "clause 10.4: openInNewTab(\"\(path)\"): expected the detail unchanged, got \(describe(h.model.detail))")
    }
}

// clear-clause: viewer-window#10.4
// clear-needs: app
@Test("viewer-window#10.4: ⌘-click, double-click and Open in New Tab each open a file or a folder in a new tab",
      .disabled("NOT RUN: needs app: in the running app, ⌘-clicking a file in the sidebar, double-clicking it, and choosing Open in New Tab from its shortcut menu each open it in a new tab; ⌘-clicking a folder's row, double-clicking it, and choosing Open in New Tab from its shortcut menu each open the folder's page in a new tab, and the tab that was current keeps what it showed (after a double-click, what it showed before the click)"))
func tabOpenInNewTabByHand() {}

// clear-clause: viewer-window#10.5
@Test("viewer-window#10.5: making a tab current reads its file, opens the folders that hold it, and watches only it")
func tabSelectTab() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "clear/c.md", "specs/b/x.md"], ["a.md", "specs/b/x.md"], current: 0)
    h.model.setFolder("clear", expanded: true)
    h.model.setFolder("specs", expanded: false)
    h.model.setFolder("specs/b", expanded: false)
    #expect(h.model.expandedFolders == ["clear"], "clause 10.5: instrument fault: expected folders {clear}, got \(h.model.expandedFolders)")
    let reads = h.readCount("specs/b/x.md")
    await h.model.selectTab(h.tabID(1)).value
    #expect(h.model.selection == "specs/b/x.md", "clause 10.5: expected selection specs/b/x.md, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders == ["clear", "specs", "specs/b"], "clause 10.5: expected folders {clear, specs, specs/b}, got \(h.model.expandedFolders)")
    #expect(h.readCount("specs/b/x.md") == reads + 1, "clause 10.5: expected the reader asked for specs/b/x.md once more (\(reads + 1)), got \(h.readCount("specs/b/x.md"))")
    #expect(await h.waitWatched(["/tmp/P/specs/b/x.md"], clause: "10.5"), "clause 10.5: expected to watch only /tmp/P/specs/b/x.md, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#10.5
@Test("viewer-window#10.5: making a folder's tab current makes its page again, opens the folders that hold it, and watches nothing")
func tabSelectFolderTab() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "specs/b/x.md", "specs/b/y.md"], ["specs/b", "a.md"], current: 1)
    h.model.setFolder("specs", expanded: false)
    #expect(await h.waitWatched(["/tmp/P/a.md"], clause: "10.5"), "clause 10.5: instrument fault: expected to watch /tmp/P/a.md, got \(h.watcher.watchedPaths.sorted())")
    let reads = h.readCount("specs/b/x.md")
    await h.model.selectTab(h.tabID(0)).value
    #expect(h.model.selection == "specs/b", "clause 10.5: expected selection specs/b, got \(describe(h.model.selection))")
    #expect(h.model.expandedFolders.contains("specs"), "clause 10.5: expected specs open (it holds specs/b), got \(h.model.expandedFolders)")
    if case .folder(let page) = h.model.detail { #expect(page.relativePath == "specs/b", "clause 10.5: expected the page of specs/b, got \(page.relativePath)") }
    else { Issue.record("clause 10.5: expected .folder, got \(describe(h.model.detail))") }
    #expect(h.readCount("specs/b/x.md") > reads, "clause 10.5: expected the page made again (specs/b/x.md read again)")
    #expect(await h.waitWatched([], clause: "10.5"), "clause 10.5: expected to watch nothing while a folder's page shows, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#10.5
@Test("viewer-window#10.5: a file that changed on disk while its tab wasn't current shows its new text")
func tabSelectTabSeesChange() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    h.reader.gate.set(url("/tmp/P/b.md"), .success("B changed"))
    await h.model.selectTab(h.tabID(1)).value
    let expected = h.document("b.md", text: "B changed")
    #expect(h.model.detail == expected, "clause 10.5: expected \(describe(expected)), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#10.5
@Test("viewer-window#10.5: a tab whose file can't be read shows the message when made current")
func tabSelectTabUnreadable() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    h.reader.gate.set(url("/tmp/P/b.md"), .failure(.notFound))
    await h.model.selectTab(h.tabID(1)).value
    let expected = ViewerDetail.message(ViewerOracle.cantReadNotFound("b.md"))
    #expect(h.model.detail == expected, "clause 10.5: expected \(describe(expected)), got \(describe(h.model.detail))")
    #expect(h.model.selection == "b.md", "clause 10.5: expected selection b.md, got \(describe(h.model.selection))")
}

// clear-clause: viewer-window#10.5
@Test("viewer-window#10.5: Must not: the file of a tab that isn't current is not watched")
func tabNotCurrentNotWatched() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md", "c.md"], current: 1)
    #expect(await h.waitWatched(["/tmp/P/b.md"], clause: "10.5"), "clause 10.5: expected to watch only /tmp/P/b.md, got \(h.watcher.watchedPaths.sorted())")
    let reads = h.readCount("a.md") + h.readCount("c.md")
    #expect(h.watcher.report(url("/tmp/P/a.md")) == 0, "clause 10.5: expected no live watch of /tmp/P/a.md")
    #expect(h.watcher.report(url("/tmp/P/c.md")) == 0, "clause 10.5: expected no live watch of /tmp/P/c.md")
    await settle(0.2)
    #expect(h.readCount("a.md") + h.readCount("c.md") == reads, "clause 10.5: expected no read of the other tabs' files")
    for index in [0, 2, 0] {
        await h.model.selectTab(h.tabID(index)).value
        let current = h.model.tabs[index].relativePath!
        #expect(await h.waitWatched(["/tmp/P/\(current)"], clause: "10.5"), "clause 10.5: expected to watch only /tmp/P/\(current), got \(h.watcher.watchedPaths.sorted())")
    }
}

// clear-clause: viewer-window#10.5
// clear-needs: app
@Test("viewer-window#10.5: switching away from a tab and back shows its file scrolled where it was",
      .disabled("NOT RUN: needs app: scroll a tab halfway down, make another tab current and then the first again: it shows halfway down"))
func tabSwitchKeepsScroll() {}

// clear-clause: viewer-window#10.6
@Test("viewer-window#10.6: closing the current tab makes the tab after it current")
func tabCloseCurrent() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md", "c.md"], current: 1)
    let reads = h.readCount("c.md")
    await h.model.closeTab(h.tabID(1)).value
    #expect(h.tabsText == "[a.md, c.md*]", "clause 10.6: expected the tabs [a.md, c.md*], got \(h.tabsText)")
    #expect(h.readCount("c.md") == reads + 1, "clause 10.6: expected c.md read again as in 10.5 (\(reads + 1)), got \(h.readCount("c.md"))")
    #expect(h.model.detail == h.document("c.md"), "clause 10.6: expected c.md's text, got \(describe(h.model.detail))")
    #expect(await h.waitWatched(["/tmp/P/c.md"], clause: "10.6"), "clause 10.6: expected to watch only /tmp/P/c.md, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#10.6
@Test("viewer-window#10.6: closing the last tab, when current, makes the one before it current; the only tab stays")
func tabCloseLastAndOnly() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 1)
    await h.model.closeTab(h.tabID(1)).value
    #expect(h.tabsText == "[a.md*]", "clause 10.6: expected the tabs [a.md*], got \(h.tabsText)")
    await h.model.closeTab(h.tabID(0)).value
    #expect(h.tabsText == "[a.md*]", "clause 10.6: expected the only tab to stay: [a.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.6
@Test("viewer-window#10.6: closing a tab that isn't current leaves the current tab and reads nothing")
func tabCloseOther() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md", "c.md"], current: 0)
    let reads = h.readCount("a.md")
    await h.model.closeTab(h.tabID(2)).value
    #expect(h.tabsText == "[a.md*, b.md]", "clause 10.6: expected the tabs [a.md*, b.md], got \(h.tabsText)")
    #expect(h.readCount("a.md") == reads, "clause 10.6: expected the reader not asked again for a.md, got \(h.readCount("a.md") - reads) more")
    await h.model.selectTab(h.tabID(1)).value
    await h.model.closeTab(h.tabID(0)).value
    #expect(h.tabsText == "[b.md*]", "clause 10.6: expected the tabs [b.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.7
@Test("viewer-window#10.7: Show Next Tab and Show Previous Tab go on from the last tab to the first and back")
func tabNextPrevious() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md", "c.md"], current: 1)
    await h.model.showNextTab().value
    #expect(h.tabsText == "[a.md, b.md, c.md*]", "clause 10.7: expected c.md current, got \(h.tabsText)")
    await h.model.showNextTab().value
    #expect(h.tabsText == "[a.md*, b.md, c.md]", "clause 10.7: expected a.md current, got \(h.tabsText)")
    await h.model.showPreviousTab().value
    #expect(h.tabsText == "[a.md, b.md, c.md*]", "clause 10.7: expected c.md current, got \(h.tabsText)")
    await h.model.showPreviousTab().value
    #expect(h.tabsText == "[a.md, b.md*, c.md]", "clause 10.7: expected b.md current, got \(h.tabsText)")
    #expect(h.model.detail == h.document("b.md"), "clause 10.7: expected b.md's text, got \(describe(h.model.detail))")
    #expect(await h.waitWatched(["/tmp/P/b.md"], clause: "10.7"), "clause 10.7: expected to watch only /tmp/P/b.md, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#10.7
@Test("viewer-window#10.7: with one tab, Show Next Tab changes nothing and reads nothing")
func tabNextOnlyTab() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md"], current: 0)
    let reads = h.readCount("a.md")
    await h.model.showNextTab().value
    await h.model.showPreviousTab().value
    #expect(h.tabsText == "[a.md*]", "clause 10.7: expected the tabs [a.md*], got \(h.tabsText)")
    #expect(h.readCount("a.md") == reads, "clause 10.7: expected the reader not asked again, got \(h.readCount("a.md") - reads) more")
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: a tab is titled with the path of its file or folder in the opened folder, and a tab showing neither No File")
func tabTitles() async {
    let h = FullHarness()
    await h.openTabs(files: ["specs/a/requirements.md"], ["specs/a/requirements.md", "specs/a", nil], current: 0)
    let titles = h.model.tabs.map(\.title)
    #expect(titles == ["specs/a/requirements.md", "specs/a", "No File"], "clause 10.8: expected titles [specs/a/requirements.md, specs/a, No File], got \(titles)")
    #expect(h.model.tabs.map(\.relativePath) == ["specs/a/requirements.md", "specs/a", nil], "clause 10.8: expected the tabs' paths [specs/a/requirements.md, specs/a, nil], got \(h.model.tabs.map(\.relativePath))")
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: tabs on files of one name in different folders have different titles")
func tabTitlesSameName() async {
    let h = FullHarness()
    let files = ["specs/project-files/requirements.md", "specs/viewer-window/requirements.md", "requirements.md"]
    await h.openTabs(files: files, [files[0], files[1], files[2]], current: 0)
    let titles = h.model.tabs.map(\.title)
    #expect(titles == files, "clause 10.8: expected the titles \(files), got \(titles)")
    #expect(Set(titles).count == 3, "clause 10.8: expected three different titles, got \(titles)")
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: a single file opened is titled with its path in the opened folder, its name")
func tabTitleSingleFile() async {
    let h = FullHarness()
    let file = url("/tmp/P/notes.md")
    h.scanner.gate.set(file, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await h.model.open([file]).value
    #expect(h.model.tabs.map(\.title) == ["notes.md"], "clause 10.8: expected the title notes.md, got \(h.model.tabs.map(\.title))")
}

// clear-clause: viewer-window#10.8
// clear-needs: app
@Test("viewer-window#10.8: tabs on files of one name show as much of each path as fits, and a wider window shows more",
      .disabled("NOT RUN: needs app: open a folder holding specs/project-files/requirements.md and specs/viewer-window/requirements.md, and open each in a tab: each tab shows its folder's name before requirements.md (the whole path, …/project-files/requirements.md, or when narrow the end of the folder's name, such as …files/requirements.md; never requirements.md alone while any of its folder's name would fit, never a file name cut, never specs cut); make the window wider and each tab shows more of its path, narrower and less, down to requirements.md alone; the room each tab's title has is a share of the width the tabs fill (up to the + button), so with more tabs the titles shorten; the tab's help tag is its whole path; a tab showing no file reads No File"))
func tabTitlesInApp() {}

// clear-clause: viewer-window#10.9
// clear-needs: app
@Test("viewer-window#10.9: File ▸ New Tab, Close Tab and Window ▸ Show Next Tab, Show Previous Tab, with their shortcuts",
      .disabled("NOT RUN: needs app: ⌘T adds a tab; ⇧⌘] and ⇧⌘[ move between tabs; ⌘W closes the current tab while the window has more than one; the items are in the File and Window menus and act on the window in front"))
func tabMenuItems() {}

// clear-clause: viewer-window#10.10
// clear-needs: app
@Test("viewer-window#10.10: the tab bar is drawn in flat colours as macOS draws its own window tabs: tabs on one grey capsule track with a hairline edge, every title primary, the current tab a white pill, the others the track's grey, a round grey + with a hairline edge at the end",
      .disabled("NOT RUN: needs app: open a folder and make three tabs, the first current. The tab bar sits above the detail pane, below the toolbar, and looks like a macOS window tab bar (Markdown Studio's, for comparison), in flat colours with no glass anywhere. The tabs sit side by side on one grey capsule-shaped track with a hairline edge, each with its title in the middle, all one width and together filling the track up to the + button. All three titles are in the same primary colour (black in Light Mode), the current tab's and the others' alike. The current tab is a white pill on the track (in Dark Mode a lighter grey pill with a bright rim); the other two are the track's grey, with a thin line between them, and no line touches the current tab or the tab under the pointer. Moving the pointer over another tab puts a darker pill behind it. The close button shows at the start of the tab under the pointer and on no other tab, and with one tab no close button shows. At the end of the track is a round grey + button with a hairline edge as the track has; its + is in the secondary colour; under the pointer the button darkens and its + turns to the primary colour; while pressed it darkens more; clicking it adds a tab. Clicking another tab makes it current. A tab's help tag is its file's or its folder's path (hover a folder's page tab to see it). The close button's × is in the colour of the + (the secondary colour)."))
func tabBarLook() {}

// clear-clause: viewer-window#10.5
// clear-needs: app
@Test("viewer-window#10.5: making a tab current scrolls its file's row into view in the sidebar",
      .disabled("NOT RUN: needs app: open a folder with enough files and folders that the sidebar scrolls; show a file near the top in one tab and a file near the bottom in another, with the sidebar scrolled to the top; make the second tab current: its row is selected and scrolled into view; make the first current: its row is scrolled into view (a row in a folder that was closed opens it first)"))
func tabSwitchScrollsRowIntoView() {}

// clear-clause: viewer-window#10.9
// clear-needs: app
@Test("viewer-window#10.9: while the window in front has one tab or none, and no Help window is the key window, File ▸ Close Tab is dimmed and ⌘W is Close Window's",
      .disabled("NOT RUN: needs app: with a viewer window showing nothing open, and then with one tab (no Help window open), File ▸ Close Tab is dimmed and File ▸ Close Window shows ⌘W; add a second tab (⌘T): Close Tab is no longer dimmed and shows ⌘W, and Close Window shows ⇧⌘W; close that tab: Close Tab is dimmed again and Close Window shows ⌘W; with a Help window key in front of a one-tab viewer window, Close Tab is not dimmed"))
func tabCloseTabDimmed() {}

// clear-clause: viewer-window#10.10
// clear-needs: app
@Test("viewer-window#10.10: for accessibility each tab is one element named by its title with a Close Tab action, and the + button is named New Tab",
      .disabled("NOT RUN: needs app: with two tabs, inspect the tab bar with VoiceOver or Accessibility Inspector: each tab is one element named by its whole title, the file's path, however little of it shows in a narrow tab (a tab showing no file is named \"No File\"), not a separate title and close button; pressing it (VO-Space) makes it current; its actions include Close Tab, which closes it; with one tab the element has no Close Tab action; the + button is named \"New Tab\" and pressing it adds a tab"))
func tabBarAccessibility() {}

// clear-clause: viewer-window#10.11
// clear-needs: app
@Test("viewer-window#10.11: a tab that isn't current keeps its page, scrolled where it was",
      .disabled("NOT RUN: needs app: scroll a tab halfway down, make another tab current and then the first again: it shows halfway down"))
func tabKeepsPage() {}

// MARK: Model-based property

private enum TabOp: CustomStringConvertible {
    case select(String?), selectUnlisted(String), link(String), newTab, openInNewTab(String), doubleClick(String)
    case selectTab(Int), closeTab(Int), next, previous

    var description: String {
        switch self {
        case .select(let f): "select(\(f ?? "nil"))"
        case .selectUnlisted(let f): "select(\(f))"
        case .link(let f): "openLinkedFile(\(f))"
        case .newTab: "newTab()"
        case .openInNewTab(let f): "openInNewTab(\(f))"
        case .doubleClick(let f): "select+openInNewTabFromDoubleClick(\(f))"
        case .selectTab(let i): "selectTab(#\(i))"
        case .closeTab(let i): "closeTab(#\(i))"
        case .next: "showNextTab()"
        case .previous: "showPreviousTab()"
        }
    }
}

// clear-clause: viewer-window#10.15, viewer-window#10.2, viewer-window#10.3, viewer-window#10.4, viewer-window#10.5, viewer-window#10.6, viewer-window#10.7, viewer-window#10.8
@Test("viewer-window#10.6: property: any run of tab operations agrees with the tab list written from Requirement 10")
func tabModelProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 106)
    for round in 0..<100 {
        let h = FullHarness()
        let tree = await h.openFolder(files: TreeGenerator.randomFiles(&rng))
        let files = TreeOracle.allFiles(tree.items).map(\.relativePath)
        let folders = Set(TreeOracle.allFolders(tree.items))
        let listed = files + folders.sorted()
        var oracle = TabListOracle(first: TreeOracle.first(in: tree.items)?.relativePath, listed: Set(listed))
        var tokenToID: [Int: Int] = [:]
        var retired: Set<Int> = []
        var trace: [String] = []
        func check(_ step: Int, expectSwitch: Bool) async {
            let note = "round \(round) step \(step) after \(trace.joined(separator: ", ")) \(seedNote(rng))"
            #expect(h.tabsText == oracle.text, "clause 10.x: \(note): expected the tabs \(oracle.text), got \(h.tabsText)")
            guard h.model.tabs.count == oracle.tabs.count else { return }
            // Identity: a tab keeps its id, a new tab gets an id no tab of the window has had.
            var live: Set<Int> = []
            for (tab, expected) in zip(h.model.tabs, oracle.tabs) {
                live.insert(tab.id)
                if let known = tokenToID[expected.token] {
                    #expect(known == tab.id, "clause 10.15: \(note): expected the tab to keep its id \(known), got \(tab.id)")
                } else {
                    #expect(!retired.contains(tab.id), "clause 10.15: \(note): a new tab got the id \(tab.id) of a closed tab")
                    #expect(!tokenToID.values.contains(tab.id), "clause 10.15: \(note): a new tab got the id \(tab.id) of another tab")
                    tokenToID[expected.token] = tab.id
                }
                #expect(tab.title == TabListOracle.title(of: expected.file), "clause 10.8: \(note): expected the title \(TabListOracle.title(of: expected.file)), got \(tab.title)")
                let detail: ViewerDetail = expected.file.map { file in
                    folders.contains(file)
                        ? .folder(ViewerFolderPage(relativePath: file, purpose: nil, entries: FolderPageOracle.entries(ofFolder: file, in: tree)))
                        : h.document(file)
                } ?? .message(ViewerOracle.noFileSelected)
                #expect(tab.detail == detail, "clause 10.2: \(note): expected the tab's detail \(describe(detail)), got \(describe(tab.detail))")
            }
            retired.formUnion(tokenToID.values.filter { !live.contains($0) })
            #expect(h.model.currentTabID == h.model.tabs[oracle.current].id, "clause 10.2: \(note): expected the current tab #\(oracle.current), got id \(describe(h.model.currentTabID))")
            #expect(h.model.selection == oracle.currentFile, "clause 10.2: \(note): expected selection \(describe(oracle.currentFile)), got \(describe(h.model.selection))")
            #expect(h.model.windowSubtitle == (oracle.currentFile ?? ""), "clause 10.2: \(note): expected subtitle \(oracle.currentFile ?? ""), got \(h.model.windowSubtitle)")
            if expectSwitch, let file = oracle.currentFile {
                for folder in TreeOracle.ancestorFolders(of: file) {
                    #expect(h.model.expandedFolders.contains(folder), "clause 10.5: \(note): expected the folder \(folder) open, folders \(h.model.expandedFolders)")
                }
            }
            let watched: Set<String> = oracle.currentFile.map { folders.contains($0) ? [] : [h.fileURL($0).path] } ?? []
            await h.waitWatched(watched, clause: "10.5")
        }
        await check(0, expectSwitch: false)
        for step in 1...8 {
            let others = oracle.tabs.indices.filter { $0 != oracle.current }
            var choices: [TabOp] = [.select(nil), .selectUnlisted(["nope", "nope.md", ""].randomElement(using: &rng)!), .next, .previous]
            if let f = listed.randomElement(using: &rng) {
                choices += [.select(f), .link(f), .openInNewTab(f), .doubleClick(f)]
            }
            if oracle.tabs.count < 6 { choices.append(.newTab) }
            if let i = others.randomElement(using: &rng) { choices.append(.selectTab(i)) }
            if oracle.tabs.count > 1 { choices.append(.closeTab(oracle.tabs.indices.randomElement(using: &rng)!)) } else { choices.append(.closeTab(0)) }
            let op = choices.randomElement(using: &rng)!
            trace.append(op.description)
            var switches = false
            switch op {
            case .select(let f): await h.model.select(f).value; oracle.select(f)
            case .selectUnlisted(let f): await h.model.select(f).value; oracle.select(f)
            case .link(let f): await h.model.openLinkedFile(f).value; oracle.select(f)
            case .newTab: await h.model.newTab().value; oracle.newTab()
            case .openInNewTab(let f): await h.model.openInNewTab(f).value; oracle.openInNewTab(f)
            case .doubleClick(let f):
                await h.model.select(f).value
                await h.model.openInNewTabFromDoubleClick(f).value
                oracle.doubleClick(f)
            case .selectTab(let i):
                await h.model.selectTab(h.tabID(i)).value; oracle.selectTab(i); switches = true
            case .closeTab(let i):
                let wasCurrent = i == oracle.current && oracle.tabs.count > 1
                await h.model.closeTab(h.tabID(i)).value; oracle.closeTab(i); switches = wasCurrent
            case .next: await h.model.showNextTab().value; oracle.showNext(); switches = oracle.tabs.count > 1
            case .previous: await h.model.showPreviousTab().value; oracle.showPrevious(); switches = oracle.tabs.count > 1
            }
            await check(step, expectSwitch: switches)
        }
    }
}

// clear-clause: viewer-window#10.2, viewer-window#10.4, viewer-window#10.5, viewer-window#10.6
@Test("viewer-window#10.5: fuzz: any paths and tab ids from outside never crash the tabs or break their invariants")
func tabFuzz() async {
    var rng = SplitMix64.fromEnvironment(offset: 1050)
    let junk = ["", "/", "..", "../a.md", "a.md/", "a.md//", "A.MD", "specs", "specs/", "nope.md", "ü.md", "a\u{0}b", "😀.md", String(repeating: "x", count: 500)]
    for round in 0..<100 {
        let h = FullHarness()
        let tree = await h.openFolder(files: TreeGenerator.randomFiles(&rng))
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath) + TreeOracle.allFolders(tree.items)
        var everSeen: [Int] = h.model.tabs.map(\.id)
        for step in 0..<12 {
            let path = Bool.random(using: &rng) ? junk.randomElement(using: &rng)! : listed.randomElement(using: &rng)!
            let id = (everSeen + [-1, 0, 999]).randomElement(using: &rng)!
            switch Int.random(in: 0..<9, using: &rng) {
            case 0: await h.model.select(path).value
            case 1: await h.model.openInNewTab(path).value
            case 2: await h.model.openInNewTabFromDoubleClick(path).value
            case 3: await h.model.openLinkedFile(path).value
            case 4: await h.model.selectTab(id).value
            case 5: await h.model.closeTab(id).value
            case 6: await h.model.newTab().value
            case 7: await h.model.showNextTab().value
            default: await h.model.showPreviousTab().value
            }
            let tabs = h.model.tabs
            let note = "round \(round) step \(step): tabs \(h.tabsText) \(seedNote(rng))"
            #expect(!tabs.isEmpty, "clause 10.15: \(note): expected at least one tab while a folder is open")
            #expect(Set(tabs.map(\.id)).count == tabs.count, "clause 10.15: \(note): expected distinct ids, got \(tabs.map(\.id))")
            #expect(tabs.contains { $0.id == h.model.currentTabID }, "clause 10.2: \(note): expected the current tab among the tabs, got \(describe(h.model.currentTabID))")
            #expect(tabs.allSatisfy { $0.relativePath == nil || listed.contains($0.relativePath!) }, "clause 10.15: \(note): expected every tab to show a listed file or folder, or none")
            #expect(h.model.selection == tabs.first { $0.id == h.model.currentTabID }?.relativePath, "clause 10.2: \(note): expected the selection to be the current tab's file, got \(describe(h.model.selection))")
            everSeen += tabs.map(\.id)
        }
    }
}

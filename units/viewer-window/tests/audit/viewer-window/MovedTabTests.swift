import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 10: Move Tab to New Window (10.14), through the model's `movedTab(_:)` and `open(_:)` and the window
// set's `moveTabToNewWindow(_:of:)`.

private let files = ["README.md", "specs/a/requirements.md"]
private let root = url("/tmp/P")

private func same(_ a: (any ViewerModeling)?, _ b: (any ViewerModeling)?) -> Bool {
    switch (a, b) {
    case (nil, nil): true
    case let (a?, b?): a === b
    default: false
    }
}

/// A launched set whose first model opened `/tmp/P` listing `files` with the tabs `paths`, the one at `current`
/// current. Every model of the set can scan `/tmp/P`, as `/tmp/P/notes.md` too when `singleFile`.
@MainActor
private func movingSet(_ paths: [String?], current: Int, singleFile: Bool = false)
    async -> (w: WindowsHarness, m: any ViewerModeling, h: FullHarness)? {
    let w = WindowsHarness()
    let note = url("/tmp/P/notes.md")
    w.prepare = {
        if singleFile {
            $0.scanner.gate.set(note, .success(TreeOracle.singleFileTree(folder: root, fileName: "notes.md")))
        } else {
            $0.stage(folder: root, files: files)
        }
    }
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    guard let h = w.harness(m) else { return nil }
    if singleFile {
        await m.open([note]).value
        await m.newTab().value
        let expected = "[" + paths.enumerated().map { ($1 ?? "-") + ($0 == current ? "*" : "") }.joined(separator: ", ") + "]"
        if current != paths.count - 1 { await m.selectTab(h.tabID(current)).value }
        #expect(h.tabsText == expected, "instrument fault: expected the tabs \(expected), got \(h.tabsText)")
    } else {
        await h.openTabs(files: files, paths, current: current)
    }
    return (w, m, h)
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: moving the current tab opens a new window on the same folder showing that tab only")
func moveToNewWindowFile() async {
    guard let (w, m, h) = await movingSet(["README.md", "specs/a/requirements.md"], current: 1) else { return }
    let readmeReads = h.readCount("README.md")
    await w.windows.moveTabToNewWindow(h.tabID(1), of: m).value
    #expect(h.tabsText == "[README.md*]", "clause 10.14: expected the first window's tabs [README.md*], got \(h.tabsText)")
    #expect(h.readCount("README.md") == readmeReads + 1, "clause 10.14: expected README.md read again as in 10.6 (\(readmeReads + 1)), got \(h.readCount("README.md"))")
    #expect(w.windows.models.count == 2, "clause 10.14: expected models to hold 2 models, got \(w.windows.models.count)")
    guard w.windows.models.count == 2, let h2 = w.harness(w.windows.models[1]) else { return }
    let second = w.windows.models[1]
    #expect(h2.scanner.gate.callCount(root) == 1, "clause 10.14: expected the second model to scan /tmp/P once, got \(h2.scanner.gate.callCount(root))")
    #expect(FullHarness.text(of: second) == "[specs/a/requirements.md*]", "clause 10.14: expected the second window's tabs [specs/a/requirements.md*], got \(FullHarness.text(of: second))")
    #expect(second.expandedFolders == ["specs", "specs/a"], "clause 10.14: expected expandedFolders {specs, specs/a}, got \(second.expandedFolders.sorted())")
    #expect(h2.readCount("specs/a/requirements.md") >= 1, "clause 10.14: expected the second model's reader asked for specs/a/requirements.md, got \(h2.readCount("specs/a/requirements.md")) calls")
    #expect(h2.readCount("README.md") == 0, "clause 10.14: expected the second model's reader not asked for README.md, got \(h2.readCount("README.md")) calls")
    #expect(second.detail == h2.document("specs/a/requirements.md"), "clause 10.14: expected the moved file's text, got \(describe(second.detail))")
    #expect(second.selection == "specs/a/requirements.md", "clause 10.14: expected selection specs/a/requirements.md, got \(describe(second.selection))")
    let next = w.windows.modelForNewWindow()
    #expect(same(next, second), "clause 10.14: expected modelForNewWindow() to return the second model")
    #expect(w.windows.models.count == 2, "clause 10.14: expected still 2 models, got \(w.windows.models.count)")
    #expect(same(w.windows.frontModel, second), "clause 10.14: expected frontModel to be the second model")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: moving a tab that shows a folder opens a window showing that folder's page")
func moveToNewWindowFolder() async {
    guard let (w, m, h) = await movingSet(["README.md", "specs/a"], current: 0) else { return }
    await w.windows.moveTabToNewWindow(h.tabID(1), of: m).value
    #expect(h.tabsText == "[README.md*]", "clause 10.14: expected the first window's tabs [README.md*], got \(h.tabsText)")
    guard w.windows.models.count == 2 else { Issue.record("clause 10.14: expected 2 models, got \(w.windows.models.count)"); return }
    let second = w.windows.models[1]
    #expect(FullHarness.text(of: second) == "[specs/a*]", "clause 10.14: expected the second window's tabs [specs/a*], got \(FullHarness.text(of: second))")
    if case .folder(let page) = second.detail { #expect(page.relativePath == "specs/a", "clause 10.14: expected the page of specs/a, got \(page.relativePath)") }
    else { Issue.record("clause 10.14: expected .folder, got \(describe(second.detail))") }
    #expect(second.expandedFolders == ["specs"], "clause 10.14: expected expandedFolders {specs}, got \(second.expandedFolders.sorted())")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: moving a tab that shows nothing opens a window showing what opening the folder shows")
func moveToNewWindowNothing() async {
    guard let (w, m, h) = await movingSet(["README.md", nil], current: 1) else { return }
    let moved = m.movedTab(h.tabID(1))
    let expected = ViewerMovedTab(url: root, relativePath: nil)
    #expect(moved == expected, "clause 10.14: expected \(describe(expected)), got \(describe(moved))")
    await w.windows.moveTabToNewWindow(h.tabID(1), of: m).value
    #expect(h.tabsText == "[README.md*]", "clause 10.14: expected the first window's tabs [README.md*], got \(h.tabsText)")
    guard w.windows.models.count == 2 else { Issue.record("clause 10.14: expected 2 models, got \(w.windows.models.count)"); return }
    let second = w.windows.models[1]
    #expect(FullHarness.text(of: second) == "[README.md*]", "clause 10.14: expected the second window's tabs [README.md*], got \(FullHarness.text(of: second))")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: the new window shows the moved tab with its find bar hidden")
func moveToNewWindowFindBarHidden() async {
    guard let (w, m, h) = await movingSet(["README.md", "specs/a/requirements.md"], current: 1) else { return }
    await h.attachPageToCurrentTab(matches: 3)
    await m.toggleFindBar().value
    #expect(m.findBar.isShown, "clause 10.14: instrument fault: expected the find bar shown in the second tab before the move, got \(describe(m.findBar))")
    await w.windows.moveTabToNewWindow(h.tabID(1), of: m).value
    guard w.windows.models.count == 2 else { Issue.record("clause 10.14: expected 2 models, got \(w.windows.models.count)"); return }
    let second = w.windows.models[1]
    #expect(!second.findBar.isShown, "clause 10.14: expected the second model's find bar hidden, got \(describe(second.findBar))")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: moving a tab of a single-file window opens that file again in a window of its own")
func moveToNewWindowSingleFile() async {
    guard let (w, m, h) = await movingSet(["notes.md", "notes.md"], current: 1, singleFile: true) else { return }
    await w.windows.moveTabToNewWindow(h.tabID(0), of: m).value
    guard w.windows.models.count == 2, let h2 = w.harness(w.windows.models[1]) else { Issue.record("clause 10.14: expected 2 models, got \(w.windows.models.count)"); return }
    #expect(h2.scanner.gate.callCount(url("/tmp/P/notes.md")) == 1, "clause 10.14: expected the second model to scan /tmp/P/notes.md once, got \(h2.scanner.gate.callCount(url("/tmp/P/notes.md")))")
    #expect(FullHarness.text(of: w.windows.models[1]) == "[notes.md*]", "clause 10.14: expected the second window's tabs [notes.md*], got \(FullHarness.text(of: w.windows.models[1]))")
    #expect(h.tabsText == "[notes.md*]", "clause 10.14: expected the first window's tabs [notes.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: Must not: a window's only tab opens no window")
func moveOnlyTab() async {
    guard let (w, m, h) = await movingSet(["README.md"], current: 0) else { return }
    let front = w.windows.frontModel
    await w.windows.moveTabToNewWindow(h.tabID(0), of: m).value
    #expect(h.tabsText == "[README.md*]", "clause 10.14: expected the tabs [README.md*], got \(h.tabsText)")
    #expect(w.windows.models.count == 1, "clause 10.14: expected models to hold 1 model, got \(w.windows.models.count)")
    #expect(same(w.windows.frontModel, front), "clause 10.14: expected the front model unchanged")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: Must not: the tab isn't shown in a window that is already open, even one that shows nothing")
func moveNotInOpenWindow() async {
    guard let (w, m, h) = await movingSet(["README.md", "specs/a/requirements.md"], current: 1) else { return }
    let empty = w.windows.modelForNewWindow()
    #expect(empty.state == .nothingOpen, "clause 10.14: instrument fault: expected a window showing nothing open, got \(describe(empty.state))")
    await w.windows.moveTabToNewWindow(h.tabID(1), of: m).value
    #expect(w.windows.models.count == 3, "clause 10.14: expected models to hold 3 models, got \(w.windows.models.count)")
    #expect(empty.state == .nothingOpen, "clause 10.14: expected the window showing nothing still showing nothing, got \(describe(empty.state))")
    #expect(empty.tabs.isEmpty, "clause 10.14: expected the window showing nothing to have no tabs, got \(describe(empty.tabs))")
    guard w.windows.models.count == 3 else { return }
    #expect(w.harness(empty)?.scanner.gate.callCount(root) == 0, "clause 10.14: expected the window showing nothing not to scan /tmp/P")
    #expect(FullHarness.text(of: w.windows.models[2]) == "[specs/a/requirements.md*]", "clause 10.14: expected a new model with the tabs [specs/a/requirements.md*], got \(FullHarness.text(of: w.windows.models[2]))")
    #expect(h.tabsText == "[README.md*]", "clause 10.14: expected the first window's tabs [README.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: movedTab gives the window's folder and the tab's file, and nil for one tab")
func movedTabValue() async {
    let h = FullHarness()
    await h.openTabs(files: files, ["README.md", "specs/a/requirements.md"], current: 1)
    let tabs = h.model.tabs
    let moved = h.model.movedTab(h.tabID(1))
    let expected = ViewerMovedTab(url: root, relativePath: "specs/a/requirements.md")
    #expect(moved == expected, "clause 10.14: expected \(describe(expected)), got \(describe(moved))")
    #expect(h.model.tabs == tabs && h.model.currentTabID == tabs[1].id, "clause 10.14: expected movedTab to change nothing, got \(h.tabsText)")
    let one = FullHarness()
    await one.openTabs(files: files, ["README.md"], current: 0)
    let none = one.model.movedTab(one.tabID(0))
    #expect(none == nil, "clause 10.14: expected nil with one tab, got \(describe(none))")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: movedTab of an id that is no tab's is nil")
func movedTabUnknown() async {
    let h = FullHarness()
    await h.openTabs(files: files, ["README.md", "specs/a/requirements.md"], current: 1)
    let unknown = (h.model.tabs.map(\.id).max() ?? 0) + 1000
    let moved = h.model.movedTab(unknown)
    #expect(moved == nil, "clause 10.14: expected nil for an id that is no tab's, got \(describe(moved))")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: a new model opening a moved tab shows that file in its one tab, with its folders open")
func openMovedTabFile() async {
    let h = FullHarness()
    h.stage(folder: root, files: files)
    await h.model.open(ViewerMovedTab(url: root, relativePath: "specs/a/requirements.md")).value
    #expect(h.tabsText == "[specs/a/requirements.md*]", "clause 10.14: expected the tabs [specs/a/requirements.md*], got \(h.tabsText)")
    #expect(h.model.expandedFolders == ["specs", "specs/a"], "clause 10.14: expected expandedFolders {specs, specs/a}, got \(h.model.expandedFolders.sorted())")
    #expect(h.model.detail == h.document("specs/a/requirements.md"), "clause 10.14: expected the file's text, got \(describe(h.model.detail))")
    #expect(h.readCount("README.md") == 0, "clause 10.14: expected README.md not read, got \(h.readCount("README.md")) calls")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: a new model opening a moved folder tab shows that folder's page, with the folders that hold it open")
func openMovedTabFolder() async {
    let h = FullHarness()
    h.stage(folder: root, files: files)
    await h.model.open(ViewerMovedTab(url: root, relativePath: "specs/a")).value
    #expect(h.tabsText == "[specs/a*]", "clause 10.14: expected the tabs [specs/a*], got \(h.tabsText)")
    if case .folder(let page) = h.model.detail { #expect(page.relativePath == "specs/a", "clause 10.14: expected the page of specs/a, got \(page.relativePath)") }
    else { Issue.record("clause 10.14: expected .folder, got \(describe(h.model.detail))") }
    #expect(h.model.expandedFolders == ["specs"], "clause 10.14: expected expandedFolders {specs}, got \(h.model.expandedFolders.sorted())")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: opening a moved tab whose file isn't listed shows what opening the folder shows")
func openMovedTabGone() async {
    let h = FullHarness()
    h.stage(folder: root, files: files)
    await h.model.open(ViewerMovedTab(url: root, relativePath: "gone.md")).value
    #expect(h.tabsText == "[README.md*]", "clause 10.14: expected the tabs [README.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.14
@Test("viewer-window#10.14: opening a moved tab that showed no file shows what opening the folder shows")
func openMovedTabNoFile() async {
    let h = FullHarness()
    h.stage(folder: root, files: files)
    await h.model.open(ViewerMovedTab(url: root, relativePath: nil)).value
    #expect(h.tabsText == "[README.md*]", "clause 10.14: expected the tabs [README.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.14
// clear-needs: app
@Test("viewer-window#10.14: in the running app, Move Tab to New Window opens the tab in a new window in front",
      .disabled("NOT RUN: needs app: with three tabs, the second scrolled down, choose Move Tab to New Window from the shortcut menu of the second: a new window opens in front showing that tab's file from the top, with its row selected in the sidebar and its find bar hidden, and the first window is left with the other two tabs; with one tab the item is dimmed"))
func moveToNewWindowByHand() {}

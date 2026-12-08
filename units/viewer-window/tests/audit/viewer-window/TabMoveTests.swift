import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 10: moving a tab (10.12) and a tab's shortcut menu (10.13). "The tabs are [a.md, b.md*]" is
// `FullHarness.tabsText`.

private let abc = ["a.md", "b.md", "c.md"]

/// Lets a model that was wrongly going to read or show something do it before a test looks.
private func settle() async { try? await Task.sleep(for: .milliseconds(50)) }

/// The tabs by id, to compare before and after a move.
private func byID(_ h: FullHarness) -> [ViewerTab.ID: ViewerTab] {
    Dictionary(uniqueKeysWithValues: h.model.tabs.map { ($0.id, $0) })
}

// MARK: 10.12

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: moving the current first tab to 2 puts it last, still current, and reads nothing")
func moveFirstToEnd() async {
    let h = FullHarness()
    await h.openTabs(files: abc, abc, current: 0)
    let reads = abc.map(h.readCount)
    h.model.moveTab(h.tabID(0), to: 2)
    await settle()
    #expect(h.tabsText == "[b.md, c.md, a.md*]", "clause 10.12: expected the tabs [b.md, c.md, a.md*], got \(h.tabsText)")
    #expect(abc.map(h.readCount) == reads, "clause 10.12: expected the reader not asked again (\(reads)), got \(abc.map(h.readCount))")
}

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: moving the last tab to 0 puts it first and leaves the current tab")
func moveLastToStart() async {
    let h = FullHarness()
    await h.openTabs(files: abc, abc, current: 1)
    h.model.moveTab(h.tabID(2), to: 0)
    #expect(h.tabsText == "[c.md, a.md, b.md*]", "clause 10.12: expected the tabs [c.md, a.md, b.md*], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: an index past the end puts the tab last, and one before the start puts it first")
func moveOutOfRange() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    h.model.moveTab(h.tabID(0), to: 5)
    #expect(h.tabsText == "[b.md, a.md*]", "clause 10.12: expected the tabs [b.md, a.md*] after moving to 5, got \(h.tabsText)")
    h.model.moveTab(h.tabID(1), to: -1)
    #expect(h.tabsText == "[a.md*, b.md]", "clause 10.12: expected the tabs [a.md*, b.md] after moving to -1, got \(h.tabsText)")
}

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: moving a tab of an id that is neither tab's changes nothing")
func moveUnknownID() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    let unknown = (h.model.tabs.map(\.id).max() ?? 0) + 1000
    h.model.moveTab(unknown, to: 1)
    #expect(h.tabsText == "[a.md*, b.md]", "clause 10.12: expected the tabs [a.md*, b.md], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: after moving the last tab to 1, Show Next Tab makes it current")
func moveThenNext() async {
    let h = FullHarness()
    await h.openTabs(files: abc, abc, current: 0)
    h.model.moveTab(h.tabID(2), to: 1)
    #expect(h.tabsText == "[a.md*, c.md, b.md]", "clause 10.12: expected the tabs [a.md*, c.md, b.md], got \(h.tabsText)")
    await h.model.showNextTab().value
    #expect(h.tabsText == "[a.md, c.md*, b.md]", "clause 10.12: expected c.md's tab current after Show Next Tab, got \(h.tabsText)")
    #expect(h.model.detail == h.document("c.md"), "clause 10.12: expected c.md's text, got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: Must not: moving a tab that isn't current doesn't make it current or read anything")
func moveNotCurrent() async {
    let h = FullHarness()
    await h.openTabs(files: abc, abc, current: 1)
    let before = byID(h)
    let currentID = h.model.currentTabID
    let detail = h.model.detail
    let selection = h.model.selection
    let reads = abc.map(h.readCount)
    h.model.moveTab(h.tabID(0), to: 2)
    h.model.moveTab(h.tabID(2), to: 0)
    await settle()
    #expect(h.model.currentTabID == currentID, "clause 10.12: expected the current tab \(describe(currentID)), got \(describe(h.model.currentTabID))")
    #expect(h.model.detail == detail, "clause 10.12: expected detail \(describe(detail)), got \(describe(h.model.detail))")
    #expect(h.model.selection == selection, "clause 10.12: expected selection \(describe(selection)), got \(describe(h.model.selection))")
    #expect(byID(h) == before, "clause 10.12: expected each tab as it was, got \(describe(h.model.tabs))")
    #expect(abc.map(h.readCount) == reads, "clause 10.12: expected the reader not asked again (\(reads)), got \(abc.map(h.readCount))")
    #expect(await h.waitWatched(["/tmp/P/b.md"], clause: "10.12"), "clause 10.12: expected to watch only /tmp/P/b.md, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: Must not: moving a folder's tab doesn't make its page again")
func moveFolderTabKeepsPage() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md", "specs/x.md"], ["a.md", "specs", "b.md"], current: 0)
    let before = byID(h)
    h.model.moveTab(h.tabID(1), to: 2)
    await settle()
    #expect(h.tabsText == "[a.md*, b.md, specs]", "clause 10.12: expected the tabs [a.md*, b.md, specs], got \(h.tabsText)")
    #expect(byID(h) == before, "clause 10.12: expected each tab, its page included, as it was, got \(describe(h.model.tabs))")
}

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: Must not: moving a tab in one window leaves every other window's tabs")
func moveStaysInWindow() async {
    let w = WindowsHarness()
    let m1 = w.windows.modelForNewWindow()
    let m2 = w.windows.modelForNewWindow()
    guard let h1 = w.harness(m1), let h2 = w.harness(m2) else { return }
    await h1.openTabs(files: abc, abc, current: 0)
    await h2.openTabs(files: abc, abc, current: 2)
    let other = byID(h2)
    let ids1 = Set(m1.tabs.map(\.id))
    m1.moveTab(h1.tabID(0), to: 2)
    // A tab id of the other window, which this window's tab bar can't hold.
    m1.moveTab(h2.tabID(1), to: 0)
    await settle()
    #expect(h1.tabsText == "[b.md, c.md, a.md*]", "clause 10.12: expected the first window's tabs [b.md, c.md, a.md*], got \(h1.tabsText)")
    #expect(Set(m1.tabs.map(\.id)) == ids1, "clause 10.12: expected the first window to hold the same tabs \(ids1.sorted()), got \(m1.tabs.map(\.id))")
    #expect(byID(h2) == other, "clause 10.12: expected the second window's tabs as they were, got \(describe(m2.tabs))")
    #expect(h2.tabsText == "[a.md, b.md, c.md*]", "clause 10.12: expected the second window's tabs [a.md, b.md, c.md*], got \(h2.tabsText)")
    #expect(w.windows.models.count == 2, "clause 10.12: expected still 2 windows, got \(w.windows.models.count)")
}

// clear-clause: viewer-window#10.12
@Test("viewer-window#10.12: property: any run of moves agrees with the order written from the clause, and changes nothing else")
func moveProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1012)
    for round in 0..<100 {
        let h = FullHarness()
        let count = Int.random(in: 1...6, using: &rng)
        let paths = (0..<count).map { _ in abc.randomElement(using: &rng)! }
        let current = Int.random(in: 0..<count, using: &rng)
        await h.openTabs(files: abc, paths, current: current)
        let before = byID(h)
        let currentID = h.model.currentTabID
        let detail = h.model.detail
        let reads = abc.map(h.readCount)
        var expected = h.model.tabs.map(\.id)
        var trace: [String] = []
        for _ in 0..<Int.random(in: 1...6, using: &rng) {
            let id = Int.random(in: 0..<10, using: &rng) == 0 ? 10_000 : expected.randomElement(using: &rng)!
            let index = Int.random(in: -2...(count + 2), using: &rng)
            trace.append("\(id)→\(index)")
            h.model.moveTab(id, to: index)
            expected = TabMoveOracle.moved(expected, id, to: index)
            let note = "round \(round) after \(trace.joined(separator: ", ")) \(seedNote(rng))"
            #expect(h.model.tabs.map(\.id) == expected, "clause 10.12: \(note): expected the tab ids \(expected), got \(h.model.tabs.map(\.id))")
        }
        await settle()
        let note = "round \(round) after \(trace.joined(separator: ", ")) \(seedNote(rng))"
        #expect(byID(h) == before, "clause 10.12: \(note): expected each tab as it was, got \(describe(h.model.tabs))")
        #expect(h.model.currentTabID == currentID, "clause 10.12: \(note): expected the current tab \(describe(currentID)), got \(describe(h.model.currentTabID))")
        #expect(h.model.detail == detail, "clause 10.12: \(note): expected detail \(describe(detail)), got \(describe(h.model.detail))")
        #expect(abc.map(h.readCount) == reads, "clause 10.12: \(note): expected the reader not asked again (\(reads)), got \(abc.map(h.readCount))")
    }
}

// clear-clause: viewer-window#10.12
// clear-needs: app
@Test("viewer-window#10.12: in the running app, dragging the first of three tabs past the third puts it last",
      .disabled("NOT RUN: needs app: with three tabs and the first current, drag the first tab along the tab bar past the third: it follows the pointer, the other two slide left as it passes them, it ends last, it stays current, and its page shows scrolled where it was. Drag a tab that isn't current: it moves and the current tab stays current. Try dragging a tab above or below the tab bar, or onto another window: it doesn't leave its window's tab bar"))
func moveDragByHand() {}

// clear-clause: viewer-window#10.12
// clear-needs: app
@Test("viewer-window#10.12: in the running app, with VoiceOver, the first of two tabs offers Move Right and not Move Left",
      .disabled("NOT RUN: needs app: with VoiceOver on and two tabs, the first tab's actions include Move Right and not Move Left; the second tab's include Move Left and not Move Right; each action moves the tab; with three tabs the middle tab offers both"))
func moveVoiceOverByHand() {}

// MARK: 10.13

// clear-clause: viewer-window#10.13
@Test("viewer-window#10.13: Close Other Tabs on another tab leaves it the only, current tab, and reads its file")
func closeOthersOfOther() async {
    let h = FullHarness()
    await h.openTabs(files: abc, abc, current: 1)
    let reads = h.readCount("a.md")
    await h.model.closeOtherTabs(h.tabID(0)).value
    #expect(h.tabsText == "[a.md*]", "clause 10.13: expected the tabs [a.md*], got \(h.tabsText)")
    #expect(h.readCount("a.md") == reads + 1, "clause 10.13: expected the reader asked for a.md once more (\(reads + 1)), got \(h.readCount("a.md"))")
    #expect(h.model.detail == h.document("a.md"), "clause 10.13: expected a.md's text, got \(describe(h.model.detail))")
    #expect(h.model.selection == "a.md", "clause 10.13: expected selection a.md, got \(describe(h.model.selection))")
    #expect(await h.waitWatched(["/tmp/P/a.md"], clause: "10.13"), "clause 10.13: expected to watch only /tmp/P/a.md, got \(h.watcher.watchedPaths.sorted())")
}

// clear-clause: viewer-window#10.13
@Test("viewer-window#10.13: Close Other Tabs on the current tab leaves it the only tab and doesn't read it again")
func closeOthersOfCurrent() async {
    let h = FullHarness()
    await h.openTabs(files: abc, abc, current: 1)
    let reads = abc.map(h.readCount)
    await h.model.closeOtherTabs(h.tabID(1)).value
    #expect(h.tabsText == "[b.md*]", "clause 10.13: expected the tabs [b.md*], got \(h.tabsText)")
    await settle()
    #expect(abc.map(h.readCount) == reads, "clause 10.13: expected the reader not asked again (\(reads)), got \(abc.map(h.readCount))")
}

// clear-clause: viewer-window#10.13
@Test("viewer-window#10.13: Close Other Tabs with one tab, or of an id that is neither tab's, changes nothing")
func closeOthersNothing() async {
    let h = FullHarness()
    await h.openTabs(files: abc, ["a.md"], current: 0)
    let reads = h.readCount("a.md")
    await h.model.closeOtherTabs(h.tabID(0)).value
    #expect(h.tabsText == "[a.md*]", "clause 10.13: expected the tabs [a.md*], got \(h.tabsText)")
    #expect(h.readCount("a.md") == reads, "clause 10.13: expected the reader not asked again, got \(h.readCount("a.md") - reads) more")
    let two = FullHarness()
    await two.openTabs(files: abc, ["a.md", "b.md"], current: 0)
    let readsTwo = abc.map(two.readCount)
    let unknown = (two.model.tabs.map(\.id).max() ?? 0) + 1000
    await two.model.closeOtherTabs(unknown).value
    #expect(two.tabsText == "[a.md*, b.md]", "clause 10.13: expected the tabs [a.md*, b.md], got \(two.tabsText)")
    #expect(abc.map(two.readCount) == readsTwo, "clause 10.13: expected the reader not asked again (\(readsTwo)), got \(abc.map(two.readCount))")
}

// clear-clause: viewer-window#10.13
@Test("viewer-window#10.13: Close Tab, the menu's first item, closes the tab as in 10.6")
func menuCloseTab() async {
    let h = FullHarness()
    await h.openTabs(files: abc, abc, current: 1)
    await h.model.closeTab(h.tabID(0)).value
    #expect(h.tabsText == "[b.md*, c.md]", "clause 10.13: expected the tabs [b.md*, c.md], got \(h.tabsText)")
}

// clear-clause: viewer-window#10.13
@Test("viewer-window#10.13: Close Other Tabs on a folder's tab leaves it the only tab, showing its page")
func closeOthersFolder() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md", "specs/x.md"], ["a.md", "specs", "b.md"], current: 0)
    guard let tree = h.tree else { Issue.record("instrument fault: no tree"); return }
    await h.model.closeOtherTabs(h.tabID(1)).value
    #expect(h.tabsText == "[specs*]", "clause 10.13: expected the tabs [specs*], got \(h.tabsText)")
    let page = ViewerFolderPage(relativePath: "specs", purpose: nil, entries: FolderPageOracle.entries(ofFolder: "specs", in: tree))
    #expect(h.model.detail == .folder(page), "clause 10.13: expected \(describe(ViewerDetail.folder(page))), got \(describe(h.model.detail))")
}

// clear-clause: viewer-window#10.13
@Test("viewer-window#10.13: property: Close Other Tabs agrees with the clause for any tabs and any tab")
func closeOthersProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1013)
    for round in 0..<100 {
        let h = FullHarness()
        let count = Int.random(in: 1...6, using: &rng)
        let paths = (0..<count).map { _ in abc.randomElement(using: &rng)! }
        let current = Int.random(in: 0..<count, using: &rng)
        await h.openTabs(files: abc, paths, current: current)
        let ids = h.model.tabs.map(\.id)
        let pick = Int.random(in: 0..<12, using: &rng) == 0 ? 10_000 : ids.randomElement(using: &rng)!
        let wasCurrent = h.model.currentTabID == pick
        let path = h.model.tabs.first { $0.id == pick }?.relativePath
        let reads = path.map(h.readCount)
        await h.model.closeOtherTabs(pick).value
        let expected = TabMoveOracle.othersClosed(ids, keeping: pick)
        let note = "round \(round): \(paths) current \(current), tab \(pick) \(seedNote(rng))"
        #expect(h.model.tabs.map(\.id) == expected, "clause 10.13: \(note): expected the tab ids \(expected), got \(h.model.tabs.map(\.id))")
        if ids.count > 1, expected.count == 1 {
            #expect(h.model.currentTabID == expected[0], "clause 10.13: \(note): expected the remaining tab \(expected[0]) current, got \(describe(h.model.currentTabID))")
        }
        if expected.count == 1, ids.count > 1, !wasCurrent, let path, let reads {
            #expect(h.readCount(path) == reads + 1, "clause 10.13: \(note): expected \(path) read once more (\(reads + 1)), got \(h.readCount(path))")
        }
        if expected.count == 1, ids.count > 1, wasCurrent, let path, let reads {
            #expect(h.readCount(path) == reads, "clause 10.13: \(note): expected \(path) not read again (\(reads)), got \(h.readCount(path))")
        }
    }
}

// clear-clause: viewer-window#10.13
// clear-needs: app
@Test("viewer-window#10.13: in the running app, Control-clicking a tab shows Close Tab, Close Other Tabs and Move Tab to New Window",
      .disabled("NOT RUN: needs app: Control-click (or right-click) a tab that isn't current: the shortcut menu shows Close Tab, Close Other Tabs and Move Tab to New Window, in that order, and the current tab stays current; with a single tab all three items are dimmed; Close Tab closes that tab and Close Other Tabs leaves only it, current"))
func menuByHand() {}

// clear-clause: viewer-window#10.13
// clear-needs: app
@Test("viewer-window#10.13: in the running app, with VoiceOver, a tab offers Close Other Tabs and Move Tab to New Window while there is more than one tab",
      .disabled("NOT RUN: needs app: with VoiceOver on and two tabs, each tab's actions include Close Tab, Close Other Tabs and Move Tab to New Window; with one tab it offers none of the three"))
func menuVoiceOverByHand() {}

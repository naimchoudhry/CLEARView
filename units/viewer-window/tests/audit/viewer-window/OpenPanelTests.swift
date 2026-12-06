import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract

// Clauses 9.9 and 9.10: File ▸ Open… with no viewer window, and an opened item closing the open panel.

private let root = url("/tmp/P")

// clear-clause: viewer-window#9.9
// clear-needs: app
@Test("viewer-window#9.9: with only a Help window open, File ▸ Open… (⌘O) opens a viewer window showing the open panel",
      .disabled("NOT RUN: needs app: quit and launch CLEARView, close the viewer window it opens (the Guide, from Help ▸ CLEARView Guide, stays open) so that only the CLEARView Guide is open; press ⌘O (or choose File ▸ Open…): a new viewer window opens showing the open panel at once; cancel the panel: that window shows \"No Folder Open\" with an Open… button; press ⌘O again with that window open: the panel shows in it and no third window opens"))
func openWithNoViewerWindow() {}

// clear-clause: viewer-window#9.10
@Test("viewer-window#9.10: a model showing the open panel at launch closes it when it opens a folder")
func panelClosesOnOpen() async {
    let h = Harness()
    h.model.appDidFinishLaunching()
    #expect(h.model.isOpenPanelShown == true, "instrument fault: expected the panel shown after launching, got \(h.model.isOpenPanelShown)")
    let tree = await h.openFolder(root, files: ["README.md"])
    #expect(h.model.isOpenPanelShown == false, "clause 9.10: expected isOpenPanelShown false after opening /tmp/P, got \(h.model.isOpenPanelShown)")
    #expect(h.model.state == .open(tree), "clause 9.10: expected state .open with /tmp/P's tree, got \(describe(h.model.state))")
}

// clear-clause: viewer-window#9.10
@Test("viewer-window#9.10: a new window's model showing the open panel closes it when the set opens an item in it")
func panelClosesOnSetOpen() async {
    let w = WindowsHarness()
    w.prepare = { $0.stage(folder: root, files: ["README.md"]) }
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    #expect(m.isOpenPanelShown == true, "instrument fault: expected the new window's panel shown (9.2), got \(m.isOpenPanelShown)")
    await w.windows.open([root]).value
    #expect(w.windows.models.count == 1, "clause 9.10: expected the item to open in that window (1 model), got \(w.windows.models.count) models")
    guard case .open(let tree) = m.state, tree.root == root else {
        Issue.record("clause 9.10: expected the model to open /tmp/P, got \(describe(m.state))")
        return
    }
    #expect(m.isOpenPanelShown == false, "clause 9.10: expected isOpenPanelShown false after the item opened, got \(m.isOpenPanelShown)")
}

// clear-clause: viewer-window#9.10
@Test("viewer-window#9.10: asked to open none, a model keeps its open panel")
func panelStaysOnOpenNone() async {
    let h = Harness()
    h.model.appDidFinishLaunching()
    await h.model.open([]).value
    #expect(h.model.isOpenPanelShown == true, "clause 9.10: expected isOpenPanelShown still true after open([]), got \(h.model.isOpenPanelShown)")
    #expect(h.model.state == .nothingOpen, "clause 9.10: expected nothing open after open([]), got \(describe(h.model.state))")
}

// clear-clause: viewer-window#9.10
@Test("viewer-window#9.10: Must not: the panel stays up over the item, while it loads, after it opened, or after it failed")
func panelNeverLeftOverItem() async {
    // While it loads, and after it opened.
    let h = Harness()
    h.model.appDidFinishLaunching()
    h.stage(folder: root, files: ["README.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await waitForScan(h, root, clause: "9.10")
    #expect(h.model.isOpenPanelShown == false, "clause 9.10: expected the panel closed while /tmp/P loads, got \(h.model.isOpenPanelShown)")
    h.scanner.gate.release(root)
    await task.value
    #expect(h.model.isOpenPanelShown == false, "clause 9.10: expected the panel closed once /tmp/P opened, got \(h.model.isOpenPanelShown)")
    // An item that can't be opened is an item opened, too.
    let g = Harness()
    g.model.appDidFinishLaunching()
    g.scanner.gate.set(url("/tmp/Gone"), .failure(.notFound))
    await g.model.open([url("/tmp/Gone")]).value
    #expect(g.model.state == .failed(url("/tmp/Gone"), .notFound), "instrument fault: expected the failed open, got \(describe(g.model.state))")
    #expect(g.model.isOpenPanelShown == false, "clause 9.10: expected the panel closed after /tmp/Gone failed to open, got \(g.model.isOpenPanelShown)")
    // A panel the user asked for (2.2) closes the same way when an item opens in its window.
    let k = Harness()
    k.model.showOpenPanel()
    await k.openFolder(root, files: ["README.md"])
    #expect(k.model.isOpenPanelShown == false, "clause 9.10: expected the panel from showOpenPanel() closed after opening /tmp/P, got \(k.model.isOpenPanelShown)")
}

// clear-clause: viewer-window#9.10
@Test("viewer-window#9.10: only the window that opens the item closes its panel")
func panelOfOtherWindowStays() async {
    let w = WindowsHarness()
    w.prepare = { $0.stage(folder: url("/tmp/B"), files: ["b.md"]) }
    w.windows.appDidFinishLaunching()
    let first = w.windows.modelForNewWindow()
    guard let h1 = w.harness(first) else { return }
    await h1.openFolder(url("/tmp/A"), files: ["a.md"])
    first.showOpenPanel()
    #expect(first.isOpenPanelShown == true, "instrument fault: expected the first window's panel shown, got \(first.isOpenPanelShown)")
    await w.windows.open([url("/tmp/B")]).value
    #expect(w.windows.models.count == 2, "clause 9.3: expected the item in a new window (2 models), got \(w.windows.models.count)")
    #expect(first.isOpenPanelShown == true, "clause 9.10: expected the window that opened nothing to keep its panel, got \(first.isOpenPanelShown)")
    let second = w.windows.modelForNewWindow()
    #expect(second.isOpenPanelShown == false, "clause 9.10: expected the new window that opened /tmp/B to show no panel, got \(second.isOpenPanelShown)")
}

// clear-clause: viewer-window#9.10
// clear-needs: app
@Test("viewer-window#9.10: in the running app, a folder dropped on the Dock icon opens in the window showing the open panel, and the panel closes",
      .disabled("NOT RUN: needs app: quit CLEARView and launch it with nothing to open, so the open panel shows over the window opened at launch; drop a folder on CLEARView's Dock icon: the folder opens in that window, and the panel closes (choosing in a panel left up would have replaced the folder)"))
func panelClosesInApp() {}

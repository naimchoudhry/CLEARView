import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 9: windows. The window set is driven through `makeWindows(makeModel:)`; each model it makes has fakes of
// its own, which the test reaches through `WindowsHarness.harness(_:)`.

/// A window set whose models are made by `FullHarness`, so the test can see what each model asked its fakes.
final class WindowsHarness {
    private(set) var harnesses: [FullHarness] = []
    /// Runs on each new model's harness before the set gets the model.
    var prepare: (FullHarness) -> Void = { _ in }
    /// Makes each new model's harness.
    var makeHarness: () -> FullHarness = { FullHarness() }
    private(set) var windows: (any ViewerWindowsModeling)!

    init() {
        windows = ViewerWindowUnit.makeWindows(makeModel: { [unowned self] in
            let h = self.makeHarness()
            self.prepare(h)
            self.harnesses.append(h)
            return h.model
        })
    }

    func harness(_ model: any ViewerModeling) -> FullHarness? {
        let found = harnesses.first { $0.model === model }
        if found == nil { Issue.record("instrument fault: the set holds a model its makeModel closure didn't make") }
        return found
    }

    /// Whether the set's models are exactly `expected`, in order.
    func holds(_ expected: [any ViewerModeling]) -> Bool {
        let models = windows.models
        return models.count == expected.count && zip(models, expected).allSatisfy { $0 === $1 }
    }
}

private func same(_ a: (any ViewerModeling)?, _ b: (any ViewerModeling)?) -> Bool {
    switch (a, b) {
    case (nil, nil): true
    case let (a?, b?): a === b
    default: false
    }
}

private func name(_ m: (any ViewerModeling)?, _ w: WindowsHarness) -> String {
    guard let m else { return "nil" }
    if let index = w.windows.models.firstIndex(where: { $0 === m }) { return "model #\(index)" }
    return "a model the set doesn't hold"
}

// clear-clause: viewer-window#9.1
@Test("viewer-window#9.1: two windows have two models, and opening a folder in one leaves the other as it was")
func winTwoModels() async {
    let w = WindowsHarness()
    let m1 = w.windows.modelForNewWindow()
    let m2 = w.windows.modelForNewWindow()
    #expect(w.windows.models.count == 2, "clause 9.1: expected models to hold 2 models, got \(w.windows.models.count)")
    #expect(m1 !== m2, "clause 9.1: expected two different models")
    #expect(w.holds([m1, m2]), "clause 9.1: expected models to hold the two models in the order they were made")
    guard let h1 = w.harness(m1) else { return }
    let stateBefore = m2.state, detailBefore = m2.detail, titleBefore = m2.windowTitle
    await h1.openFolder(url("/tmp/A"), files: ["a.md"])
    guard case .open = m1.state else {
        Issue.record("clause 9.1: expected the first model to show /tmp/A open, got \(describe(m1.state))")
        return
    }
    #expect(m2.state == stateBefore, "clause 9.1: expected the other model's state \(describe(stateBefore)), got \(describe(m2.state))")
    #expect(m2.detail == detailBefore, "clause 9.1: expected the other model's detail \(describe(detailBefore)), got \(describe(m2.detail))")
    #expect(m2.windowTitle == titleBefore, "clause 9.1: expected the other model's title \(titleBefore), got \(m2.windowTitle)")
    #expect(m2.tabs.isEmpty, "clause 9.1: expected the other model to have no tabs, got \(describe(m2.tabs))")
}

// clear-clause: viewer-window#9.1
@Test("viewer-window#9.1: each window keeps its own tabs, sidebar, project search and find bar")
func winOwnState() async {
    let w = WindowsHarness()
    let m1 = w.windows.modelForNewWindow()
    let m2 = w.windows.modelForNewWindow()
    guard let h1 = w.harness(m1), let h2 = w.harness(m2) else { return }
    await h1.openFolder(url("/tmp/A"), files: ["a.md", "b.md", "specs/c.md"])
    await h2.openFolder(url("/tmp/B"), files: ["x.md"])
    await m1.openInNewTab("b.md").value
    m1.setFolder("specs", expanded: true)
    m1.sidebarMode = .search
    await m1.setProjectSearch(ProjectSearchQuery(text: "cat", matchCase: true)).value
    await h1.attachPageToCurrentTab()
    await m1.setFindSearch(findSearch("dog")).value
    await m1.toggleFindBar().value
    #expect(h1.tabsText == "[a.md, b.md*]", "clause 9.1: instrument fault: expected the tabs [a.md, b.md*], got \(h1.tabsText)")
    #expect(h2.tabsText == "[x.md*]", "clause 9.1: expected the other window's tabs [x.md*], got \(h2.tabsText)")
    #expect(m2.expandedFolders == [], "clause 9.1: expected the other window's folders [], got \(m2.expandedFolders)")
    #expect(m2.sidebarMode == .files, "clause 9.1: expected the other window on Files, got \(m2.sidebarMode)")
    #expect(m2.projectSearch == ProjectSearchQuery(text: ""), "clause 9.1: expected the other window's project search empty, got \(describe(m2.projectSearch))")
    #expect(m2.findBar == defaultFindBar, "clause 9.1: expected the other window's find bar \(describe(defaultFindBar)), got \(describe(m2.findBar))")
    #expect(h2.searcher.calls.isEmpty, "clause 9.1: expected the other window's searcher not asked, got \(h2.searcher.calls.count) calls")
}

// clear-clause: viewer-window#9.1
@Test("viewer-window#9.1: property: n windows have n distinct models")
func winManyModels() {
    var rng = SplitMix64.fromEnvironment(offset: 91)
    for round in 0..<100 {
        let w = WindowsHarness()
        let n = Int.random(in: 1...8, using: &rng)
        var made: [any ViewerModeling] = []
        for _ in 0..<n { made.append(w.windows.modelForNewWindow()) }
        #expect(w.holds(made), "clause 9.1: round \(round): expected \(n) models in the order made, got \(w.windows.models.count) \(seedNote(rng))")
        for i in 0..<n { for j in (i + 1)..<max(n, i + 1) where j < n {
            #expect(made[i] !== made[j], "clause 9.1: round \(round): expected models \(i) and \(j) to differ \(seedNote(rng))")
        } }
    }
}

// clear-clause: viewer-window#9.1
// clear-needs: app
@Test("viewer-window#9.1: closing one of two windows leaves the other open, and closing the last quits the app, a Help window counting as one",
      .disabled("NOT RUN: needs app: (1) with two viewer windows open (File ▸ New Window), closing one leaves the other open, and closing it too quits CLEARView. (2) With one viewer window and the CLEARView Guide (Help ▸ CLEARView Guide) open, closing the viewer window leaves CLEARView running with the Guide, and closing the Guide too quits it. (3) The same with the Version History window (Help ▸ Version History) in place of the Guide. (4) Closing the Guide while a viewer window is open leaves CLEARView running"))
func winQuitsWhenLastCloses() {}

// clear-clause: viewer-window#9.2
@Test("viewer-window#9.2: after launching, a new window's model shows the open panel and nothing open")
func winNewWindowShowsPanel() {
    let w = WindowsHarness()
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    #expect(m.isOpenPanelShown, "clause 9.2: expected isOpenPanelShown true, got \(m.isOpenPanelShown)")
    #expect(m.state == .nothingOpen, "clause 9.2: expected .nothingOpen, got \(describe(m.state))")
    let second = w.windows.modelForNewWindow()
    #expect(second !== m, "clause 9.2: expected File ▸ New Window to make another model")
    #expect(second.isOpenPanelShown, "clause 9.2: expected the second window's isOpenPanelShown true, got \(second.isOpenPanelShown)")
    #expect(w.windows.models.count == 2, "clause 9.2: expected 2 models, got \(w.windows.models.count)")
}

// clear-clause: viewer-window#9.2
@Test("viewer-window#9.2: cancelling the open panel leaves the window showing No Folder Open with an Open… button")
func winCancelledPanel() {
    let w = WindowsHarness()
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    m.isOpenPanelShown = false
    #expect(m.detail == .message(ViewerOracle.noFolderOpen), "clause 9.2: expected \(describe(ViewerOracle.noFolderOpen)), got \(describe(m.detail))")
    #expect(m.state == .nothingOpen, "clause 9.2: expected .nothingOpen, got \(describe(m.state))")
}

// clear-clause: viewer-window#9.2
// clear-needs: app
@Test("viewer-window#9.2: File ▸ New Window (⌘N) opens a second window showing the open panel",
      .disabled("NOT RUN: needs app: in the running app, ⌘N and File ▸ New Window each open a new viewer window showing the open panel; cancelling the panel leaves \"No Folder Open\" with an Open… button"))
func winNewWindowMenu() {}

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: a front model showing nothing open takes the opened folder, and no model is added")
func winOpenInEmptyFront() async {
    let w = WindowsHarness()
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    guard let h = w.harness(m) else { return }
    h.stage(folder: url("/tmp/P"), files: ["a.md"])
    await w.windows.open([url("/tmp/P")]).value
    #expect(w.windows.models.count == 1, "clause 9.3: expected models to hold 1 model, got \(w.windows.models.count)")
    #expect(h.scanner.gate.callCount(url("/tmp/P")) == 1, "clause 9.3: expected the front model to scan /tmp/P once, got \(h.scanner.gate.callCount(url("/tmp/P")))")
    guard case .open(let tree) = m.state else {
        Issue.record("clause 9.3: expected the front model to show /tmp/P open, got \(describe(m.state))")
        return
    }
    #expect(tree.root == url("/tmp/P"), "clause 9.3: expected the tree of /tmp/P, got root \(tree.root.path)")
}

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: a front model showing a folder keeps it, and the opened folder gets a new model")
func winOpenBesideOpenFolder() async {
    let w = WindowsHarness()
    w.prepare = { $0.stage(folder: url("/tmp/B"), files: ["b.md"]) }
    w.windows.appDidFinishLaunching()
    let first = w.windows.modelForNewWindow()
    guard let h1 = w.harness(first) else { return }
    await h1.openFolder(url("/tmp/A"), files: ["a.md"])
    let stateBefore = first.state
    await w.windows.open([url("/tmp/B")]).value
    #expect(w.windows.models.count == 2, "clause 9.3: expected models to hold 2 models, got \(w.windows.models.count)")
    #expect(first.state == stateBefore, "clause 9.3: expected the first window still showing /tmp/A (\(describe(stateBefore))), got \(describe(first.state))")
    #expect(h1.scanner.gate.callCount(url("/tmp/B")) == 0, "clause 9.3: expected the first model not to scan /tmp/B")
    guard w.windows.models.count == 2, let h2 = w.harness(w.windows.models[1]) else { return }
    #expect(h2.scanner.gate.callCount(url("/tmp/B")) == 1, "clause 9.3: expected the second model to scan /tmp/B once, got \(h2.scanner.gate.callCount(url("/tmp/B")))")
    let next = w.windows.modelForNewWindow()
    #expect(same(next, w.windows.models[1]), "clause 9.3: expected modelForNewWindow() to return the model that opens /tmp/B")
    #expect(next.isOpenPanelShown == false, "clause 9.3: expected that model's isOpenPanelShown false, got \(next.isOpenPanelShown)")
    #expect(w.windows.models.count == 2, "clause 9.3: expected still 2 models, got \(w.windows.models.count)")
}

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: two items go to the front model and a new one")
func winOpenTwoItems() async {
    let w = WindowsHarness()
    w.windows.appDidFinishLaunching()
    let front = w.windows.modelForNewWindow()
    guard let h1 = w.harness(front) else { return }
    await w.windows.open([url("/tmp/A"), url("/tmp/B")]).value
    #expect(w.windows.models.count == 2, "clause 9.3: expected models to hold 2 models, got \(w.windows.models.count)")
    #expect(h1.scanner.gate.calls == ["/tmp/A"], "clause 9.3: expected the front model to scan /tmp/A only, got \(h1.scanner.gate.calls)")
    guard w.windows.models.count == 2, let h2 = w.harness(w.windows.models[1]) else { return }
    #expect(h2.scanner.gate.calls == ["/tmp/B"], "clause 9.3: expected the new model to scan /tmp/B only, got \(h2.scanner.gate.calls)")
}

// clear-clause: viewer-window#9.3, viewer-window#9.8
@Test("viewer-window#9.3: before the app has launched an item waits for a window, which then shows no open panel")
func winOpenBeforeLaunch() async {
    let w = WindowsHarness()
    await w.windows.open([url("/tmp/P")]).value
    #expect(w.windows.models.count == 1, "clause 9.3: expected models to hold 1 model, got \(w.windows.models.count)")
    guard w.windows.models.count == 1, let h = w.harness(w.windows.models[0]) else { return }
    #expect(h.scanner.gate.callCount(url("/tmp/P")) == 1, "clause 9.3: expected the model to scan /tmp/P once, got \(h.scanner.gate.callCount(url("/tmp/P")))")
    let first = w.windows.models[0]
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    #expect(same(m, first), "clause 9.3: expected modelForNewWindow() to return the model waiting for a window")
    #expect(m.isOpenPanelShown == false, "clause 9.3: expected isOpenPanelShown false, got \(m.isOpenPanelShown)")
    #expect(w.windows.models.count == 1, "clause 9.3: expected still 1 model, got \(w.windows.models.count)")
}

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: before the app has launched, each of several items waits for a window of its own, in order")
func winOpenSeveralBeforeLaunch() async {
    let w = WindowsHarness()
    await w.windows.open([url("/tmp/A"), url("/tmp/B"), url("/tmp/C")]).value
    #expect(w.windows.models.count == 3, "clause 9.3: expected models to hold 3 models, got \(w.windows.models.count)")
    guard w.windows.models.count == 3 else { return }
    let waiting = w.windows.models
    for (index, folder) in ["/tmp/A", "/tmp/B", "/tmp/C"].enumerated() {
        guard let h = w.harness(waiting[index]) else { return }
        #expect(h.scanner.gate.calls == [folder], "clause 9.3: expected model #\(index) to scan \(folder) only, got \(h.scanner.gate.calls)")
    }
    w.windows.appDidFinishLaunching()
    for index in 0..<3 {
        let m = w.windows.modelForNewWindow()
        #expect(same(m, waiting[index]), "clause 9.3: expected modelForNewWindow() #\(index) to return the waiting model #\(index), got \(name(m, w))")
        #expect(m.isOpenPanelShown == false, "clause 9.3: expected waiting model #\(index)'s isOpenPanelShown false, got \(m.isOpenPanelShown)")
    }
    #expect(w.windows.models.count == 3, "clause 9.3: expected still 3 models, got \(w.windows.models.count)")
}

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: opening no items changes nothing")
func winOpenNothing() async {
    let w = WindowsHarness()
    await w.windows.open([]).value
    #expect(w.windows.models.isEmpty, "clause 9.3: expected no models, got \(w.windows.models.count)")
    #expect(w.windows.frontModel == nil, "clause 9.3: expected no front model")
    w.windows.appDidFinishLaunching()
    let m = w.windows.modelForNewWindow()
    let stateBefore = m.state, panelBefore = m.isOpenPanelShown
    await w.windows.open([]).value
    #expect(w.windows.models.count == 1, "clause 9.3: expected 1 model, got \(w.windows.models.count)")
    #expect(m.state == stateBefore && m.isOpenPanelShown == panelBefore, "clause 9.3: expected the model unchanged, got \(describe(m.state)), panel \(m.isOpenPanelShown)")
    #expect(same(w.windows.frontModel, m), "clause 9.3: expected the front model unchanged")
}

/// What the front model shows before an open (9.3).
private enum FrontStatus: CaseIterable { case nothingOpen, open, loading, failed }

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: Must not: an item never goes to a window that shows a folder or file, or is loading one")
func winNeverInBusyWindow() async {
    for status in [FrontStatus.open, .loading] {
        let w = WindowsHarness()
        w.windows.appDidFinishLaunching()
        let front = w.windows.modelForNewWindow()
        guard let h = w.harness(front) else { return }
        var held: Task<Void, Never>?
        if status == .open {
            await h.openFolder(url("/tmp/A"), files: ["a.md"])
        } else {
            h.stage(folder: url("/tmp/A"), files: ["a.md"])
            h.scanner.gate.hold(url("/tmp/A"))
            held = front.open([url("/tmp/A")])
            await h.waitScanned(url("/tmp/A"), clause: "9.3")
        }
        await w.windows.open([url("/tmp/B")]).value
        #expect(h.scanner.gate.callCount(url("/tmp/B")) == 0, "clause 9.3: front \(status): expected the front model not to scan /tmp/B")
        #expect(w.windows.models.count == 2, "clause 9.3: front \(status): expected models to hold 2 models, got \(w.windows.models.count)")
        if status == .loading {
            #expect(front.state == .loading(url("/tmp/A")), "clause 9.3: front loading: expected .loading(/tmp/A), got \(describe(front.state))")
            h.scanner.gate.release(url("/tmp/A"))
        }
        if let held { await held.value }
    }
}

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: a front model whose open failed takes the opened folder")
func winOpenInFailedFront() async {
    let w = WindowsHarness()
    w.windows.appDidFinishLaunching()
    let front = w.windows.modelForNewWindow()
    guard let h = w.harness(front) else { return }
    h.scanner.gate.set(url("/tmp/Gone"), .failure(.notFound))
    await front.open([url("/tmp/Gone")]).value
    #expect(front.state == .failed(url("/tmp/Gone"), .notFound), "clause 9.3: instrument fault: expected the failed open, got \(describe(front.state))")
    h.stage(folder: url("/tmp/P"), files: ["a.md"])
    await w.windows.open([url("/tmp/P")]).value
    #expect(w.windows.models.count == 1, "clause 9.3: expected models to hold 1 model, got \(w.windows.models.count)")
    #expect(h.scanner.gate.callCount(url("/tmp/P")) == 1, "clause 9.3: expected the front model to scan /tmp/P once, got \(h.scanner.gate.callCount(url("/tmp/P")))")
}

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: property: the first item takes an empty or failed front window, the rest each a new one")
func winOpenProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 93)
    for round in 0..<100 {
        let w = WindowsHarness()
        w.windows.appDidFinishLaunching()
        let front = w.windows.modelForNewWindow()
        guard let h = w.harness(front) else { return }
        let status = FrontStatus.allCases.randomElement(using: &rng)!
        var held: Task<Void, Never>?
        switch status {
        case .nothingOpen: break
        case .open: await h.openFolder(url("/tmp/F"), files: ["f.md"])
        case .loading:
            h.stage(folder: url("/tmp/F"), files: ["f.md"])
            h.scanner.gate.hold(url("/tmp/F"))
            held = front.open([url("/tmp/F")])
            await h.waitScanned(url("/tmp/F"), clause: "9.3")
        case .failed:
            h.scanner.gate.set(url("/tmp/F"), .failure(.unreadable))
            await front.open([url("/tmp/F")]).value
        }
        let items = (0..<Int.random(in: 1...3, using: &rng)).map { url("/tmp/U\($0)") }
        await w.windows.open(items).value
        let reuses = status == .nothingOpen || status == .failed
        let expectedNew = reuses ? items.count - 1 : items.count
        let note = "round \(round), front \(status), \(items.count) items \(seedNote(rng))"
        #expect(w.windows.models.count == 1 + expectedNew, "clause 9.3: \(note): expected \(1 + expectedNew) models, got \(w.windows.models.count)")
        if reuses {
            #expect(h.scanner.gate.callCount(items[0]) == 1, "clause 9.3: \(note): expected the front model to scan \(items[0].path)")
        } else {
            for item in items { #expect(h.scanner.gate.callCount(item) == 0, "clause 9.3: \(note): expected the busy front model not to scan \(item.path)") }
        }
        let newItems = reuses ? Array(items.dropFirst()) : items
        if w.windows.models.count == 1 + newItems.count {
            for (index, item) in newItems.enumerated() {
                guard let nh = w.harness(w.windows.models[1 + index]) else { return }
                #expect(nh.scanner.gate.calls == [item.path], "clause 9.3: \(note): expected new model #\(index + 1) to scan \(item.path) only, got \(nh.scanner.gate.calls)")
            }
        }
        if status == .loading { h.scanner.gate.release(url("/tmp/F")) }
        if let held { await held.value }
    }
}

// clear-clause: viewer-window#9.3
@Test("viewer-window#9.3: fuzz: any list of items from Finder never crashes the set or loses an item")
func winOpenFuzz() async {
    var rng = SplitMix64.fromEnvironment(offset: 930)
    let pieces = ["a", "b c", "ü", "..", ".", "x.md", "日本", "", "%20", "a\nb", "😀", String(repeating: "z", count: 300)]
    for round in 0..<100 {
        let w = WindowsHarness()
        if Bool.random(using: &rng) { w.windows.appDidFinishLaunching() }
        let count = Int.random(in: 0...5, using: &rng)
        var items: [URL] = []
        for _ in 0..<count {
            let depth = Int.random(in: 1...4, using: &rng)
            let path = "/" + (0..<depth).map { _ in pieces.randomElement(using: &rng)! }.joined(separator: "/")
            items.append(URL(fileURLWithPath: path))
        }
        await w.windows.open(items).value
        if count == 0 {
            #expect(w.windows.models.isEmpty, "clause 9.3: round \(round): expected no models for no items, got \(w.windows.models.count) \(seedNote(rng))")
        } else {
            #expect(w.windows.models.count >= count - 1 && w.windows.models.count <= count,
                    "clause 9.3: round \(round): expected \(count - 1)…\(count) models for \(count) items, got \(w.windows.models.count) \(seedNote(rng))")
            let scanned = w.harnesses.reduce(0) { $0 + $1.scanner.gate.calls.count }
            #expect(scanned == count, "clause 9.3: round \(round): expected \(count) scans, got \(scanned) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#9.4
@Test("viewer-window#9.4: activating a window makes its model the front model")
func winActivate() {
    let w = WindowsHarness()
    let m1 = w.windows.modelForNewWindow()
    let m2 = w.windows.modelForNewWindow()
    w.windows.activate(m2)
    #expect(same(w.windows.frontModel, m2), "clause 9.4: expected frontModel to be model #1, got \(name(w.windows.frontModel, w))")
    w.windows.activate(m1)
    #expect(same(w.windows.frontModel, m1), "clause 9.4: expected frontModel to be model #0, got \(name(w.windows.frontModel, w))")
}

// clear-clause: viewer-window#9.4
@Test("viewer-window#9.4: a new set has no front model, and a new window's model becomes it")
func winFrontOfNewSet() {
    let w = WindowsHarness()
    #expect(w.windows.frontModel == nil, "clause 9.4: expected nil, got \(name(w.windows.frontModel, w))")
    let m = w.windows.modelForNewWindow()
    #expect(same(w.windows.frontModel, m), "clause 9.4: expected frontModel to be the model modelForNewWindow() returned, got \(name(w.windows.frontModel, w))")
    let m2 = w.windows.modelForNewWindow()
    #expect(same(w.windows.frontModel, m2), "clause 9.4: expected frontModel to be the newest model, got \(name(w.windows.frontModel, w))")
}

// clear-clause: viewer-window#9.4
@Test("viewer-window#9.4: property: the front model is the one most recently activated or made")
func winFrontProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 94)
    for round in 0..<100 {
        let w = WindowsHarness()
        var made: [any ViewerModeling] = []
        var front: (any ViewerModeling)?
        for _ in 0..<Int.random(in: 2...5, using: &rng) {
            let m = w.windows.modelForNewWindow()
            made.append(m)
            front = m
        }
        for step in 0..<10 {
            if Int.random(in: 0..<4, using: &rng) == 0, made.count < 7 {
                let m = w.windows.modelForNewWindow()
                made.append(m)
                front = m
            } else {
                let m = made.randomElement(using: &rng)!
                w.windows.activate(m)
                front = m
            }
            #expect(same(w.windows.frontModel, front), "clause 9.4: round \(round) step \(step): expected the front model \(name(front, w)), got \(name(w.windows.frontModel, w)) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#9.4
// clear-needs: app
@Test("viewer-window#9.4: the menu commands act on the window in front only",
      .disabled("NOT RUN: needs app: with two windows open, ⌘O shows the open panel for the window in front only; ⌘T, ⌘F and the other menu commands act on the window in front"))
func winMenuActsOnFront() {}

// clear-clause: viewer-window#9.5
// clear-needs: app
@Test("viewer-window#9.5: File ▸ Close Window has ⇧⌘W, or ⌘W while Close Tab is dimmed, and closes the window in front",
      .disabled("NOT RUN: needs app: with one tab open, File ▸ Close Tab is dimmed and ⌘W (File ▸ Close Window) closes the window; with two tabs, Close Tab has ⌘W and closes the tab, and ⇧⌘W closes the window; File ▸ Close Window is in the File menu"))
func winCloseWindowMenu() {}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: a closed window's model stops watching")
func winCloseStopsWatching() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    guard await h.waitWatched(["/tmp/P/a.md"], clause: "9.6") else { return }
    h.model.windowDidClose()
    _ = await waitUntil(clause: "9.6", "the sequence from changes(of:) for /tmp/P/a.md ended; \(h.watcher.watchedPaths.sorted()) still watched") {
        h.watcher.liveCount(url("/tmp/P/a.md")) == 0
    }
    #expect(h.watcher.watchedPaths.isEmpty, "clause 9.6: expected nothing watched after windowDidClose(), got \(h.watcher.watchedPaths.sorted())")
    #expect(h.watcher.endedCount(url("/tmp/P/a.md")) >= 1, "clause 9.6: expected the sequence for /tmp/P/a.md to have ended, got \(h.watcher.endedCount(url("/tmp/P/a.md"))) ended")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: a read still running when the window closes is cancelled and shows nothing")
func winCloseDuringRead() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "b.md"])
    let b = url("/tmp/P/b.md")
    h.reader.gate.set(b, .success("B"))
    h.reader.gate.hold(b)
    let task = h.model.select("b.md")
    await h.waitRead("b.md", clause: "9.6")
    h.model.windowDidClose()
    h.reader.gate.release(b)
    _ = await finishes(task, clause: "9.6", "the select task after windowDidClose()")
    await settle(0.2)
    #expect(h.model.detail != h.document("b.md", text: "B"), "clause 9.6: expected detail not to show \"B\" after windowDidClose(), got \(describe(h.model.detail))")
    #expect(h.reader.gate.cancelledCount(b) == 1, "clause 9.6: expected the read of b.md to be cancelled once, got \(h.reader.gate.cancelledCount(b))")
    #expect(!h.model.tabs.contains { $0.detail == h.document("b.md", text: "B") }, "clause 9.6: expected no tab to show \"B\", got \(describe(h.model.tabs))")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: a scan still running when the window closes is cancelled and shows nothing")
func winCloseDuringScan() async {
    let h = FullHarness()
    let root = url("/tmp/P")
    h.stage(folder: root, files: ["a.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await h.waitScanned(root, clause: "9.6")
    h.model.windowDidClose()
    h.scanner.gate.release(root)
    _ = await finishes(task, clause: "9.6", "the open task after windowDidClose()")
    await settle(0.2)
    #expect(h.scanner.gate.cancelledCount(root) == 1, "clause 9.6: expected the scan to be cancelled once, got \(h.scanner.gate.cancelledCount(root))")
    if case .open = h.model.state { Issue.record("clause 9.6: expected the closed window not to show the tree, got \(describe(h.model.state))") }
    #expect(h.model.tabs.isEmpty, "clause 9.6: expected no tabs in the closed window, got \(describe(h.model.tabs))")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: a project search still running when the window closes is cancelled and shows nothing")
func winCloseDuringSearch() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    let query = ProjectSearchQuery(text: "cat")
    h.searcher.set(query, .success([h.result("a.md", lines: [(1, 1)])]))
    h.searcher.hold(query)
    let task = h.model.setProjectSearch(query)
    await h.waitSearched(1, clause: "9.6")
    h.model.windowDidClose()
    h.searcher.release(query)
    _ = await finishes(task, clause: "9.6", "the search task after windowDidClose()")
    await settle(0.2)
    #expect(h.searcher.cancelledCount(query) == 1, "clause 9.6: expected the search to be cancelled once, got \(h.searcher.cancelledCount(query))")
    #expect(h.model.projectSearchResults.isEmpty, "clause 9.6: expected no results in the closed window, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchSummary == "", "clause 9.6: expected no summary in the closed window, got \(h.model.projectSearchSummary)")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: Must not: a change report or a page's find result after closing shows nothing")
func winCloseIgnoresLaterReports() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.attachPageToCurrentTab(matches: 2)
    await h.model.setFindSearch(findSearch("cat")).value
    await h.model.toggleFindBar().value
    let before = h.model.findBar
    let reads = h.readCount("a.md")
    h.model.windowDidClose()
    h.watcher.report(url("/tmp/P/a.md"))
    h.model.pageDidFind(MarkdownFindResult(count: 9, current: 3, error: nil), inTab: h.model.currentTabID ?? 0)
    await settle(0.3)
    #expect(h.readCount("a.md") == reads, "clause 9.6: expected no read after the window closed, got \(h.readCount("a.md") - reads) more")
    #expect(h.model.findBar.result == before.result, "clause 9.6: expected the find bar's result \(describe(before.result)) unchanged after closing, got \(describe(h.model.findBar.result))")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: closing a window through the window set stops its model watching")
func winSetCloseStopsWatching() async {
    let w = WindowsHarness()
    let m = w.windows.modelForNewWindow()
    guard let h = w.harness(m) else { return }
    await h.openFolder(files: ["a.md"])
    guard await h.waitWatched(["/tmp/P/a.md"], clause: "9.6") else { return }
    w.windows.close(m)
    _ = await waitUntil(clause: "9.6", "the sequence from changes(of:) for /tmp/P/a.md ended after the set's close(_:); \(h.watcher.watchedPaths.sorted()) still watched") {
        h.watcher.liveCount(url("/tmp/P/a.md")) == 0
    }
    #expect(h.watcher.watchedPaths.isEmpty, "clause 9.6: expected nothing watched after the set's close(_:), got \(h.watcher.watchedPaths.sorted())")
    #expect(h.watcher.endedCount(url("/tmp/P/a.md")) >= 1, "clause 9.6: expected the sequence for /tmp/P/a.md to have ended, got \(h.watcher.endedCount(url("/tmp/P/a.md"))) ended")
    #expect(w.windows.models.isEmpty, "clause 9.6: instrument fault: expected the set not to hold the closed model, got \(w.windows.models.count)")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: a read held back when the window set closes the window is never shown")
func winSetCloseDuringRead() async {
    let w = WindowsHarness()
    let m = w.windows.modelForNewWindow()
    guard let h = w.harness(m) else { return }
    await h.openFolder(files: ["a.md", "b.md"])
    let b = url("/tmp/P/b.md")
    h.reader.gate.set(b, .success("B"))
    h.reader.gate.hold(b)
    let task = m.select("b.md")
    await h.waitRead("b.md", clause: "9.6")
    w.windows.close(m)
    h.reader.gate.release(b)
    _ = await finishes(task, clause: "9.6", "the select task after the set's close(_:)")
    await settle(0.2)
    #expect(m.detail != h.document("b.md", text: "B"), "clause 9.6: expected detail not to show \"B\" after the set's close(_:), got \(describe(m.detail))")
    #expect(h.reader.gate.cancelledCount(b) == 1, "clause 9.6: expected the read of b.md to be cancelled once by the set's close(_:), got \(h.reader.gate.cancelledCount(b))")
    #expect(!m.tabs.contains { $0.detail == h.document("b.md", text: "B") }, "clause 9.6: expected no tab to show \"B\", got \(describe(m.tabs))")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: a scan held back when the window set closes the window is never shown")
func winSetCloseDuringScan() async {
    let w = WindowsHarness()
    let m = w.windows.modelForNewWindow()
    guard let h = w.harness(m) else { return }
    let root = url("/tmp/P")
    h.stage(folder: root, files: ["a.md"])
    h.scanner.gate.hold(root)
    let task = m.open([root])
    await h.waitScanned(root, clause: "9.6")
    w.windows.close(m)
    h.scanner.gate.release(root)
    _ = await finishes(task, clause: "9.6", "the open task after the set's close(_:)")
    await settle(0.2)
    #expect(h.scanner.gate.cancelledCount(root) == 1, "clause 9.6: expected the scan to be cancelled once by the set's close(_:), got \(h.scanner.gate.cancelledCount(root))")
    if case .open = m.state { Issue.record("clause 9.6: expected the closed window not to show the tree, got \(describe(m.state))") }
    #expect(m.tabs.isEmpty, "clause 9.6: expected no tabs in the closed window, got \(describe(m.tabs))")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: a project search held back when the window set closes the window is never shown")
func winSetCloseDuringSearch() async {
    let w = WindowsHarness()
    let m = w.windows.modelForNewWindow()
    guard let h = w.harness(m) else { return }
    await h.openFolder(files: ["a.md"])
    let query = ProjectSearchQuery(text: "cat")
    h.searcher.set(query, .success([h.result("a.md", lines: [(1, 1)])]))
    h.searcher.hold(query)
    let task = m.setProjectSearch(query)
    await h.waitSearched(1, clause: "9.6")
    w.windows.close(m)
    h.searcher.release(query)
    _ = await finishes(task, clause: "9.6", "the search task after the set's close(_:)")
    await settle(0.2)
    #expect(h.searcher.cancelledCount(query) == 1, "clause 9.6: expected the search to be cancelled once by the set's close(_:), got \(h.searcher.cancelledCount(query))")
    #expect(m.projectSearchResults.isEmpty, "clause 9.6: expected no results in the closed window, got \(describe(m.projectSearchResults))")
    #expect(m.projectSearchSummary == "", "clause 9.6: expected no summary in the closed window, got \(m.projectSearchSummary)")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: closing windows removes their models, and the window in front before becomes the front model")
func winCloseSet() {
    let w = WindowsHarness()
    let m1 = w.windows.modelForNewWindow()
    let m2 = w.windows.modelForNewWindow()
    w.windows.activate(m1)
    w.windows.activate(m2)
    w.windows.close(m2)
    #expect(w.holds([m1]), "clause 9.6: expected models [model #0] after closing the front one, got \(w.windows.models.count) models")
    #expect(same(w.windows.frontModel, m1), "clause 9.6: expected frontModel to be the first model, got \(name(w.windows.frontModel, w))")
    w.windows.close(m1)
    #expect(w.windows.models.isEmpty, "clause 9.6: expected no models, got \(w.windows.models.count)")
    #expect(w.windows.frontModel == nil, "clause 9.6: expected frontModel nil, got \(name(w.windows.frontModel, w))")
}

// clear-clause: viewer-window#9.6
@Test("viewer-window#9.6: property: after any closes, the front model is the most recently in front of those left")
func winCloseProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 96)
    for round in 0..<100 {
        let w = WindowsHarness()
        var live: [any ViewerModeling] = []
        for _ in 0..<Int.random(in: 2...6, using: &rng) { live.append(w.windows.modelForNewWindow()) }
        // Most recently in front last: the models were made in order, so each was in front when made.
        var recency = live
        for _ in 0..<Int.random(in: 0...6, using: &rng) {
            let m = live.randomElement(using: &rng)!
            w.windows.activate(m)
            recency.removeAll { $0 === m }
            recency.append(m)
        }
        while !live.isEmpty {
            let victim = live.randomElement(using: &rng)!
            w.windows.close(victim)
            live.removeAll { $0 === victim }
            recency.removeAll { $0 === victim }
            #expect(w.holds(live), "clause 9.6: round \(round): expected \(live.count) models left, got \(w.windows.models.count) \(seedNote(rng))")
            #expect(same(w.windows.frontModel, recency.last), "clause 9.6: round \(round): expected the front model \(name(recency.last, w)), got \(name(w.windows.frontModel, w)) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#9.7
// clear-needs: app
@Test("viewer-window#9.7: the app has no macOS window tabs",
      .disabled("NOT RUN: needs app: the View menu has no Show Tab Bar item, the Window menu has no Merge All Windows item, and no window shows a tab bar of macOS's own"))
func winNoSystemTabs() {}

// clear-clause: viewer-window#9.8
@Test("viewer-window#9.8: finishing launching shows the open panel in the window opened at launch")
func winLaunchShowsPanel() {
    let w = WindowsHarness()
    let m = w.windows.modelForNewWindow()
    #expect(m.isOpenPanelShown == false, "clause 9.8: expected isOpenPanelShown false before launching has finished, got \(m.isOpenPanelShown)")
    w.windows.appDidFinishLaunching()
    #expect(m.isOpenPanelShown, "clause 9.8: expected isOpenPanelShown true after appDidFinishLaunching(), got \(m.isOpenPanelShown)")
}

// clear-clause: viewer-window#9.8
@Test("viewer-window#9.8: the model opening an item asked of the app at launch shows no open panel")
func winLaunchToOpenNoPanel() async {
    let w = WindowsHarness()
    await w.windows.open([url("/tmp/P")]).value
    let m = w.windows.modelForNewWindow()
    w.windows.appDidFinishLaunching()
    #expect(w.windows.models.count == 1, "clause 9.8: expected 1 model, got \(w.windows.models.count)")
    #expect(m.isOpenPanelShown == false, "clause 9.8: expected isOpenPanelShown false, got \(m.isOpenPanelShown)")
    guard w.windows.models.count == 1, let h = w.harness(w.windows.models[0]) else { return }
    #expect(h.scanner.gate.callCount(url("/tmp/P")) == 1, "clause 9.8: expected the model to scan /tmp/P once, got \(h.scanner.gate.callCount(url("/tmp/P")))")
}

// clear-clause: viewer-window#9.8
// clear-needs: app
@Test("viewer-window#9.8: finishing launching asks for a window for each model still waiting for one",
      .disabled("NOT RUN: needs app: quit CLEARView, then drop two folders on its Dock icon: it opens two windows, one for each folder, and no open panel appears"))
func winLaunchOpensWaitingWindows() {}

// clear-clause: viewer-window#9.4, viewer-window#9.5
// clear-needs: app
@Test("viewer-window#9.5: while a Help window is the key window, File ▸ Close Window and File ▸ Close Tab each close it",
      .disabled("NOT RUN: needs app: open Help ▸ CLEARView Guide so it is the key window, in front of a viewer window; choose File ▸ Close Window: the Guide closes and the viewer window stays. Open the Guide again and choose File ▸ Close Tab: the Guide closes, whether the viewer window has one tab or several, and neither item is dimmed while the Guide is key. Repeat with Help ▸ Version History. Press ⇧⌘W and ⌘W with the Guide key: each closes the Guide, and no tab or window of the viewer window closes"))
func winHelpKeyCloses() {}

// clear-clause: viewer-window#9.5
// clear-needs: app
@Test("viewer-window#9.5: with the CLEARView Guide in front of a viewer window that has two tabs, ⌘W closes the Guide and the window keeps both tabs",
      .disabled("NOT RUN: needs app: open a folder in a viewer window and add a second tab (⌘T); choose Help ▸ CLEARView Guide so the Guide is in front of it; press ⌘W: the Guide closes, the viewer window is still open and still has both tabs (the tab bar shows two tabs, the same files as before)"))
func winGuideCloseKeepsTabs() {}

// clear-clause: viewer-window#9.5, viewer-window#10.9
// clear-needs: app
@Test("viewer-window#9.5: with the CLEARView Guide in front of a viewer window that has one tab, File ▸ Close Tab isn't dimmed and closes the Guide",
      .disabled("NOT RUN: needs app: open a folder in a viewer window with one tab; choose Help ▸ CLEARView Guide so the Guide is the key window; open the File menu: Close Tab is not dimmed (Close Window isn't either); choose Close Tab: the Guide closes and the viewer window stays open with its one tab; with the viewer window key again, Close Tab is dimmed"))
func winGuideCloseTabNotDimmed() {}

// clear-clause: viewer-window#9.8
@Test("viewer-window#9.8: items handed over after launch, with no window open, wait for a window that shows no open panel")
func winOpenWithNoWindowAfterLaunch() async {
    let w = WindowsHarness()
    w.prepare = { $0.stage(folder: url("/tmp/P"), files: ["a.md"]) }
    w.windows.appDidFinishLaunching()
    let closed = w.windows.modelForNewWindow()
    w.windows.close(closed)
    #expect(w.windows.models.isEmpty, "clause 9.8: instrument fault: expected no windows open, got \(w.windows.models.count) models")
    await w.windows.open([url("/tmp/P")]).value
    #expect(w.windows.models.count == 1, "clause 9.8: expected models to hold 1 model for the item, got \(w.windows.models.count)")
    guard w.windows.models.count == 1, let h = w.harness(w.windows.models[0]) else { return }
    #expect(h.scanner.gate.callCount(url("/tmp/P")) == 1, "clause 9.8: expected the model to scan /tmp/P once, got \(h.scanner.gate.callCount(url("/tmp/P")))")
    let next = w.windows.modelForNewWindow()
    #expect(same(next, w.windows.models[0]), "clause 9.8: expected modelForNewWindow() to return the model that opens /tmp/P, got \(name(next, w))")
    #expect(next.isOpenPanelShown == false, "clause 9.8: expected that model's isOpenPanelShown false, got \(next.isOpenPanelShown)")
    #expect(w.windows.models.count == 1, "clause 9.8: expected still 1 model, got \(w.windows.models.count)")
}

// clear-clause: viewer-window#9.8
// clear-needs: app
@Test("viewer-window#9.8: with only the CLEARView Guide open, dropping a folder on CLEARView's Dock icon opens it in a new viewer window",
      .disabled("NOT RUN: needs app: close every viewer window while the CLEARView Guide stays open (CLEARView keeps running); drop a folder on CLEARView's Dock icon: a new viewer window opens showing that folder (its files in the sidebar, the first file shown), with no open panel, and the Guide stays open"))
func winGuideOnlyDockDrop() {}

// clear-clause: viewer-window#9.8
// clear-needs: app
@Test("viewer-window#9.8: CLEARView restores no windows from an earlier launch",
      .disabled("NOT RUN: needs app: with two viewer windows open on folders, and the Guide open, quit CLEARView (⌘Q) and launch it again: one window opens, showing the open panel and \"No Folder Open\"; neither earlier window comes back, and nor does the Guide"))
func winNoRestoredWindows() {}

// clear-clause: viewer-window#9.8
// clear-needs: app
@Test("viewer-window#9.8: finishing launching with items waiting and no window open opens a viewer window that takes the first item",
      .disabled("NOT RUN: needs app: quit CLEARView with windows open, then run `open -a CLEARView <folder>` (or drop a folder on its Dock icon): exactly one viewer window opens, showing that folder with no open panel, and no window from the earlier launch comes back"))
func winLaunchWithItemsOpensWindow() {}

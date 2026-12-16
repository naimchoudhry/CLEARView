import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import AppKit
import SwiftUI

// Clause 9.11: a window that comes to the front with a sheet on it becomes frontModel. Two kinds of test:
// - `frontWithRealWindows...` hosts two real windows made with `makeWindowView` and lets one come back to the front
//   with a sheet attached, never calling `activate(_:)` for the switch under test. It is the regression test of the
//   window's own side (the fault of CV-22), and needs a display.
// - The other contract tests call `activate(_:)` for a model with a sheet up and so cover the set's side only: a
//   window that never told the set would pass them.

private let projectRoot = url("/tmp/P")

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

/// A set whose models read an up-to-date tasks list of `/tmp/P` and whose clear runner allows no folder, so a click on
/// Refresh asks the question of 16.10.
private func projectSet() -> WindowsHarness {
    let w = WindowsHarness()
    w.makeHarness = { FullHarness(evidence: TaskSample.reader(TaskSample.list(TaskSample.actionList.tasks)), clear: FakeClear()) }
    w.prepare = { $0.stage(folder: projectRoot, files: TaskSample.files) }
    return w
}

/// Raises the question of 16.10 in `model`'s window, which holds /tmp/P.
private func raiseQuestion(in model: any ViewerModeling, of w: WindowsHarness) async -> Bool {
    await model.open([projectRoot]).value
    guard let h = w.harness(model) else { return false }
    guard await h.chooseTasks(clause: "9.11") else { return false }
    model.refreshTasks()
    return await waitUntil(clause: "9.11", "the question of 16.10 was asked; it is \(describe(model.clearPermissionQuestion as Any))") { model.clearPermissionQuestion != nil }
}

/// A viewer window hosted in a real NSWindow, showing the view `makeWindowView` makes.
private func hostWindow(_ windows: any ViewerWindowsModeling, title: String) -> NSWindow {
    let view = ViewerWindowUnit.makeWindowView(windows: windows, documentView: { _ in AnyView(EmptyView()) }, toolbarItems: AnyView(EmptyView()))
    let window = NSWindow(contentRect: NSRect(x: 40, y: 40, width: 640, height: 480), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
    window.title = title
    window.isReleasedWhenClosed = false
    window.contentViewController = NSHostingController(rootView: view)
    return window
}

// clear-clause: viewer-window#9.11
// clear-needs: display
@Test("viewer-window#9.11: Must: a real window that comes back to the front with a sheet attached, without becoming the key window, makes its model frontModel while the sheet is up",
      .enabled(if: AuditEnvironment.provides("display")))
func frontWithRealWindows() async {
    _ = NSApplication.shared
    let oldPolicy = NSApp.activationPolicy()
    if oldPolicy != .regular { NSApp.setActivationPolicy(.regular) }
    let w = WindowsHarness()
    let windowB = hostWindow(w.windows, title: "audit B")
    // Window A is made only once B has been shown and its model exists, so models[0] is certainly B's.
    var windowA: NSWindow?
    let sheet = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 240, height: 120), styleMask: [.titled], backing: .buffered, defer: false)
    sheet.isReleasedWhenClosed = false
    var sheetAttached = false
    defer {
        if sheetAttached { windowA?.endSheet(sheet) }
        sheet.close()
        windowA?.close()
        windowB.close()
        if oldPolicy != .regular { NSApp.setActivationPolicy(oldPolicy) }
    }
    /// Polls without recording anything: for waits whose time-out is an expected path.
    func poll(_ seconds: Double, _ condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline, !condition() { try? await Task.sleep(for: .milliseconds(5)) }
        return condition()
    }
    windowB.makeKeyAndOrderFront(nil)
    guard await waitUntil(clause: "9.11", "window B's view made a model; the set holds \(w.windows.models.count)", { w.windows.models.count >= 1 }) else { return }
    let modelB = w.windows.models[0]
    let windowAShown = hostWindow(w.windows, title: "audit A")
    windowA = windowAShown
    windowAShown.makeKeyAndOrderFront(nil)
    guard await waitUntil(clause: "9.11", "window A's view made a model; the set holds \(w.windows.models.count)", { w.windows.models.count >= 2 }) else { return }
    let modelA = w.windows.models[1]
    #expect(w.windows.models.count == 2, "instrument fault: expected two models for two windows, got \(w.windows.models.count)")
    // Setup: the sheet goes on window A, and window B is put in front, by `activate` since this process may not be
    // the active app and no window may then become key. Only A's return below is the switch under test.
    sheetAttached = true
    Task { @MainActor in await windowAShown.beginSheet(sheet) }
    guard await poll(2, { windowAShown.attachedSheet === sheet }) else {
        Issue.record("instrument fault: expected the sheet attached to window A, got \(String(describing: windowAShown.attachedSheet))")
        return
    }
    windowB.makeKeyAndOrderFront(nil)
    w.windows.activate(modelB)
    guard same(w.windows.frontModel, modelB) else {
        Issue.record("instrument fault: expected frontModel to be window B's model before A comes back, got \(name(w.windows.frontModel, w))")
        return
    }
    // The switch under test: A comes back to the front. It has a sheet, so the sheet takes the key and A becomes the
    // main window. A process that isn't the active app gets no such change from AppKit, so then AppKit's own
    // announcement that A became the main window is posted instead (a stand-in, said in the messages below).
    windowAShown.makeKeyAndOrderFront(nil)
    var standIn = false
    if !(await poll(1, { windowAShown.isMainWindow })) {
        standIn = true
        NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: windowAShown)
    }
    // Instrument checks: the situation of the clause is the one that holds.
    #expect(windowAShown.attachedSheet === sheet, "instrument fault: expected the sheet attached to window A, got \(String(describing: windowAShown.attachedSheet))")
    #expect(!windowAShown.isKeyWindow, "instrument fault: expected window A not to be the key window while its sheet is up, but it is")
    // The judgement, polled: window A's model is in front while the sheet is still up.
    let got = await poll(3) { same(w.windows.frontModel, modelA) }
    #expect(got, "clause 9.11: expected frontModel to be window A's model (model #1) while its sheet is up (didBecomeMain posted as a stand-in: \(standIn)), got \(name(w.windows.frontModel, w))")
    #expect(windowAShown.attachedSheet === sheet, "clause 9.11: expected the sheet still up when frontModel was judged, got \(String(describing: windowAShown.attachedSheet))")
}

// clear-clause: viewer-window#9.11, viewer-window#9.4
// clear-needs: display
@Test("viewer-window#9.11: Must: each viewer window tells the set only about itself: a window with no viewer view coming to the front changes nothing, and A's and B's returns, alternated, put each one's own model in front",
      .enabled(if: AuditEnvironment.provides("display")))
func frontOnlyOwnWindowCounts() async {
    _ = NSApplication.shared
    let oldPolicy = NSApp.activationPolicy()
    if oldPolicy != .regular { NSApp.setActivationPolicy(.regular) }
    let w = WindowsHarness()
    let windowB = hostWindow(w.windows, title: "audit B")
    var windowA: NSWindow?
    let other = NSWindow(contentRect: NSRect(x: 80, y: 80, width: 320, height: 200), styleMask: [.titled, .closable], backing: .buffered, defer: false)
    other.isReleasedWhenClosed = false
    other.contentView = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 200))
    let sheet = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 240, height: 120), styleMask: [.titled], backing: .buffered, defer: false)
    sheet.isReleasedWhenClosed = false
    var sheetAttached = false
    defer {
        if sheetAttached { windowA?.endSheet(sheet) }
        sheet.close()
        other.close()
        windowA?.close()
        windowB.close()
        if oldPolicy != .regular { NSApp.setActivationPolicy(oldPolicy) }
    }
    func poll(_ seconds: Double, _ condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline, !condition() { try? await Task.sleep(for: .milliseconds(5)) }
        return condition()
    }
    /// Gives the set time to react to what was just posted, then says whether `frontModel` is `model`.
    func settledFront(is model: any ViewerModeling) async -> Bool {
        try? await Task.sleep(for: .milliseconds(200))
        return same(w.windows.frontModel, model)
    }
    windowB.makeKeyAndOrderFront(nil)
    guard await waitUntil(clause: "9.11", "window B's view made a model; the set holds \(w.windows.models.count)", { w.windows.models.count >= 1 }) else { return }
    let modelB = w.windows.models[0]
    let windowAShown = hostWindow(w.windows, title: "audit A")
    windowA = windowAShown
    windowAShown.makeKeyAndOrderFront(nil)
    guard await waitUntil(clause: "9.11", "window A's view made a model; the set holds \(w.windows.models.count)", { w.windows.models.count >= 2 }) else { return }
    let modelA = w.windows.models[1]
    sheetAttached = true
    Task { @MainActor in await windowAShown.beginSheet(sheet) }
    guard await poll(2, { windowAShown.attachedSheet === sheet }) else {
        Issue.record("instrument fault: expected the sheet attached to window A, got \(String(describing: windowAShown.attachedSheet))")
        return
    }
    // Setup only: B in front. Every step under test below is a window's own announcement, posted as AppKit does
    // for a window that became the main window (this process may not be the active app).
    w.windows.activate(modelB)
    guard same(w.windows.frontModel, modelB) else {
        Issue.record("instrument fault: expected frontModel to be window B's model, got \(name(w.windows.frontModel, w))")
        return
    }
    other.orderFront(nil)
    for round in 1...3 {
        // (a) A window without a viewer view comes to the front: nothing changes.
        NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: other)
        #expect(await settledFront(is: modelB), "clause 9.11: round \(round) (a): expected frontModel to stay window B's model when a window with no viewer view came to the front, got \(name(w.windows.frontModel, w))")
        // (c) A, with its sheet up, comes to the front: A's model.
        NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: windowAShown)
        let gotA = await poll(3) { same(w.windows.frontModel, modelA) }
        #expect(gotA, "clause 9.11: round \(round) (c): expected frontModel to be window A's model (model #1) while its sheet is up, got \(name(w.windows.frontModel, w))")
        // (a) again, with A in front: still A's.
        NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: other)
        #expect(await settledFront(is: modelA), "clause 9.11: round \(round) (a): expected frontModel to stay window A's model when a window with no viewer view came to the front, got \(name(w.windows.frontModel, w))")
        // (b) B comes back while A's sheet is still up: B's model, not A's.
        NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: windowB)
        let gotB = await poll(3) { same(w.windows.frontModel, modelB) }
        #expect(gotB, "clause 9.11: round \(round) (b): expected frontModel to be window B's model (model #0) when B came back, got \(name(w.windows.frontModel, w))")
        #expect(await settledFront(is: modelB), "clause 9.11: round \(round) (b): expected frontModel to stay window B's model, not A's, got \(name(w.windows.frontModel, w))")
        #expect(windowAShown.attachedSheet === sheet, "instrument fault: round \(round): expected A's sheet still up, got \(String(describing: windowAShown.attachedSheet))")
    }
}

// clear-clause: viewer-window#9.11
@Test("viewer-window#9.11: Must: a window showing the open panel that comes to the front becomes frontModel while the panel is up")
func frontWithOpenPanel() {
    let w = WindowsHarness()
    w.windows.appDidFinishLaunching()
    let first = w.windows.modelForNewWindow()
    let second = w.windows.modelForNewWindow()
    first.isOpenPanelShown = false
    second.isOpenPanelShown = true
    w.windows.activate(first)
    w.windows.activate(second)
    #expect(second.isOpenPanelShown, "instrument fault: expected the second window's panel still up, got false")
    #expect(same(w.windows.frontModel, second), "clause 9.11: expected frontModel to be model #1, which shows the open panel, got \(name(w.windows.frontModel, w))")
    w.windows.activate(first)
    #expect(same(w.windows.frontModel, first), "clause 9.11: expected frontModel to be model #0 when the window without a sheet comes to the front, got \(name(w.windows.frontModel, w))")
}

// clear-clause: viewer-window#9.11
@Test("viewer-window#9.11: Must: a window with an alert up that comes to the front becomes frontModel while the alert is up")
func frontWithAlert() {
    let w = WindowsHarness()
    let first = w.windows.modelForNewWindow()
    let second = w.windows.modelForNewWindow()
    let message = ViewerMessage(title: "Couldn't open it", text: "The folder is gone.", offersOpenButton: false)
    first.alert = message
    w.windows.activate(second)
    w.windows.activate(first)
    #expect(first.alert == message, "instrument fault: expected the first window's alert still up, got \(String(describing: first.alert))")
    #expect(same(w.windows.frontModel, first), "clause 9.11: expected frontModel to be model #0, which shows an alert, got \(name(w.windows.frontModel, w))")
}

// clear-clause: viewer-window#9.11
@Test("viewer-window#9.11: Must: a window with the question of 16.10 up that comes to the front becomes frontModel while the question is up")
func frontWithQuestion() async {
    let w = projectSet()
    let first = w.windows.modelForNewWindow()
    let second = w.windows.modelForNewWindow()
    #expect(await raiseQuestion(in: first, of: w), "instrument fault: the question of 16.10 never came up in model #0")
    w.windows.activate(second)
    w.windows.activate(first)
    #expect(first.clearPermissionQuestion != nil, "instrument fault: expected the question still up, got nil")
    #expect(same(w.windows.frontModel, first), "clause 9.11: expected frontModel to be model #0, which shows the question of 16.10, got \(name(w.windows.frontModel, w))")
}

// clear-clause: viewer-window#9.11
@Test("viewer-window#9.11: Must not: coming to the front with a sheet up doesn't wait for the sheet to close, and doesn't close it")
func frontDoesNotWaitForSheet() {
    let w = WindowsHarness()
    let first = w.windows.modelForNewWindow()
    let second = w.windows.modelForNewWindow()
    let message = ViewerMessage(title: "Couldn't open it", text: "The folder is gone.", offersOpenButton: false)
    first.isOpenPanelShown = true
    first.alert = message
    w.windows.activate(second)
    w.windows.activate(first)
    // Nothing closed either sheet, and the model is in front now, not once they close.
    #expect(first.isOpenPanelShown, "clause 9.11: expected the open panel still up, got closed")
    #expect(first.alert == message, "clause 9.11: expected the alert still up, got \(String(describing: first.alert))")
    #expect(same(w.windows.frontModel, first), "clause 9.11: expected frontModel to be model #0 while both sheets are up, got \(name(w.windows.frontModel, w))")
    // Each sheet closing afterwards changes nothing about who is in front.
    first.alert = nil
    first.isOpenPanelShown = false
    #expect(same(w.windows.frontModel, first), "clause 9.11: expected frontModel to stay model #0 after the sheets closed, got \(name(w.windows.frontModel, w))")
}

// clear-clause: viewer-window#9.11
@Test("viewer-window#9.11: Example: with a CLEAR project in one window and a new window showing the open panel, switching between them keeps frontModel on the window clicked, panel up")
func exampleOpenPanelSwitching() async {
    let w = projectSet()
    let project = w.windows.modelForNewWindow()
    await project.open([projectRoot]).value
    w.windows.appDidFinishLaunching()
    let fresh = w.windows.modelForNewWindow()
    #expect(fresh.isOpenPanelShown, "instrument fault: expected the new window to show the open panel (9.2), got false")
    w.windows.activate(project)
    w.windows.activate(fresh)
    #expect(fresh.isOpenPanelShown, "instrument fault: expected the panel still up, got false")
    #expect(same(w.windows.frontModel, fresh), "clause 9.11: expected frontModel to be the new window's model (model #1) with its panel up, got \(name(w.windows.frontModel, w))")
    #expect(!(w.windows.frontModel?.isCLEARProject ?? true), "clause 9.11: expected the front model to show no CLEAR project, got one")
}

// clear-clause: viewer-window#9.11
// clear-needs: app
@Test("viewer-window#9.11: Example: in the running app, the open panel's window and the project's window, switched, take CLEAR Command Help in and out of the Help menu while the panel is up",
      .disabled("NOT RUN: needs app: open the CLEARView repository (or any folder holding clear/rules.md) in one window; File ▸ New Window (⌘N), so a new window shows the open panel, and leave the panel up. Click the project's window, then open the Help menu: CLEAR Command Help is between What is CLEAR? and Version History. Click the new window (its sheet is up, so it is easy to miss that it came to the front) and open the Help menu: CLEAR Command Help is gone, while the panel is still up. Click the project's window again: it is back. Do it twice, the second time in the other order (the new window first)"))
func exampleOpenPanelInRunningApp() {}

// clear-clause: viewer-window#9.11
// clear-needs: app
@Test("viewer-window#9.11: Example: in the running app, with the question of 16.10 up in the project's window, clicking the new window and then the project's window puts CLEAR Command Help back in the Help menu",
      .disabled("NOT RUN: needs app: with the two windows of the previous check, cancel the new window's panel, then in the project's window choose Tasks in the sidebar and click Refresh with the project not allowed: the sheet \"Run this project's clear command?\" comes up and stays up. Click the new (empty) window and open the Help menu: CLEAR Command Help is gone. Click the project's window, the question still up, and open the Help menu: CLEAR Command Help is back, with the sheet still up. Then press Cancel"))
func exampleQuestionInRunningApp() {}

// clear-clause: viewer-window#9.11
// clear-needs: app
@Test("viewer-window#9.11: Must: in the running app, every menu command that acts on the front window follows the window that came to the front with a sheet up",
      .disabled("NOT RUN: needs app: with a project's window and a new window showing the open panel, click the project's window and choose File ▸ New Tab (⌘T): the tab is added in the project's window, not in the other; click the new window (panel up) and choose Edit ▸ Find…: it acts on the new window only, not the project's"))
func menuCommandsFollowSheetWindowInRunningApp() {}

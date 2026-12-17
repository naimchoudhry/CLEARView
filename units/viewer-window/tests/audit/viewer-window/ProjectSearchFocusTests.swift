import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import AppKit
import SwiftUI

// Clause 12.16: Find in Project… chosen while the sidebar is hidden gives the project search field keyboard focus once
// the sidebar shows it.
// The contract has no sidebar visibility, so the running tests hide the sidebar through AppKit: they look for the
// NSSplitView the window view hosts, and its NSSplitViewController, and toggle the sidebar item. If neither is found
// the test says so as an instrument fault and judges nothing. No test relies on the window being the key window
// (a test process is not the active app): the first responder is read from the window itself.

private let projectRoot = url("/tmp/P")

/// Polls without recording anything: for conditions that are probed, whose time-out is an expected path.
private func poll(_ seconds: Double, _ condition: () -> Bool) async -> Bool {
    let deadline = Date().addingTimeInterval(seconds)
    while Date() < deadline, !condition() { try? await Task.sleep(for: .milliseconds(10)) }
    return condition()
}

private func allViews(_ root: NSView) -> [NSView] { [root] + root.subviews.flatMap(allViews) }

private func splitView(of window: NSWindow) -> NSSplitView? {
    guard let content = window.contentView else { return nil }
    return allViews(content).compactMap { $0 as? NSSplitView }.first { $0.arrangedSubviews.count >= 2 }
}

private func splitController(of window: NSWindow) -> NSSplitViewController? {
    func search(_ c: NSViewController) -> NSSplitViewController? {
        if let s = c as? NSSplitViewController { return s }
        for child in c.children { if let found = search(child) { return found } }
        return nil
    }
    if let root = window.contentViewController, let found = search(root) { return found }
    return splitView(of: window).flatMap { $0.delegate as? NSSplitViewController }
}

/// Whether the sidebar (the split view's first pane) is on screen with room: nil when no split view is found.
private func sidebarShown(in window: NSWindow) -> Bool? {
    guard let split = splitView(of: window), let pane = split.arrangedSubviews.first else { return nil }
    if let controller = splitController(of: window), let item = controller.splitViewItems.first, item.isCollapsed { return false }
    return !split.isSubviewCollapsed(pane) && !pane.isHidden && pane.frame.width > 1
}

/// Toggles the sidebar through the split view controller, else through the responder chain. Returns how, or nil.
private func toggleSidebar(in window: NSWindow) -> String? {
    if let controller = splitController(of: window) {
        controller.toggleSidebar(nil)
        return "NSSplitViewController.toggleSidebar"
    }
    if let content = window.contentView, content.tryToPerform(#selector(NSSplitViewController.toggleSidebar(_:)), with: nil) {
        return "toggleSidebar: through the responder chain"
    }
    return nil
}

/// The sidebar's project search field editor, when it is the window's first responder: the field editor's text field
/// has to be inside the sidebar's pane.
private func projectFieldEditor(in window: NSWindow) -> NSTextView? {
    guard let editor = window.firstResponder as? NSTextView, editor.isFieldEditor,
          let field = editor.delegate as? NSView, let split = splitView(of: window), let pane = split.arrangedSubviews.first,
          field.isDescendant(of: pane) else { return nil }
    return editor
}

/// Hosts the real window view, and for each of `rounds` rounds: hides the sidebar if `hide` (waiting for it to be
/// hidden first when `settle`), asks for Find in Project and judges the focus and the typing. `clause` names the clause
/// judged ("12.16" with a hidden sidebar, "12.2" with it shown throughout).
private func focusAfterFindInProject(start: ViewerSidebarMode, hide: Bool = true, settle: Bool = true, rounds: Int = 1, clause: String = "12.16") async {
    _ = NSApplication.shared
    let oldPolicy = NSApp.activationPolicy()
    if oldPolicy != .regular { NSApp.setActivationPolicy(.regular) }
    let w = WindowsHarness()
    w.prepare = { $0.stage(folder: projectRoot, files: ["a.md", "docs/b.md"]) }
    let view = ViewerWindowUnit.makeWindowView(windows: w.windows, documentView: { _ in AnyView(EmptyView()) }, toolbarItems: AnyView(EmptyView()))
    let window = NSWindow(contentRect: NSRect(x: 40, y: 40, width: 900, height: 600), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentViewController = NSHostingController(rootView: view)
    defer {
        window.close()
        if oldPolicy != .regular { NSApp.setActivationPolicy(oldPolicy) }
    }
    window.makeKeyAndOrderFront(nil)
    guard await waitUntil(clause: clause, "the window's view made a model; the set holds \(w.windows.models.count)", { w.windows.models.count >= 1 }) else { return }
    let model = w.windows.models[0]
    await model.open([projectRoot]).value
    model.sidebarMode = start
    // Instrument: the sidebar is a split view's first pane and is shown to begin with.
    guard await poll(5, { sidebarShown(in: window) == true }) else {
        Issue.record("instrument fault: expected the window to host a split view with its sidebar shown, got \(describe(sidebarShown(in: window))); nothing judged")
        return
    }
    #expect(model.sidebarMode == start, "instrument fault: expected the sidebar on \(start), got \(model.sidebarMode)")
    var typed = ""
    for round in 1...rounds {
        let label = "round \(round), from \(start)\(hide ? (settle ? ", sidebar hidden" : ", sidebar being hidden") : ", sidebar shown")"
        // Instrument: the keyboard focus is somewhere else than the project search field before the request.
        if round > 1 || !hide { _ = window.makeFirstResponder(window) }
        #expect(projectFieldEditor(in: window) == nil, "instrument fault: \(label): expected the project search field not to be the first responder before Find in Project, got \(describe(window.firstResponder))")
        if hide {
            // Hide the sidebar, and prove it is hidden: otherwise the test passes for the wrong reason.
            guard let how = toggleSidebar(in: window) else {
                Issue.record("instrument fault: \(label): no NSSplitViewController or responder for toggleSidebar: was found in the window's views, so the sidebar can't be hidden through AppKit; the contract has no sidebar visibility; nothing judged")
                return
            }
            if settle {
                guard await poll(5, { sidebarShown(in: window) == false }) else {
                    Issue.record("instrument fault: \(label): expected the sidebar hidden after \(how), got shown = \(describe(sidebarShown(in: window))); nothing judged")
                    return
                }
                // Let the hide settle before the request, as a person's second keystroke comes later than the toolbar click.
                try? await Task.sleep(for: .milliseconds(300))
            }
            // Without settle the request follows the toggle at once, whatever state the hide animation is in.
        }
        // The request, through the contract, as Edit ▸ Find ▸ Find in Project… makes it.
        model.showProjectSearch()
        #expect(model.sidebarMode == .search, "clause 12.2: \(label): expected .search after Find in Project, got \(model.sidebarMode)")
        let shown = await poll(5) { sidebarShown(in: window) == true }
        #expect(shown, "clause \(clause): \(label): expected Find in Project to leave the sidebar shown, but it is not (shown = \(describe(sidebarShown(in: window))))")
        guard shown else { return }
        let focused = await poll(5) { projectFieldEditor(in: window) != nil }
        #expect(focused, "clause \(clause): \(label): expected the project search field's editor to be the window's first responder, got \(describe(window.firstResponder))")
        guard let editor = projectFieldEditor(in: window) else { return }
        // What is typed goes into the field, and so into the model's project search.
        let word = "r\(round)"
        typed += word
        editor.insertText(word, replacementRange: NSRange(location: editor.string.utf16.count, length: 0))
        let reached = await poll(5) { model.projectSearch.text == typed }
        #expect(reached, "clause \(clause): \(label): expected typing \(describe(word)) to make the project search \(describe(typed)), got \(describe(model.projectSearch.text))")
    }
}

// clear-clause: viewer-window#12.2
// clear-needs: display
@Test("viewer-window#12.2: Must: Find in Project… with the sidebar shown and on Files gives the search field the keyboard focus, and typing reaches the project search",
      .enabled(if: AuditEnvironment.provides("display")))
func psFocusShownFromFiles() async {
    await focusAfterFindInProject(start: .files, hide: false, clause: "12.2")
}

// clear-clause: viewer-window#12.2
// clear-needs: display
@Test("viewer-window#12.2: Must: Find in Project… with the sidebar shown on Search and the keyboard focus elsewhere gives the search field the keyboard focus, and typing reaches the project search",
      .enabled(if: AuditEnvironment.provides("display")))
func psFocusShownFromSearch() async {
    await focusAfterFindInProject(start: .search, hide: false, clause: "12.2")
}

// clear-clause: viewer-window#12.16
// clear-needs: display
@Test("viewer-window#12.16: Must: Find in Project… asked at once after the sidebar is toggled hidden, with no wait, ends with the sidebar shown and the search field focused",
      .enabled(if: AuditEnvironment.provides("display")))
func psFocusRequestDuringHide() async {
    await focusAfterFindInProject(start: .files, settle: false)
    await focusAfterFindInProject(start: .search, settle: false)
}

// clear-clause: viewer-window#12.16
// clear-needs: display
@Test("viewer-window#12.16: Must: hiding the sidebar and asking for Find in Project twice in a row gives the search field the keyboard focus both times",
      .enabled(if: AuditEnvironment.provides("display")))
func psFocusTwiceAfterHiding() async {
    await focusAfterFindInProject(start: .files, rounds: 2)
    await focusAfterFindInProject(start: .search, rounds: 2)
}

// clear-clause: viewer-window#12.16
// clear-needs: display
@Test("viewer-window#12.16: Must: Find in Project… chosen with the sidebar hidden from Files gives the search field the keyboard focus once the sidebar shows, and typing reaches the project search",
      .enabled(if: AuditEnvironment.provides("display")))
func psFocusAfterHiddenFromFiles() async {
    await focusAfterFindInProject(start: .files)
}

// clear-clause: viewer-window#12.16
// clear-needs: display
@Test("viewer-window#12.16: Must: Find in Project… chosen with the sidebar hidden while on Search gives the search field the keyboard focus once the sidebar shows, and typing reaches the project search",
      .enabled(if: AuditEnvironment.provides("display")))
func psFocusAfterHiddenFromSearch() async {
    await focusAfterFindInProject(start: .search)
}

// clear-clause: viewer-window#12.2
@Test("viewer-window#12.2: Must: each request for Find in Project asks for the field's focus again, also when the sidebar is already on Search and the earlier request was carried out")
func psFocusRequestRepeats() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    h.model.showProjectSearch()
    #expect(h.model.focusedField == .project, "clause 12.2: expected focusedField .project after the first request, got \(describe(h.model.focusedField))")
    // The window carries the request out and sets it back to nil (contract: focusedField).
    h.model.focusedField = nil
    h.model.showProjectSearch()
    #expect(h.model.sidebarMode == .search, "clause 12.2: expected .search after the second request, got \(h.model.sidebarMode)")
    #expect(h.model.focusedField == .project, "clause 12.2: expected focusedField .project again after a second request from Search, got \(describe(h.model.focusedField))")
    // From Files again.
    h.model.focusedField = nil
    h.model.sidebarMode = .files
    h.model.showProjectSearch()
    #expect(h.model.focusedField == .project, "clause 12.2: expected focusedField .project after a request from Files, got \(describe(h.model.focusedField))")
}

// clear-clause: viewer-window#12.16
// clear-needs: app
@Test("viewer-window#12.16: Example: in the running app, with the sidebar on Files and hidden by the toolbar's button, ⇧⌘F and then typing \"abc\" shows the Search section with \"abc\" in its field",
      .disabled("NOT RUN: needs app: open a folder, leave the sidebar on Files and click the toolbar's sidebar button so the sidebar is hidden. Without clicking anything else, press ⇧⌘F (or choose Edit ▸ Find ▸ Find in Project…) and type abc: the sidebar comes back showing the Search section, with a blinking cursor in its field, and abc is in the field, not nowhere; the project's search results start appearing for abc"))
func psFocusExampleFromFilesInRunningApp() {}

// clear-clause: viewer-window#12.16
// clear-needs: app
@Test("viewer-window#12.16: Example: in the running app, with the sidebar on Search and hidden by the toolbar's button, ⇧⌘F and then typing \"abc\" shows the Search section with \"abc\" in its field",
      .disabled("NOT RUN: needs app: open a folder, choose Search in the sidebar's top control and click the toolbar's sidebar button so the sidebar is hidden. Without clicking anything else, press ⇧⌘F and type abc: the sidebar comes back showing the Search section, with a blinking cursor in its field, and abc is in the field, not nowhere"))
func psFocusExampleFromSearchInRunningApp() {}

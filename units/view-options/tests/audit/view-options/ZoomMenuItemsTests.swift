import Testing
import AppKit
import SwiftUI
import ViewOptionsContract
import ViewOptions

// The View menu's zoom items as the entry point makes them (`makeZoomMenuItems`), hosted in a window and read
// as a key press arrives. What this can't see (the menu bar itself, the shortcut shown beside the item, the Dark
// Mode submenu) stays a hand check.

/// A window holding `view`, laid out, not shown.
private func host(_ view: AnyView) -> (NSWindow, NSHostingView<AnyView>) {
    let hosting = NSHostingView(rootView: view)
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = hosting
    hosting.frame = NSRect(x: 0, y: 0, width: 400, height: 300)
    _ = NSApplication.shared
    window.orderFrontRegardless()
    window.makeKey()
    hosting.layoutSubtreeIfNeeded()
    return (window, hosting)
}

/// Delivers `event` the way a key press reaches a running app: through the application's own event dispatch.
private func deliver(_ event: NSEvent) {
    NSApplication.shared.sendEvent(event)
}

/// A ⌘ key-down for `characters`.
private func commandKey(_ characters: String, shift: Bool, keyCode: UInt16, window: NSWindow) -> NSEvent {
    var flags: NSEvent.ModifierFlags = [.command]
    if shift { flags.insert(.shift) }
    return NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                            windowNumber: window.windowNumber, context: nil, characters: characters,
                            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: keyCode)!
}

// clear-clause: view-options#2.5
// clear-needs: app
@Test("view-options#2.5: Must the zoom menu items are Zoom In, Zoom Out, Actual Size in that order, one Zoom In only, always enabled, each doing its command",
      .disabled("NOT RUN: needs app (contract gap: a hosted button can't be read through accessibility in the evidence runner, so the order of the menu items made by makeZoomMenuItems can't be read through the contract): open View; the first three items are Zoom In, Zoom Out, Actual Size in that order with one Zoom In only, all enabled, also at 300% and at 70% (where choosing the command leaves the zoom), each changing the zoom as named"))
func zoomMenuItemsOrderInRunningApp() {}

// clear-clause: view-options#2.5
// clear-needs: display
@Test("view-options#2.5: Must Zoom In answers both ⌘= and ⌘+, Zoom Out ⌘-, Actual Size ⌘0",
      .enabled(if: AuditEnvironment.provides("display")))
func zoomMenuItemsKeyEquivalents() async throws {
    // Instrument check: a reference button with a known shortcut must answer a synthesized ⌘= delivered the same way.
    var referenceHits = 0
    let reference = AnyView(Button("Reference") { referenceHits += 1 }.keyboardShortcut("=", modifiers: .command))
    let (refWindow, refHosting) = host(reference)
    defer { refWindow.orderOut(nil) }
    refHosting.layoutSubtreeIfNeeded()
    try await Task.sleep(for: .milliseconds(200))
    deliver(commandKey("=", shift: false, keyCode: 24, window: refWindow))
    try await Task.sleep(for: .milliseconds(100))
    guard referenceHits == 1 else {
        Issue.record("instrument fault, clause 2.5: a reference button with ⌘= did not answer a synthesized ⌘= through the application's event dispatch (hits \(referenceHits)); the shortcut checks are not trustworthy here, leave them to the hand check")
        return
    }

    let s = DefaultsSuite(); defer { s.remove() }
    let zoom = makeZoom(s, stored: 1.0)
    let (window, hosting) = host(ViewOptionsUnit.makeZoomMenuItems(zoom: zoom))
    defer { window.orderOut(nil) }
    hosting.layoutSubtreeIfNeeded()
    try await Task.sleep(for: .milliseconds(200))
    func send(_ chars: String, shift: Bool, keyCode: UInt16) {
        deliver(commandKey(chars, shift: shift, keyCode: keyCode, window: window))
    }
    send("=", shift: false, keyCode: 24)
    #expect(near(zoom.zoom, 1.1), "clause 2.5: ⌘= at 1.0 expected 1.1, got \(zoom.zoom)")
    zoom.setZoom(1.0)
    send("+", shift: true, keyCode: 24)
    #expect(near(zoom.zoom, 1.1), "clause 2.5: ⌘+ at 1.0 expected 1.1, got \(zoom.zoom)")
    send("-", shift: false, keyCode: 27)
    #expect(near(zoom.zoom, 1.0), "clause 2.5: ⌘- at 1.1 expected 1.0, got \(zoom.zoom)")
    zoom.setZoom(2.0)
    send("0", shift: false, keyCode: 29)
    #expect(near(zoom.zoom, 1.0), "clause 2.5: ⌘0 at 2.0 expected 1.0, got \(zoom.zoom)")
    zoom.setZoom(3.0)
    send("=", shift: false, keyCode: 24)
    #expect(near(zoom.zoom, 3.0), "clause 2.5: ⌘= at 300% expected to leave 3.0, got \(zoom.zoom)")
}

// clear-clause: view-options#2.5, view-options#4.5
// clear-needs: app
@Test("view-options#2.5: the menu bar shows only ⌘+ beside Zoom In, and View > Dark Mode is a submenu with the check beside the current choice",
      .disabled("NOT RUN: needs app (contract gap: the entry point's menu views are SwiftUI views, and the shortcut shown beside an item and the submenu's items can't be read from them): open View; Zoom In shows ⌘+ and there is no second Zoom In item; View > Dark Mode lists On, System Default, Off in that order with a check beside the current one"))
func menuBarDisplayInRunningApp() {}

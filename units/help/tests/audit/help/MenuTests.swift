import Foundation
import AppKit
import SwiftUI
import Testing
import HelpContract
import Help

// help#1: the Help menu.

// clear-clause: help#1.5
@Test("help#1.5: Example: the six menu titles in order")
func menuTitlesInOrder() {
    let titles = HelpMenuItem.allCases.map(\.title)
    let expected = ["CLEARView Guide", "Markdown Syntax Reference", "Keyboard Shortcuts", "What is CLEAR?", "CLEAR Command Help", "Version History"]
    #expect(titles == expected, "clause 1.5: expected \(expected), got \(titles)")
}

// clear-clause: help#1.5
@Test("help#1.5: Must not: the standard CLEARView Help item is not kept")
func menuHasNoStandardHelpItem() {
    let titles = HelpMenuItem.allCases.map(\.title)
    #expect(!titles.contains("CLEARView Help"), "clause 1.5: expected no \"CLEARView Help\" item, got \(titles)")
    #expect(HelpMenuItem.allCases.count == 6, "clause 1.5: expected 6 items, got \(HelpMenuItem.allCases.count)")
}

// clear-clause: help#1.5
@Test("help#1.5: Example: CLEAR Command Help opens no guide section and the window clear-command; Version History the window version-history; the guide items no window")
func menuWindowIDs() {
    func text(_ value: String?) -> String { value.map { "\"\($0)\"" } ?? "nil" }
    #expect(HelpMenuItem.clearCommand.sectionID == nil, "clause 1.5: expected .clearCommand.sectionID nil, got \(text(HelpMenuItem.clearCommand.sectionID))")
    #expect(HelpMenuItem.clearCommand.windowID == "clear-command", "clause 1.5: expected .clearCommand.windowID \"clear-command\", got \(text(HelpMenuItem.clearCommand.windowID))")
    #expect(HelpMenuItem.versionHistory.windowID == "version-history", "clause 1.5: expected .versionHistory.windowID \"version-history\", got \(text(HelpMenuItem.versionHistory.windowID))")
    for item in [HelpMenuItem.guide, .syntaxReference, .keyboardShortcuts, .whatIsCLEAR] {
        #expect(item.windowID == nil, "clause 1.5: expected \(item).windowID nil, got \(text(item.windowID))")
    }
}

// clear-clause: help#1.5
// clear-needs: app
@Test("help#1.5: Must: the Help menu holds the items in order with one divider and none of them has a keyboard shortcut",
      .disabled("NOT RUN: needs app: the contract has no shortcut to read, so a person checks the built app. Open a folder holding clear/rules.md (such as the CLEARView repository), open the Help menu: CLEARView Guide, Markdown Syntax Reference, Keyboard Shortcuts, a divider, What is CLEAR?, CLEAR Command Help, Version History, with the one divider between Keyboard Shortcuts and What is CLEAR? (none above CLEARView Guide, none between What is CLEAR? and CLEAR Command Help, or CLEAR Command Help and Version History), and no shortcut text at the right of any item"))
func menuHasNoShortcutsInRunningApp() {}

// clear-clause: help#1.5
// clear-needs: app
@Test("help#1.5: Must not: no item of the Help menu shows ⌘?, and the standard CLEARView Help item is gone, also after the menu was opened once",
      .disabled("NOT RUN: needs app: open the Help menu, close it with Escape, open it again: no item shows ⌘? or any shortcut and there is no CLEARView Help item; press ⌘? (Shift-Command-/) with the menu closed: CLEARView doesn't open its guide window for it (macOS may open the Help menu itself, which is fine)"))
func menuNoCommandQuestionMarkInRunningApp() {}

// clear-clause: help#1.5
// clear-needs: app
@Test("help#1.5: Example: in the running app, with a CLEAR project in front, the Help menu shows these six items with no shortcut, the first time it is opened and the second",
      .disabled("NOT RUN: needs app: open the CLEARView repository (or any folder holding clear/rules.md) so its window is in front; open the Help menu and read its six items (CLEARView Guide, Markdown Syntax Reference, Keyboard Shortcuts, What is CLEAR?, CLEAR Command Help, Version History) with no shortcut beside any of them; close the menu and open it a second time: the same six items, still with no shortcut"))
func menuSixItemsTwiceInRunningApp() {}

/// Counts how often a reference button was pressed.
private final class PressCount { var value = 0 }

/// A key-down event for the key with `keyCode` giving `characters`, with `flags`, as if typed in `window`.
private func keyPress(_ characters: String, ignoring: String, keyCode: UInt16, flags: NSEvent.ModifierFlags, window: NSWindow) -> NSEvent? {
    NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                     windowNumber: window.windowNumber, context: nil, characters: characters, charactersIgnoringModifiers: ignoring,
                     isARepeat: false, keyCode: keyCode)
}

/// Hosts `view` in a window brought to the front.
private func hostInWindow(_ view: AnyView) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(x: 60, y: 60, width: 320, height: 240), styleMask: [.titled, .closable], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentViewController = NSHostingController(rootView: view)
    window.makeKeyAndOrderFront(nil)
    return window
}

// clear-clause: help#1.5
// clear-needs: display
@Test("help#1.5: Must not: with the Help menu's items hosted, a synthesized ⌘? and ⌘/ press none of them, open no window and leave the guide's selection as it was",
      .enabled(if: AuditEnvironment.provides("display")))
func helpItemsAnswerNoShortcut() async {
    _ = NSApplication.shared
    func settle() async { try? await Task.sleep(for: .milliseconds(300)) }
    func send(_ window: NSWindow) async {
        // ⌘? is Shift-Command-/ (key code 44), ⌘/ is Command-/.
        for event in [keyPress("/", ignoring: "?", keyCode: 44, flags: [.command, .shift], window: window),
                      keyPress("/", ignoring: "/", keyCode: 44, flags: [.command], window: window)] {
            if let event { NSApp.sendEvent(event) }
            await settle()
        }
    }
    // The references: a button with .keyboardShortcut("?") and one with Shift-Command-/ must each answer the same press
    // (characters "/", characters ignoring modifiers "?", as the system makes it), or the instrument can't tell. Each is
    // hosted in a window of its own, given time to register its shortcut, pressed, judged and closed before the next.
    let pressedQuestion = PressCount(), pressedShifted = PressCount()
    let references: [(name: String, count: PressCount, view: AnyView)] = [
        (".keyboardShortcut(\"?\")", pressedQuestion, AnyView(Button("Reference ?") { pressedQuestion.value += 1 }.keyboardShortcut("?"))),
        ("Shift-Command-/", pressedShifted, AnyView(Button("Reference shifted /") { pressedShifted.value += 1 }.keyboardShortcut(KeyEquivalent("/"), modifiers: [.command, .shift]))),
    ]
    for reference in references {
        let window = hostInWindow(reference.view)
        await settle()
        if let event = keyPress("/", ignoring: "?", keyCode: 44, flags: [.command, .shift], window: window) { NSApp.sendEvent(event) }
        await settle()
        window.close()
        guard reference.count.value > 0 else {
            Issue.record("instrument fault: the reference button with \(reference.name) did not answer a synthesized ⌘? (pressed \(reference.count.value) times), so a Help item's answer can't be judged here")
            return
        }
    }
    // The Help items, with CLEAR Command Help shown.
    let navigation = HelpUnit.makeGuideNavigation()
    let before = navigation.selection
    var opened: [String] = []
    let items = HelpUnit.makeHelpMenuItems(navigation: navigation, showsClearCommand: { true }, openWindow: { opened.append($0) })
    let window = hostInWindow(AnyView(VStack { items }))
    defer { window.close() }
    await settle()
    await send(window)
    #expect(opened.isEmpty, "clause 1.5: expected ⌘? and ⌘/ to open no window through the Help items, got \(opened)")
    #expect(navigation.selection == before, "clause 1.5: expected the guide's selection to stay \(String(describing: before)), got \(String(describing: navigation.selection))")
}

// clear-clause: help#1.2
@Test("help#1.2: menu items map to the guide sections welcome, what-is-clear, syntax, shortcuts, and nil")
func menuSectionIDs() {
    #expect(HelpMenuItem.syntaxReference.sectionID == "syntax", "clause 1.2: expected \"syntax\", got \(String(describing: HelpMenuItem.syntaxReference.sectionID))")
    #expect(HelpMenuItem.keyboardShortcuts.sectionID == "shortcuts", "clause 1.2: expected \"shortcuts\", got \(String(describing: HelpMenuItem.keyboardShortcuts.sectionID))")
    #expect(HelpMenuItem.guide.sectionID == "welcome", "clause 1.2: expected \"welcome\", got \(String(describing: HelpMenuItem.guide.sectionID))")
    #expect(HelpMenuItem.whatIsCLEAR.sectionID == "what-is-clear", "clause 1.2: expected \"what-is-clear\", got \(String(describing: HelpMenuItem.whatIsCLEAR.sectionID))")
    #expect(GuideSectionID.whatIsCLEAR == "what-is-clear", "clause 1.2: expected GuideSectionID.whatIsCLEAR to be \"what-is-clear\", got \(GuideSectionID.whatIsCLEAR)")
    #expect(HelpMenuItem.versionHistory.sectionID == nil, "clause 1.2: expected nil, got \(String(describing: HelpMenuItem.versionHistory.sectionID))")
}

// clear-clause: help#1.2
@Test("help#1.2: every section id a menu item opens exists in the guide")
func menuSectionIDsExistInGuide() {
    for item in HelpMenuItem.allCases {
        guard let id = item.sectionID else { continue }
        #expect(HelpUnit.guideSection(id: id) != nil, "clause 1.2: expected the guide to hold section \(id) for \(item), got nil")
    }
}

// clear-clause: help#1.2
// clear-needs: app
@Test("help#1.2: choosing a guide item selects its section in the one guide window",
      .disabled("NOT RUN: needs app: with the guide open at Links, choose Keyboard Shortcuts: the same window shows Keyboard Shortcuts; choose the guide, then Markdown Syntax Reference, then What is CLEAR?, and see Welcome, then Syntax Overview, then What is CLEAR?, in that window; with the guide closed, each choice opens it"))
func menuSelectsSectionInRunningApp() {}

// clear-clause: help#1.2
// clear-needs: app
@Test("help#1.2: choosing a guide item never opens a second guide window",
      .disabled("NOT RUN: needs app: choose each of the four guide items several times, also with the guide behind other windows: still exactly one guide window (its title bar shows the section's title), brought to the front"))
func menuNoSecondGuideWindow() {}

// clear-clause: help#1.3
// clear-needs: app
@Test("help#1.3: Version History opens its window, or brings it to the front",
      .disabled("NOT RUN: needs app: choose Version History: the Version History window opens; with it open behind other windows, choose again: it comes to the front"))
func menuOpensVersionHistory() {}

// clear-clause: help#1.3
// clear-needs: app
@Test("help#1.3: choosing Version History twice shows one window",
      .disabled("NOT RUN: needs app: choose Version History twice: only one Version History window exists"))
func menuNoSecondVersionHistoryWindow() {}

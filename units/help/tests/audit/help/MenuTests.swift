import Foundation
import Testing
import HelpContract
import Help

// help#1: the Help menu.

// clear-clause: help#1.1
@Test("help#1.1: the five menu titles in order, only the guide has a key equivalent")
func menuTitlesAndKeyEquivalent() {
    let titles = HelpMenuItem.allCases.map(\.title)
    let expected = ["CLEARView Guide", "Markdown Syntax Reference", "Keyboard Shortcuts", "What is CLEAR?", "Version History"]
    #expect(titles == expected, "clause 1.1: expected \(expected), got \(titles)")
    let withKeys = HelpMenuItem.allCases.filter { $0.keyEquivalent != nil }
    #expect(withKeys == [.guide], "clause 1.1: expected only .guide to have a key equivalent, got \(withKeys)")
    #expect(HelpMenuItem.guide.keyEquivalent == "?", "clause 1.1: expected \"?\", got \(String(describing: HelpMenuItem.guide.keyEquivalent))")
}

// clear-clause: help#1.1
@Test("help#1.1: the standard CLEARView Help item is not kept")
func menuHasNoStandardHelpItem() {
    let titles = HelpMenuItem.allCases.map(\.title)
    #expect(!titles.contains("CLEARView Help"), "clause 1.1: expected no \"CLEARView Help\" item, got \(titles)")
    #expect(HelpMenuItem.allCases.count == 5, "clause 1.1: expected 5 items, got \(HelpMenuItem.allCases.count)")
}

// clear-clause: help#1.1
// clear-needs: app
@Test("help#1.1: in the running app the Help menu shows these items with a divider between Keyboard Shortcuts and What is CLEAR?, ⌘? opens the guide",
      .disabled("NOT RUN: needs app: open the Help menu: CLEARView Guide (⌘?), Markdown Syntax Reference, Keyboard Shortcuts, a divider, What is CLEAR?, Version History, with the one divider between Keyboard Shortcuts and What is CLEAR? (none above CLEARView Guide, none between What is CLEAR? and Version History), and no CLEARView Help item; press ⌘? and the guide opens"))
func menuInRunningApp() {}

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

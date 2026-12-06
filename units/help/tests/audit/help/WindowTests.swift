import Foundation
import Testing
import HelpContract
import Help

// help#2.1, #2.2, #3.1, #4.1: the windows.

// clear-clause: help#2.1
@Test("help#2.1: example: the guide's window scene id, scene title and default size")
func guideWindowConstants() {
    #expect(HelpWindows.guideWindowID == "guide", "clause 2.1: expected \"guide\", got \(HelpWindows.guideWindowID)")
    #expect(HelpWindows.guideWindowTitle == "CLEARView Guide", "clause 2.1: expected the scene title \"CLEARView Guide\", got \(HelpWindows.guideWindowTitle)")
    #expect(HelpWindows.guideDefaultWidth == 960, "clause 2.1: expected 960, got \(HelpWindows.guideDefaultWidth)")
    #expect(HelpWindows.guideDefaultHeight == 700, "clause 2.1: expected 700, got \(HelpWindows.guideDefaultHeight)")
}

// clear-clause: help#2.1
// clear-needs: app
@Test("help#2.1: the guide is one window with a sidebar of at least 200 points, ideally 240",
      .disabled("NOT RUN: needs app: open the guide: one window opening about 960 x 700, a sidebar 240 wide that cannot be dragged below 200, the selected section beside it"))
func guideWindowLayoutInRunningApp() {}

// clear-clause: help#2.2
@Test("help#2.2: every chapter and section is titled and has a symbol")
func sidebarEntriesAreTitled() {
    for chapter in HelpUnit.guideChapters {
        #expect(!chapter.title.isEmpty, "clause 2.2: expected a chapter title for \(chapter.id), got empty")
        for section in chapter.sections {
            #expect(!section.title.isEmpty, "clause 2.2: expected a title for \(section.id), got empty")
            #expect(!section.symbol.isEmpty, "clause 2.2: expected a symbol for \(section.id), got empty")
        }
    }
}

// clear-clause: help#2.2
// clear-needs: app
@Test("help#2.2: the sidebar lists chapters with their sections, symbols and titles, in order",
      .disabled("NOT RUN: needs app: open the guide: the first group is Using CLEARView, starting with Welcome and a waving hand, then Opening a Folder or File ...; the second group is Markdown Syntax"))
func sidebarInRunningApp() {}

// clear-clause: help#3.1
@Test("help#3.1: the search prompt")
func searchPrompt() {
    #expect(HelpWindows.searchPrompt == "Search the Guide", "clause 3.1: expected \"Search the Guide\", got \(HelpWindows.searchPrompt)")
}

// clear-clause: help#3.1
// clear-needs: app
@Test("help#3.1: the sidebar has a search field showing the prompt",
      .disabled("NOT RUN: needs app: open the guide: the sidebar's search field shows the prompt Search the Guide"))
func searchFieldInRunningApp() {}

// clear-clause: help#4.1
@Test("help#4.1: Version History window id, title, default and minimum size")
func versionHistoryWindowConstants() {
    #expect(HelpWindows.versionHistoryWindowID == "version-history", "clause 4.1: expected \"version-history\", got \(HelpWindows.versionHistoryWindowID)")
    #expect(HelpWindows.versionHistoryWindowTitle == "Version History", "clause 4.1: expected \"Version History\", got \(HelpWindows.versionHistoryWindowTitle)")
    #expect(HelpWindows.versionHistoryDefaultWidth == 720, "clause 4.1: expected 720, got \(HelpWindows.versionHistoryDefaultWidth)")
    #expect(HelpWindows.versionHistoryDefaultHeight == 760, "clause 4.1: expected 760, got \(HelpWindows.versionHistoryDefaultHeight)")
    #expect(HelpWindows.versionHistoryMinWidth == 480, "clause 4.1: expected 480, got \(HelpWindows.versionHistoryMinWidth)")
    #expect(HelpWindows.versionHistoryMinHeight == 400, "clause 4.1: expected 400, got \(HelpWindows.versionHistoryMinHeight)")
}

// clear-clause: help#4.1
// clear-needs: app
@Test("help#4.1: Version History is one window that cannot shrink below 480 x 400",
      .disabled("NOT RUN: needs app: open Version History: one window titled Version History, about 720 x 760; drag it smaller: it stops at 480 x 400"))
func versionHistoryWindowInRunningApp() {}

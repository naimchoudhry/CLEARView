import Foundation
import SwiftUI
import Testing
import HelpContract
import Help

// help#5.1 and #5.2: the Help menu's CLEAR Command Help item and the CLEAR Command window.

// MARK: 5.1

// clear-clause: help#5.1
// clear-needs: app
@Test("help#5.1: in the running app, CLEAR Command Help shows between What is CLEAR? and Version History only while the window in front has a CLEAR project",
      .disabled("NOT RUN: needs app: open the CLEARView repository (a folder holding clear/rules.md) and open the Help menu: CLEAR Command Help is between What is CLEAR? and Version History; choose File > New Window and, with the new empty window in front, open the Help menu: there is no CLEAR Command Help; click the repository's window, open the Guide (Help > CLEARView Guide), and with the guide in front of the repository's window open the Help menu: CLEAR Command Help is there again; open a plain folder with no clear/rules.md in the window in front: it is gone"))
func menuShowsItemOnlyForClearProject() {}

// clear-clause: help#5.1
// clear-needs: app
@Test("help#5.1: in the running app, choosing CLEAR Command Help twice shows one CLEAR Command window",
      .disabled("NOT RUN: needs app: with the CLEARView repository in front, choose Help > CLEAR Command Help: the CLEAR Command window opens; choose it again, also with the window behind others: still one CLEAR Command window, brought to the front"))
func menuOpensOneWindow() {}

// clear-clause: help#5.1
// clear-needs: app
@Test("help#5.1: must not: the item is dimmed where it is left out, or opens a second window",
      .disabled("NOT RUN: needs app: with a window in front that has no CLEAR project (a new empty window), open the Help menu: there is no CLEAR Command Help item at all, not even a dimmed one (the list reads CLEARView Guide, Markdown Syntax Reference, Keyboard Shortcuts, a divider, What is CLEAR?, Version History); with the repository in front, choose CLEAR Command Help several times: exactly one CLEAR Command window exists"))
func menuNeverDimsOrDuplicates() {}

// MARK: 5.2

// clear-clause: help#5.2
@Test("help#5.2: example: the CLEAR Command window's id, scene title, default size and minimum size")
func windowConstants() {
    #expect(HelpWindows.clearCommandWindowID == "clear-command", "clause 5.2: expected \"clear-command\", got \(HelpWindows.clearCommandWindowID)")
    #expect(HelpWindows.clearCommandWindowTitle == "CLEAR Command", "clause 5.2: expected \"CLEAR Command\", got \(HelpWindows.clearCommandWindowTitle)")
    #expect(HelpWindows.clearCommandDefaultWidth == 760, "clause 5.2: expected 760, got \(HelpWindows.clearCommandDefaultWidth)")
    #expect(HelpWindows.clearCommandDefaultHeight == 800, "clause 5.2: expected 800, got \(HelpWindows.clearCommandDefaultHeight)")
    #expect(HelpWindows.clearCommandMinWidth == 480, "clause 5.2: expected 480, got \(HelpWindows.clearCommandMinWidth)")
    #expect(HelpWindows.clearCommandMinHeight == 400, "clause 5.2: expected 400, got \(HelpWindows.clearCommandMinHeight)")
}

// clear-clause: help#5.2
// clear-needs: display
@Test("help#5.2: the CLEAR Command view shows the page for what the listing gives through the app's renderer",
      .enabled(if: AuditEnvironment.provides("display")))
func viewRendersThePage() async {
    let listings: [(String, ClearCommandListing)] = [
        ("notAllowed", ClearCommandListings.notAllowed),
        ("lists", ClearCommandListings.lists(["status", "todo", "x-own"])),
        ("noProject", ClearCommandListings.noProject),
    ]
    for (name, listing) in listings {
        let expected = HelpUnit.clearCommandMarkdown(listing)
        let recorder = RenderRecorder()
        let view = HelpUnit.makeClearCommandView(listing: { listing }, check: {}, render: recorder.render)
        let seen = await recorder.host(view) { $0 == expected }
        #expect(seen, "clause 5.2: \(name): the CLEAR Command view never passed the page to the renderer (rendered \(recorder.markdowns.map(\.count)) characters, expected \(expected.count))")
    }
}

// clear-clause: help#5.2
// clear-needs: display
@Test("help#5.2: the CLEAR Command view asks the window in front to check what the command offers, once, when it opens",
      .enabled(if: AuditEnvironment.provides("display")))
func viewChecksOnOpen() async {
    final class Count { var value = 0 }
    let count = Count()
    let recorder = RenderRecorder()
    let listing = ClearCommandListings.notAllowed
    let view = HelpUnit.makeClearCommandView(listing: { listing }, check: { count.value += 1 }, render: recorder.render)
    _ = await recorder.host(view) { _ in count.value >= 1 }
    try? await Task.sleep(for: .milliseconds(400))
    #expect(count.value == 1, "clause 5.2: expected check to be called once when the view opens, got \(count.value) calls")
}

// clear-clause: help#5.2
// clear-needs: app
@Test("help#5.2: in the running app, the window is single, titled \"CLEAR Command — <folder>\" for a CLEAR project, \"CLEAR Command\" otherwise, and opens at 760 x 800, no smaller than 480 x 400",
      .disabled("NOT RUN: needs app: with the CLEARView repository in front choose Help > CLEAR Command Help: one window titled \"CLEAR Command — CLEARView\", about 760 x 800; drag it smaller: it stops at 480 x 400; choose the item twice: still one window; bring a new empty window to the front (File > New Window): the CLEAR Command window's title becomes \"CLEAR Command\", and returns to \"CLEAR Command — CLEARView\" when the repository's window is in front again"))
func windowInRunningApp() {}

// clear-clause: help#5.2
// clear-needs: app
@Test("help#5.2: in the running app, with an allowed project in front, the page lists what its capabilities lists and follows the app's zoom and appearance",
      .disabled("NOT RUN: needs app: with the CLEARView repository in front and allowed (the Tasks section's Allow, or Allow This Project's clear), open Help > CLEAR Command Help: the page says the command offers the subcommands its capabilities lists, with the table linked to a section per command; click View > Zoom In (⌘+): the page's text gets larger; ⌘0 puts it back; switch to dark mode in System Settings: the page turns dark; the page's text cannot be edited"))
func pageInRunningApp() {}

// clear-clause: help#5.2
// clear-needs: app
@Test("help#5.2: in the running app, the window asks again when another project comes to the front or the project comes to be allowed",
      .disabled("NOT RUN: needs app: with two CLEAR projects open in two windows, the first allowed and the second not, open the CLEAR Command window from the first: it lists the first's subcommands; click the second window: the page says the project isn't allowed; allow the second project (Tasks section, Allow): the page, without being reopened, comes to list the second's subcommands"))
func windowAsksAgainInRunningApp() {}

// clear-clause: help#5.2
// clear-needs: app
@Test("help#5.2: must not: the window asks whether to allow the project, or lets the page be edited",
      .disabled("NOT RUN: needs app: with a CLEAR project that is not allowed in front, open Help > CLEAR Command Help: no sheet or alert asks whether to allow the project, and the page says the project isn't allowed; select text in the page and try to type: nothing changes"))
func windowNeverAsksOrEdits() {}

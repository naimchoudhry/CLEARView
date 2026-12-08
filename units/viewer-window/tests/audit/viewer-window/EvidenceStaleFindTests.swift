import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract
import MarkdownViewContract

// Requirements 10.4 and 15.6, from the builder's installed-app finding: a click on a test starts a find that waits for
// its file to be read (through the evidence reader) and then goes to the tab's page. It must not reach the page once
// the tab's find bar no longer holds that search: not after the first tab is put back by a double-click's second step,
// not after a later click in the same file, the find bar's Done, or a new search typed in. Each test holds the click's
// file reading back (`FakeEvidence.holdFiles`), does the step that makes the search stale while it waits, then lets
// it go, and looks at what the tab's page (a fake that records each `find`) is asked for from that moment.

private let searchA = findSearch("func aOneByHand")   // test t1, the one shown first
private let searchB = findSearch("func aTwo")         // test t2, clicked second, in the same file

private func queries(_ page: FakePage) -> [String] { page.findCalls.compactMap { $0?.query } }

/// A CLEAR project with test A's file shown at A in the only tab (find bar holding A's search, its page loaded), and
/// that page.
@MainActor
private func atTestA() async -> (h: FullHarness, first: ViewerTab.ID, page: FakePage, evidence: FakeEvidence) {
    let evidence = EvidenceSample.reader()
    let h = await FullHarness.evidenceProject(evidence: evidence)
    await h.model.showEvidence(.test(EvidenceSample.t1)).value
    let first = h.model.currentTabID!
    let page = await h.attachPage(inTab: first, matches: 1, current: 0)
    #expect(queries(page) == ["func aOneByHand"], "instrument fault: expected the first page asked for A's search, got \(queries(page))")
    #expect(h.model.findBar.isShown && h.model.findBar.search == searchA, "instrument fault: expected the find bar holding A's search, got \(describe(h.model.findBar))")
    return (h, first, page, evidence)
}

/// Waits until the reader holds `count` readings.
@MainActor
private func waitHeld(_ evidence: FakeEvidence, _ count: Int, clause: String) async {
    _ = await waitUntil(clause: clause, "the evidence reader held \(count) file reading(s); holds \(evidence.heldFileReadings)") {
        evidence.heldFileReadings >= count
    }
}

/// Asserts that, from the point `page` was reset, the last search it was asked for is `expected`, or none.
private func expectLastSearch(_ page: FakePage, is expected: String, _ what: String, clause: String) {
    let asked = queries(page)
    #expect(asked.last.map { $0 == expected } ?? true, "clause \(clause): \(what): expected the last search the page is asked for to be \(expected), or none, got \(asked)")
}

// clear-clause: viewer-window#10.4, viewer-window#15.6
@Test("viewer-window#15.6: a click on test B whose double-click puts the first tab back leaves that tab's page at A's search, never B's")
func staleFindAfterDoubleClickRestore() async {
    let (h, first, page, evidence) = await atTestA()
    evidence.holdFiles()
    // The double-click's first click: B, in the same file, in the current tab. Its find waits for the file's reading.
    let click = h.model.showEvidence(.test(EvidenceSample.t2))
    await waitHeld(evidence, 1, clause: "10.4")
    // Its second step, while the first click's find still waits: B opens in a new tab, the first tab is put back.
    let second = h.model.openEvidenceInNewTabFromDoubleClick(.test(EvidenceSample.t2))
    _ = await waitUntil(clause: "10.4", "a second tab after the double-click; tabs \(h.tabsText)") { h.model.tabs.count == 2 }
    page.resetCalls()
    // The first click's reading finishes now, after the restore.
    evidence.releaseFileReading(at: 0)
    await click.value
    evidence.releaseAllFiles()
    await second.value
    expectLastSearch(page, is: "func aOneByHand", "after the double-click restored the first tab", clause: "10.4 (15.6)")
    #expect(!queries(page).contains("func aTwo"), "clause 10.4 (15.6): expected B's search not to reach the first tab's page after the restore, got \(queries(page))")
    await h.model.selectTab(first).value
    #expect(h.model.findBar.isShown && h.model.findBar.search == searchA, "clause 10.4: expected the first tab's find bar put back to A's search, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: a later click in the same file wins even when the earlier click's reading finishes last")
func staleFindAfterLaterClick() async {
    let (h, _, page, evidence) = await atTestA()
    evidence.holdFiles()
    let clickB = h.model.showEvidence(.test(EvidenceSample.t2))   // B: the search that goes stale
    await waitHeld(evidence, 1, clause: "15.6")
    let clickA = h.model.showEvidence(.test(EvidenceSample.t1))   // A again, in the same file
    await waitHeld(evidence, 2, clause: "15.6")
    page.resetCalls()
    evidence.releaseFileReading(at: 1)                            // the later click's reading finishes first
    await clickA.value
    evidence.releaseFileReading(at: 0)                            // the earlier click's, last
    await clickB.value
    evidence.releaseAllFiles()
    expectLastSearch(page, is: "func aOneByHand", "after the later click", clause: "15.6")
    #expect(!queries(page).contains("func aTwo") || queries(page).last == "func aOneByHand", "clause 15.6: expected B's search not to be the page's last, got \(queries(page))")
    #expect(h.model.findBar.search == searchA, "clause 15.6: expected the find bar to hold the later click's search, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: a click's search never reaches the page when the find bar's Done came while its file was being read")
func staleFindAfterDone() async {
    let (h, _, page, evidence) = await atTestA()
    evidence.holdFiles()
    let click = h.model.showEvidence(.test(EvidenceSample.t2))
    await waitHeld(evidence, 1, clause: "15.6")
    await h.model.hideFindBar().value
    #expect(!h.model.findBar.isShown, "instrument fault: expected the find bar hidden after Done, got \(describe(h.model.findBar))")
    page.resetCalls()
    evidence.releaseAllFiles()
    await click.value
    #expect(!queries(page).contains("func aTwo"), "clause 15.6: expected the click's search func aTwo not to reach the page after Done, got \(queries(page))")
    #expect(!h.model.findBar.isShown, "clause 15.6: expected the find bar still hidden after the late reading, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: a click's search never reaches the page when a new search was typed in while its file was being read")
func staleFindAfterTyping() async {
    let (h, _, page, evidence) = await atTestA()
    evidence.holdFiles()
    let click = h.model.showEvidence(.test(EvidenceSample.t2))
    await waitHeld(evidence, 1, clause: "15.6")
    await h.model.setFindSearch(findSearch("zzz")).value
    page.resetCalls()
    evidence.releaseAllFiles()
    await click.value
    #expect(!queries(page).contains("func aTwo"), "clause 15.6: expected the click's search func aTwo not to reach the page after zzz was typed, got \(queries(page))")
    expectLastSearch(page, is: "zzz", "after the typed search", clause: "15.6")
    #expect(h.model.findBar.search == findSearch("zzz"), "clause 15.6: expected the find bar to hold zzz, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#15.6
@Test("viewer-window#15.6: control: with nothing in between, the click's search reaches the page once its file has been read")
func waitingFindReachesPageWhenNothingIntervenes() async {
    let (h, _, page, evidence) = await atTestA()
    evidence.holdFiles()
    let click = h.model.showEvidence(.test(EvidenceSample.t2))
    await waitHeld(evidence, 1, clause: "15.6")
    page.resetCalls()
    evidence.releaseAllFiles()
    await click.value
    #expect(queries(page) == ["func aTwo"], "clause 15.6: expected the page asked for the click's search func aTwo once its file was read, got \(queries(page))")
    #expect(h.model.findBar.search == searchB, "clause 15.6: expected the find bar to hold B's search, got \(describe(h.model.findBar))")
}

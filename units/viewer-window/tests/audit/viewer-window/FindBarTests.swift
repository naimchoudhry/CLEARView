import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirement 13: the find bar. "The page" is a `FakePage` handed over with `pageDidLoad(_:inTab:)`; a wired page
// reports each result through `pageDidFind(_:inTab:)` before it returns, as the real page does (markdown-view#6.11).

private let cat = findSearch("cat")

/// A model with a folder open, a wired page on the current tab that finds `matches` matches (current `current`), and
/// the find bar shown with "cat", the page's calls cleared.
private func shownBar(matches: Int = 3, current: Int? = 0, wrap: Bool = true, files: [String] = ["a.md", "b.md"]) async -> (FullHarness, FakePage) {
    let h = FullHarness()
    await h.openFolder(files: files)
    let page = await h.attachPageToCurrentTab(matches: matches, current: current)
    await h.model.setFindSearch(cat).value
    await h.model.toggleFindBar().value
    if !wrap { h.model.setFindWrapsAround(false) }
    page.resetCalls()
    return (h, page)
}

// clear-clause: viewer-window#13.1
@Test("viewer-window#13.1: a new tab's find bar is hidden and empty, with Wrap Around on and no result")
func findDefaults() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    #expect(h.model.findBar == defaultFindBar, "clause 13.1: expected \(describe(defaultFindBar)), got \(describe(h.model.findBar))")
    let bar = h.model.findBar
    #expect(!bar.isShown && bar.search.query == "" && !bar.search.matchCase && !bar.search.usesRegularExpression && bar.search.mode == .contains && bar.wrapsAround && bar.result == .none,
            "clause 13.1: expected hidden, \"\", matchCase false, regex false, .contains, wrapsAround true, .none; got \(describe(bar))")
    await h.attachPageToCurrentTab(matches: 2)
    await h.model.setFindSearch(findSearch("cat", matchCase: true)).value
    await h.model.toggleFindBar().value
    await h.model.newTab().value
    #expect(h.model.findBar == defaultFindBar, "clause 13.1: expected a tab added by New Tab to have \(describe(defaultFindBar)), got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#13.1
@Test("viewer-window#13.1: with no tabs the find bar is hidden and empty")
func findNoTabs() {
    let h = FullHarness()
    #expect(h.model.findBar == defaultFindBar, "clause 13.1: expected \(describe(defaultFindBar)), got \(describe(h.model.findBar))")
    #expect(h.model.findMatchDescription == "", "clause 13.1: expected findMatchDescription \"\", got \(h.model.findMatchDescription)")
}

// clear-clause: viewer-window#13.1
@Test("viewer-window#13.1: each tab has a find bar of its own")
func findPerTab() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md"], ["a.md", "b.md"], current: 0)
    await h.attachPage(inTab: h.tabID(0), matches: 2)
    await h.attachPage(inTab: h.tabID(1), matches: 2)
    await h.model.setFindSearch(cat).value
    await h.model.toggleFindBar().value
    #expect(h.model.findBar.isShown && h.model.findBar.search.query == "cat", "clause 13.1: instrument fault: expected the first tab's bar shown with \"cat\", got \(describe(h.model.findBar))")
    await h.model.selectTab(h.tabID(1)).value
    #expect(h.model.findBar == defaultFindBar, "clause 13.1: expected the second tab's bar hidden and empty, got \(describe(h.model.findBar))")
    await h.model.selectTab(h.tabID(0)).value
    #expect(h.model.findBar.isShown && h.model.findBar.search.query == "cat", "clause 13.1: expected the first tab's bar shown with \"cat\" again, got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#13.1
// clear-needs: app
@Test("viewer-window#13.1: nothing of the find bar is stored between launches",
      .disabled("NOT RUN: needs app: show the find bar with a query and options, quit CLEARView and launch it again: the bar is hidden, empty, with Match Case and Regular Expression off, Contains chosen and Wrap Around on"))
func findNotStored() {}

// clear-clause: viewer-window#13.2
@Test("viewer-window#13.2: Find… shows a hidden bar, focuses its field and searches the page for the query it holds")
func findToggleShows() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    let page = await h.attachPageToCurrentTab(matches: 3)
    await h.model.setFindSearch(cat).value
    page.resetCalls()
    await h.model.toggleFindBar().value
    #expect(h.model.findBar.isShown, "clause 13.2: expected the bar shown")
    #expect(h.model.focusedField == .find, "clause 13.2: expected focusedField .find, got \(describe(h.model.focusedField))")
    #expect(page.calls == [.find(cat)], "clause 13.2: expected the page asked to find \"cat\", got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.2
@Test("viewer-window#13.2: Find… on a shown bar hides it and ends the page's search")
func findToggleHides() async {
    let (h, page) = await shownBar()
    await h.model.toggleFindBar().value
    #expect(!h.model.findBar.isShown, "clause 13.2: expected the bar hidden")
    #expect(page.calls == [.find(nil)], "clause 13.2: expected the page asked to find nil, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.2
@Test("viewer-window#13.2: with no tabs Find… changes nothing")
func findToggleNoTabs() async {
    let h = FullHarness()
    await h.model.toggleFindBar().value
    #expect(h.model.findBar == defaultFindBar, "clause 13.2: expected \(describe(defaultFindBar)), got \(describe(h.model.findBar))")
    #expect(h.model.focusedField == nil, "clause 13.2: expected focusedField nil, got \(describe(h.model.focusedField))")
}

// clear-clause: viewer-window#13.2
// clear-needs: app
@Test("viewer-window#13.2: the toolbar's Find button and ⌘F show and hide the find bar and focus its field",
      .disabled("NOT RUN: needs app: ⌘F and the toolbar's Find button each show the find bar with the cursor in its field, and hide it when it is shown"))
func findToggleByHand() {}

// clear-clause: viewer-window#13.3
@Test("viewer-window#13.3: Find Next makes the next match current")
func findNextBasic() async {
    let (h, page) = await shownBar(matches: 3, current: 0)
    await h.model.findNext().value
    #expect(page.calls == [.selectMatch(1)], "clause 13.3: expected the page asked to selectMatch(1), got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.3
@Test("viewer-window#13.3: Find Next after the last match goes to the first with Wrap Around on, and stays with it off")
func findNextWrap() async {
    var (h, page) = await shownBar(matches: 3, current: 2)
    await h.model.findNext().value
    #expect(page.calls == [.selectMatch(0)], "clause 13.3: wrap on: expected selectMatch(0), got \(describe(page.calls))")
    (h, page) = await shownBar(matches: 3, current: 2, wrap: false)
    await h.model.findNext().value
    #expect(page.calls.isEmpty, "clause 13.3: wrap off: expected the page not asked, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.3
@Test("viewer-window#13.3: Find Previous before the first match goes to the last with Wrap Around on, and stays with it off")
func findPreviousWrap() async {
    var (h, page) = await shownBar(matches: 3, current: 0)
    await h.model.findPrevious().value
    #expect(page.calls == [.selectMatch(2)], "clause 13.3: wrap on: expected selectMatch(2), got \(describe(page.calls))")
    (h, page) = await shownBar(matches: 3, current: 0, wrap: false)
    await h.model.findPrevious().value
    #expect(page.calls.isEmpty, "clause 13.3: wrap off: expected the page not asked, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.3
@Test("viewer-window#13.3: with no current match Find Next makes the first current and Find Previous the last")
func findNoCurrent() async {
    var (h, page) = await shownBar(matches: 3, current: nil)
    await h.model.findNext().value
    #expect(page.calls == [.selectMatch(0)], "clause 13.3: Find Next: expected selectMatch(0), got \(describe(page.calls))")
    (h, page) = await shownBar(matches: 3, current: nil)
    await h.model.findPrevious().value
    #expect(page.calls == [.selectMatch(2)], "clause 13.3: Find Previous: expected selectMatch(2), got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.3
@Test("viewer-window#13.3: with no matches Find Next and Find Previous don't ask the page")
func findNoMatches() async {
    let (h, page) = await shownBar(matches: 0)
    await h.model.findNext().value
    await h.model.findPrevious().value
    #expect(page.calls.isEmpty, "clause 13.3: expected the page not asked, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.3
@Test("viewer-window#13.3: with the bar hidden Find Next shows it and searches, without moving")
func findNextHidden() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    let page = await h.attachPageToCurrentTab(matches: 3)
    await h.model.setFindSearch(cat).value
    page.resetCalls()
    await h.model.findNext().value
    #expect(h.model.findBar.isShown, "clause 13.3: expected the bar shown")
    #expect(page.calls == [.find(cat)], "clause 13.3: expected the page asked to find \"cat\" and not to selectMatch, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.3
@Test("viewer-window#13.3: with the bar hidden Find Previous shows it and searches, without moving")
func findPreviousHidden() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    let page = await h.attachPageToCurrentTab(matches: 3)
    await h.model.setFindSearch(cat).value
    page.resetCalls()
    await h.model.findPrevious().value
    #expect(h.model.findBar.isShown, "clause 13.3: expected the bar shown")
    #expect(page.calls == [.find(cat)], "clause 13.3: expected the page asked to find \"cat\" and not to selectMatch, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.3
@Test("viewer-window#13.3: property: Find Next and Find Previous follow the match order, wrapping only while Wrap Around is on")
func findWrapProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 133)
    for round in 0..<100 {
        let count = Int.random(in: 0...6, using: &rng)
        let start: Int? = count > 0 && Bool.random(using: &rng) ? Int.random(in: 0..<count, using: &rng) : nil
        let wraps = Bool.random(using: &rng)
        let (h, page) = await shownBar(matches: count, current: start, wrap: wraps)
        var current = start
        var trace: [String] = []
        for step in 0..<8 {
            let forward = Bool.random(using: &rng)
            let expected = forward ? FindOracle.next(count: count, current: current, wraps: wraps)
                                   : FindOracle.previous(count: count, current: current, wraps: wraps)
            page.resetCalls()
            if forward { await h.model.findNext().value } else { await h.model.findPrevious().value }
            trace.append(forward ? "next" : "previous")
            let expectedCalls: [FakePage.Call] = expected.map { [.selectMatch($0)] } ?? []
            #expect(page.calls == expectedCalls, "clause 13.3: round \(round) step \(step) (\(trace.joined(separator: ", "))): \(count) matches, wrap \(wraps), current \(describe(current)): expected \(describe(expectedCalls)), got \(describe(page.calls)) \(seedNote(rng))")
            if let expected { current = expected }
        }
    }
}

// clear-clause: viewer-window#13.4
@Test("viewer-window#13.4: Done hides the bar, ends the page's search and shows no result, keeping the query")
func findHide() async {
    let (h, page) = await shownBar()
    #expect(h.model.findBar.result == MarkdownFindResult(count: 3, current: 0, error: nil), "clause 13.4: instrument fault: expected the result 3 matches, current 0, got \(describe(h.model.findBar.result))")
    await h.model.hideFindBar().value
    #expect(!h.model.findBar.isShown, "clause 13.4: expected the bar hidden")
    #expect(h.model.findBar.search.query == "cat", "clause 13.4: expected the query \"cat\" kept, got \(h.model.findBar.search.query)")
    #expect(h.model.findBar.result == .none, "clause 13.4: expected the result .none, got \(describe(h.model.findBar.result))")
    #expect(page.calls == [.find(nil)], "clause 13.4: expected the page asked to find nil, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.4
@Test("viewer-window#13.4: the options are kept for when the bar is shown again")
func findHideKeepsOptions() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    let page = await h.attachPageToCurrentTab(matches: 2)
    let search = findSearch("cat", matchCase: true, regex: true, mode: .wholeWord)
    await h.model.setFindSearch(search).value
    await h.model.toggleFindBar().value
    h.model.setFindWrapsAround(false)
    await h.model.hideFindBar().value
    #expect(h.model.findBar.search == search, "clause 13.4: expected \(describe(search)) kept, got \(describe(h.model.findBar.search))")
    page.resetCalls()
    await h.model.toggleFindBar().value
    #expect(h.model.findBar.isShown && h.model.findBar.search == search && !h.model.findBar.wrapsAround, "clause 13.4: expected the bar shown again with \(describe(search)) and Wrap Around off, got \(describe(h.model.findBar))")
    #expect(page.calls == [.find(search)], "clause 13.4: expected the page asked to find \(describe(search)), got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.4
// clear-needs: app
@Test("viewer-window#13.4: the Done button, Escape in the field and Edit ▸ Find ▸ Hide Find Bar hide the bar",
      .disabled("NOT RUN: needs app: with the find bar shown, clicking Done, pressing Escape in its field and choosing Edit ▸ Find ▸ Hide Find Bar each hide it"))
func findHideByHand() {}

// clear-clause: viewer-window#13.5
@Test("viewer-window#13.5: typing in the field asks the page to find each new search at once")
func findTyping() async {
    let (h, page) = await shownBar()
    for text in ["c", "ca", "cat"] { await h.model.setFindSearch(findSearch(text)).value }
    #expect(page.calls == [.find(findSearch("c")), .find(findSearch("ca")), .find(findSearch("cat"))], "clause 13.5: expected the page asked to find \"c\", \"ca\", \"cat\" in turn, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.5
@Test("viewer-window#13.5: the same search set again is asked of the page once")
func findSameSearchOnce() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "b.md"])
    let page = await h.attachPageToCurrentTab(matches: 3, current: 0)
    await h.model.toggleFindBar().value
    page.resetCalls()
    await h.model.setFindSearch(cat).value
    await h.model.setFindSearch(cat).value
    await settle(0.2)
    #expect(h.model.findBar.isShown, "clause 13.5: instrument fault: expected the bar shown")
    #expect(page.calls == [.find(cat)], "clause 13.5: expected the page asked to find \"cat\" once for \"cat\" then \"cat\" again, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.5
@Test("viewer-window#13.5: changing Match Case, Regular Expression or the mode asks the page to find the new search")
func findOptionChanges() async {
    let (h, page) = await shownBar()
    let steps = [findSearch("cat", matchCase: true), findSearch("cat", matchCase: true, regex: true),
                 findSearch("cat", matchCase: true, regex: true, mode: .startsWith), findSearch("cat", mode: .endsWith)]
    for step in steps { await h.model.setFindSearch(step).value }
    #expect(page.calls == steps.map { .find($0) }, "clause 13.5: expected the page asked to find each of \(describe(steps)), got \(describe(page.calls))")
    #expect(h.model.findBar.search == steps.last, "clause 13.5: expected the bar to hold \(describe(steps.last)), got \(describe(h.model.findBar.search))")
}

// clear-clause: viewer-window#13.5
@Test("viewer-window#13.5: typing while the bar is hidden keeps the query and doesn't ask the page")
func findTypingHidden() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    let page = await h.attachPageToCurrentTab(matches: 2)
    await h.model.setFindSearch(cat).value
    #expect(h.model.findBar.search.query == "cat", "clause 13.5: expected the query \"cat\" kept, got \(h.model.findBar.search.query)")
    #expect(page.calls.isEmpty, "clause 13.5: expected the page not asked, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.5
@Test("viewer-window#13.5: changing Wrap Around sets it and doesn't search again")
func findWrapSetting() async {
    let (h, page) = await shownBar()
    h.model.setFindWrapsAround(false)
    #expect(!h.model.findBar.wrapsAround, "clause 13.5: expected wrapsAround false")
    h.model.setFindWrapsAround(true)
    #expect(h.model.findBar.wrapsAround, "clause 13.5: expected wrapsAround true")
    await settle(0.2)
    #expect(page.calls.isEmpty, "clause 13.5: expected the page not asked, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.6
@Test("viewer-window#13.6: the field shows i of N, No matches, 1 match or N matches")
func findDescriptionExamples() async {
    let (h, _) = await shownBar()
    let id = h.model.currentTabID!
    let cases: [(MarkdownFindResult, String)] = [
        (MarkdownFindResult(count: 3, current: 1, error: nil), "2 of 3"),
        (MarkdownFindResult(count: 0, current: nil, error: nil), "No matches"),
        (MarkdownFindResult(count: 1, current: nil, error: nil), "1 match"),
        (MarkdownFindResult(count: 4, current: nil, error: nil), "4 matches"),
    ]
    for (result, expected) in cases {
        h.model.pageDidFind(result, inTab: id)
        #expect(h.model.findMatchDescription == expected, "clause 13.6: \(describe(result)): expected \"\(expected)\", got \"\(h.model.findMatchDescription)\"")
    }
}

// clear-clause: viewer-window#13.6
@Test("viewer-window#13.6: an error shows as its text")
func findDescriptionError() async {
    let (h, _) = await shownBar()
    h.model.pageDidFind(MarkdownFindResult(count: 0, current: nil, error: "Invalid regular expression: missing )"), inTab: h.model.currentTabID!)
    #expect(h.model.findMatchDescription == "Invalid regular expression: missing )", "clause 13.6: expected the error text, got \"\(h.model.findMatchDescription)\"")
}

// clear-clause: viewer-window#13.6
@Test("viewer-window#13.6: an empty query shows nothing")
func findDescriptionEmptyQuery() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.attachPageToCurrentTab(wired: false)
    await h.model.toggleFindBar().value
    #expect(h.model.findBar.search.query == "", "clause 13.6: instrument fault: expected an empty query")
    #expect(h.model.findMatchDescription == "", "clause 13.6: expected \"\", got \"\(h.model.findMatchDescription)\"")
    h.model.pageDidFind(MarkdownFindResult(count: 0, current: nil, error: nil), inTab: h.model.currentTabID!)
    #expect(h.model.findMatchDescription == "", "clause 13.6: expected \"\" for an empty query after a result of no matches, got \"\(h.model.findMatchDescription)\"")
}

// clear-clause: viewer-window#13.6
@Test("viewer-window#13.6: property: the field shows what the latest reported result says")
func findDescriptionProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 136)
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.attachPageToCurrentTab(wired: false)
    let id = h.model.currentTabID!
    var query = ""
    for round in 0..<200 {
        if round % 20 == 0 {
            query = Bool.random(using: &rng) ? "" : "cat"
            await h.model.setFindSearch(findSearch(query)).value
            if !h.model.findBar.isShown { await h.model.toggleFindBar().value }
        }
        let count = Int.random(in: 0...9, using: &rng)
        let current: Int? = count > 0 && Bool.random(using: &rng) ? Int.random(in: 0..<count, using: &rng) : nil
        let error: String? = Int.random(in: 0..<8, using: &rng) == 0 ? "Invalid regular expression: x\(round)" : nil
        let result = error == nil ? MarkdownFindResult(count: count, current: current, error: nil) : MarkdownFindResult(count: 0, current: nil, error: error)
        h.model.pageDidFind(result, inTab: id)
        let expected = FindOracle.description(query: query, result: result)
        #expect(h.model.findMatchDescription == expected, "clause 13.6: round \(round): query \"\(query)\", result \(describe(result)): expected \"\(expected)\", got \"\(h.model.findMatchDescription)\" \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#13.6
// clear-needs: app
@Test("viewer-window#13.6: an error shows in red at the end of the field",
      .disabled("NOT RUN: needs app: with Regular Expression on, type ( in the find field: the field's end shows the error text in red"))
func findErrorInRed() {}

// clear-clause: viewer-window#13.7
@Test("viewer-window#13.7: a result the page reports becomes the shown bar's result")
func findReportShown() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.attachPageToCurrentTab(wired: false)
    await h.model.setFindSearch(cat).value
    await h.model.toggleFindBar().value
    let result = MarkdownFindResult(count: 2, current: 1, error: nil)
    h.model.pageDidFind(result, inTab: h.model.currentTabID!)
    #expect(h.model.findBar.result == result, "clause 13.7: expected the result \(describe(result)), got \(describe(h.model.findBar.result))")
    #expect(h.model.findMatchDescription == "2 of 2", "clause 13.7: expected \"2 of 2\", got \"\(h.model.findMatchDescription)\"")
}

// clear-clause: viewer-window#13.7
@Test("viewer-window#13.7: while the bar is hidden a reported result leaves its result .none")
func findReportHidden() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.attachPageToCurrentTab(wired: false)
    await h.model.setFindSearch(cat).value
    h.model.pageDidFind(MarkdownFindResult(count: 2, current: 1, error: nil), inTab: h.model.currentTabID!)
    #expect(h.model.findBar.result == .none, "clause 13.7: expected .none, got \(describe(h.model.findBar.result))")
}

// clear-clause: viewer-window#13.7
@Test("viewer-window#13.7: a report for a tab that isn't current changes that tab's bar only")
func findReportOtherTab() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md"], ["a.md", "b.md"], current: 0)
    await h.attachPage(inTab: h.tabID(0), wired: false)
    await h.attachPage(inTab: h.tabID(1), wired: false)
    await h.model.setFindSearch(cat).value
    await h.model.toggleFindBar().value
    await h.model.selectTab(h.tabID(1)).value
    await h.model.setFindSearch(findSearch("dog")).value
    await h.model.toggleFindBar().value
    await h.model.selectTab(h.tabID(0)).value
    let result = MarkdownFindResult(count: 5, current: 2, error: nil)
    h.model.pageDidFind(result, inTab: h.tabID(1))
    #expect(h.model.findBar.result == .none, "clause 13.7: expected the current tab's bar unchanged (.none), got \(describe(h.model.findBar.result))")
    await h.model.selectTab(h.tabID(1)).value
    #expect(h.model.findBar.result == result, "clause 13.7: expected the other tab's bar to hold \(describe(result)), got \(describe(h.model.findBar.result))")
}

// clear-clause: viewer-window#13.7
@Test("viewer-window#13.7: property: each tab's bar holds the last result reported to it while its bar was shown")
func findReportProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 137)
    for round in 0..<100 {
        let h = FullHarness()
        await h.openTabs(files: ["a.md", "b.md", "c.md"], ["a.md", "b.md", "c.md"], current: 0)
        let ids = (0..<3).map { h.tabID($0) }
        for id in ids { await h.attachPage(inTab: id, wired: false) }
        var shown = [false, false, false]
        var result = [MarkdownFindResult](repeating: .none, count: 3)
        var current = 0
        var trace: [String] = []
        for step in 0..<10 {
            switch Int.random(in: 0..<4, using: &rng) {
            case 0:
                await h.model.setFindSearch(cat).value
                await h.model.toggleFindBar().value
                shown[current].toggle()
                if !shown[current] { result[current] = .none }
                trace.append("toggle")
            case 1:
                let other = Int.random(in: 0..<3, using: &rng)
                await h.model.selectTab(ids[other]).value
                current = other
                trace.append("selectTab(\(other))")
            default:
                let target = Int.random(in: 0..<3, using: &rng)
                let r = MarkdownFindResult(count: Int.random(in: 1...9, using: &rng), current: nil, error: nil)
                h.model.pageDidFind(r, inTab: ids[target])
                if shown[target] { result[target] = r }
                trace.append("report(\(target), \(r.count))")
            }
            #expect(h.model.findBar.isShown == shown[current], "clause 13.7: round \(round) step \(step) (\(trace.joined(separator: ", "))): expected shown \(shown[current]), got \(h.model.findBar.isShown) \(seedNote(rng))")
            #expect(h.model.findBar.result == result[current], "clause 13.7: round \(round) step \(step) (\(trace.joined(separator: ", "))): expected the result \(describe(result[current])), got \(describe(h.model.findBar.result)) \(seedNote(rng))")
        }
    }
}

// clear-clause: viewer-window#13.8
@Test("viewer-window#13.8: a page that loads is searched for the query while the bar is shown")
func findPageLoadShown() async {
    let (h, _) = await shownBar()
    let page = await h.attachPageToCurrentTab(matches: 2)
    #expect(page.calls == [.find(cat)], "clause 13.8: expected the new page asked to find \"cat\", got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.8
@Test("viewer-window#13.8: a page that loads while the bar is hidden isn't searched")
func findPageLoadHidden() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.attachPageToCurrentTab(matches: 2)
    await h.model.setFindSearch(cat).value
    let page = await h.attachPageToCurrentTab(matches: 2)
    #expect(page.calls.isEmpty, "clause 13.8: expected the page not asked, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.8
@Test("viewer-window#13.8: a page that loads while the bar is shown with an empty query isn't searched")
func findPageLoadEmptyQuery() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.attachPageToCurrentTab(matches: 2)
    await h.model.toggleFindBar().value
    let page = await h.attachPageToCurrentTab(matches: 2)
    #expect(page.findCalls.allSatisfy { $0 == nil || $0!.query.isEmpty }, "clause 13.8: expected no search for an empty query, got \(describe(page.calls))")
    #expect(page.selectCalls.isEmpty, "clause 13.8: expected no selectMatch, got \(page.selectCalls)")
}

// clear-clause: viewer-window#13.8
@Test("viewer-window#13.8: a page that loads in a tab that isn't current is searched for that tab's query")
func findPageLoadOtherTab() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md"], ["a.md", "b.md"], current: 1)
    await h.attachPage(inTab: h.tabID(1), matches: 2)
    await h.model.setFindSearch(findSearch("dog", matchCase: true)).value
    await h.model.toggleFindBar().value
    await h.model.selectTab(h.tabID(0)).value
    let page = await h.attachPage(inTab: h.tabID(1), matches: 2)
    #expect(page.calls == [.find(findSearch("dog", matchCase: true))], "clause 13.8: expected the page asked to find \"dog\" with Match Case, got \(describe(page.calls))")
}

// clear-clause: viewer-window#13.9
// clear-needs: app
@Test("viewer-window#13.9: Edit ▸ Find holds Find…, Find Next, Find Previous, Hide Find Bar, a divider and Find in Project…",
      .disabled("NOT RUN: needs app: Edit ▸ Find shows, in order, Find… (⌘F), Find Next (⌘G), Find Previous (⇧⌘G), Hide Find Bar, a divider, Find in Project… (⇧⌘F), in place of the standard text-finding items; ⌘F shows the find bar in the window in front"))
func findMenuItems() {}

// clear-clause: viewer-window#13.10
// clear-needs: app
@Test("viewer-window#13.10: the find bar shows between the tab bar and the document with its options menu, clear button, result, Previous, Next and Done",
      .disabled("NOT RUN: needs app: ⌘F shows the bar between the tab bar and the document: an options menu at the field's start (Match Case, Regular Expression, Wrap Around, a divider, Contains, Starts With, Whole Word, Ends With; its symbol filled while Regular Expression is on), a clear button while the field holds text, the result at its end, Previous and Next buttons (disabled while there are no matches; help tags \"Find Previous (⇧⌘G)\" and \"Find Next (⌘G)\"), and a Done button; Return and Shift-Return in the field move between matches and Escape hides the bar"))
func findBarLook() {}

// clear-clause: viewer-window#13.5, viewer-window#13.6, viewer-window#13.7
@Test("viewer-window#13.5: fuzz: any queries and options typed, and any results reported, never crash the find bar or break it")
func findFuzz() async {
    var rng = SplitMix64.fromEnvironment(offset: 1350)
    let alphabet = Array("abcXYZ 0123.*+?()[]{}\\^$|\n\t\u{0}é日😀")
    for round in 0..<100 {
        let h = FullHarness()
        await h.openFolder(files: ["a.md"])
        let page = await h.attachPageToCurrentTab(matches: Int.random(in: 0...5, using: &rng))
        page.errorFor = { $0.usesRegularExpression && $0.query.contains("(") ? "Invalid regular expression: x" : nil }
        await h.model.toggleFindBar().value
        for step in 0..<8 {
            let text = String((0..<Int.random(in: 0...10, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
            let search = findSearch(text, matchCase: Bool.random(using: &rng), regex: Bool.random(using: &rng),
                                    mode: MarkdownFindMode.allCases.randomElement(using: &rng)!)
            let held = h.model.findBar.search
            page.resetCalls()
            await h.model.setFindSearch(search).value
            let note = "round \(round) step \(step), search \(describe(search)), the bar held \(describe(held)) \(seedNote(rng))"
            #expect(h.model.findBar.search == search, "clause 13.5: \(note): expected the search kept, got \(describe(h.model.findBar.search))")
            if search != held {
                #expect(page.calls == [.find(search)], "clause 13.5: \(note): expected the page asked once to find exactly that search, got \(describe(page.calls))")
            } else {
                // 13.5's new Example: the search the bar already holds is not asked of the page again.
                #expect(page.calls.isEmpty, "clause 13.5: \(note): the search is unchanged: expected the page not asked, got \(describe(page.calls))")
            }
            let expected = FindOracle.description(query: search.query, result: h.model.findBar.result)
            #expect(h.model.findMatchDescription == expected, "clause 13.6: \(note): expected \"\(expected)\", got \"\(h.model.findMatchDescription)\"")
            if Bool.random(using: &rng) { await h.model.findNext().value } else { await h.model.findPrevious().value }
            if Int.random(in: 0..<5, using: &rng) == 0 {
                let count = Int.random(in: 0...4, using: &rng)
                let current: Int? = count > 0 && Bool.random(using: &rng) ? Int.random(in: 0..<count, using: &rng) : nil
                h.model.pageDidFind(MarkdownFindResult(count: count, current: current, error: nil), inTab: h.model.currentTabID!)
                _ = h.model.findMatchDescription
            }
        }
    }
}

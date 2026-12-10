import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract

// Requirement 12.13: a project search the searcher stopped for running too long (project-files#8.10).

private let cat = ProjectSearchQuery(text: "cat")
private let runaway = ProjectSearchQuery(text: "^+?é", usesRegularExpression: true)

// clear-clause: viewer-window#12.13
@Test("viewer-window#12.13: example, the searcher throws .tooSlow: the error is \"Search took too long\", no results, no summary; a search that finishes clears it")
func tooSlowShowsError() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    h.searcher.set(runaway, .failure(.tooSlow))
    await h.model.setProjectSearch(runaway).value
    #expect(h.model.projectSearchError == "Search took too long", "clause 12.13: expected the error \"Search took too long\", got \(describe(h.model.projectSearchError))")
    #expect(h.model.projectSearchResults.isEmpty, "clause 12.13: expected no results, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchSummary == "", "clause 12.13: expected summary \"\", got \(describe(h.model.projectSearchSummary))")
    h.searcher.set(cat, .success([h.result("a.md", lines: [(1, 1)])]))
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearchError == nil, "clause 12.13: expected no error after a search that finishes, got \(describe(h.model.projectSearchError))")
    #expect(h.model.projectSearchSummary == "1 match in 1 file", "clause 12.13: expected \"1 match in 1 file\" after it, got \(describe(h.model.projectSearchSummary))")
}

// clear-clause: viewer-window#12.13
@Test("viewer-window#12.13: Must not, a search stopped for running too long drops the earlier results and summary and does not say \"No matches\"")
func tooSlowDropsEarlierResults() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "b.md"])
    let earlier = [h.result("a.md", lines: [(1, 1)]), h.result("b.md", lines: [(2, 2)])]
    h.searcher.set(cat, .success(earlier))
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearchResults == earlier && h.model.projectSearchSummary == "3 matches in 2 files", "clause 12.13: instrument fault: expected the earlier search shown, got \(describe(h.model.projectSearchResults)), \(describe(h.model.projectSearchSummary))")
    h.searcher.set(runaway, .failure(.tooSlow))
    await h.model.setProjectSearch(runaway).value
    #expect(h.model.projectSearchResults.isEmpty, "clause 12.13: expected the earlier results gone, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchSummary == "", "clause 12.13: expected the earlier summary gone and no \"No matches\", got \(describe(h.model.projectSearchSummary))")
    #expect(h.model.projectSearchError == "Search took too long", "clause 12.13: expected the error \"Search took too long\", got \(describe(h.model.projectSearchError))")
}

// clear-clause: viewer-window#12.13, viewer-window#12.4
@Test("viewer-window#12.13: example, a held-back search that throws .tooSlow after a newer one returned leaves the newer results and no error")
func tooSlowOfOlderSearchIgnored() async {
    let h = FullHarness()
    await h.openFolder(files: ["README.md", "docs/b.md"])
    let catResults = [h.result("docs/b.md", lines: [(2, 1)])]
    h.searcher.set(runaway, .failure(.tooSlow))
    h.searcher.set(cat, .success(catResults))
    h.searcher.hold(runaway)
    let first = h.model.setProjectSearch(runaway)
    await h.waitSearched(1, clause: "12.13")
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearchResults == catResults, "clause 12.13: expected \"cat\"'s results, got \(describe(h.model.projectSearchResults))")
    h.searcher.release(runaway)
    _ = await finishes(first, clause: "12.13", "the first search task")
    await settle(0.2)
    #expect(h.model.projectSearchResults == catResults, "clause 12.13: expected \"cat\"'s results after the first search threw .tooSlow, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchError == nil, "clause 12.13: expected no error from the older search, got \(describe(h.model.projectSearchError))")
    #expect(h.model.projectSearchSummary == "1 match in 1 file", "clause 12.13: expected \"cat\"'s summary, got \(describe(h.model.projectSearchSummary))")
}

// clear-clause: viewer-window#12.13
// clear-needs: app
@Test("viewer-window#12.13: example, with Regular Expression on and ^+?é in the search field, about 5 seconds later \"Search took too long\" shows in red where the summary was, with no results",
      .disabled("NOT RUN: needs app: open a folder, show the Search section, turn Regular Expression on and type ^+?é in the search field: about 5 seconds later the sidebar shows \"Search took too long\" in red where the summary was, with no results listed; typing a valid text then shows its summary and results"))
func tooSlowInTheApp() {}

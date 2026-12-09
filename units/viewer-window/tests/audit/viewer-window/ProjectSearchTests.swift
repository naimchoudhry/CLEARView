import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import MarkdownViewContract

// Requirements 11 and 12: the toolbar and the project search.

private let cat = ProjectSearchQuery(text: "cat")

// clear-clause: viewer-window#11.2
// clear-needs: app
@Test("viewer-window#11.2: the toolbar's right-hand end holds Dark Mode, Zoom Out and Zoom In, Find, then Edit in Markdown Studio, or Open in Xcode while an evidence file's page is shown",
      .disabled("NOT RUN: needs app: the toolbar shows at its right-hand end, left to right: the Dark Mode menu, Zoom Out and Zoom In, Find (magnifying glass, help tag \"Show or hide Find (⌘F)\", acting as Find…), then Edit in Markdown Studio; with a test's file shown (a CLEAR project, Evidence section), Open in Xcode in Edit in Markdown Studio's place; the app's toolbar items come before the window's own"))
func toolbarItems() {}

// clear-clause: viewer-window#12.12
@Test("viewer-window#12.12: each window starts on Files, which with Search are all a new model offers")
func psStartsOnFiles() {
    let h = FullHarness()
    #expect(h.model.sidebarMode == .files, "clause 12.12: expected .files, got \(h.model.sidebarMode)")
    #expect(h.model.sidebarModes == [.files, .search], "clause 12.12: a new model: expected sidebarModes [.files, .search], got \(h.model.sidebarModes)")
    let w = WindowsHarness()
    #expect(w.windows.modelForNewWindow().sidebarMode == .files, "clause 12.12: expected a new window's model on .files")
}

// clear-clause: viewer-window#12.12
@Test("viewer-window#12.12: choosing Search leaves the tree, the tabs and the open folders as they were")
func psChooseSearch() async {
    let h = FullHarness()
    await h.openTabs(files: ["a.md", "b.md", "specs/c.md"], ["a.md", "b.md"], current: 0)
    h.model.setFolder("specs", expanded: true)
    let state = h.model.state, tabs = h.model.tabs, folders = h.model.expandedFolders
    h.model.sidebarMode = .search
    #expect(h.model.sidebarMode == .search, "clause 12.12: expected .search, got \(h.model.sidebarMode)")
    #expect(h.model.state == state, "clause 12.12: expected the tree unchanged, got \(describe(h.model.state))")
    #expect(h.model.tabs == tabs, "clause 12.12: expected the tabs unchanged, got \(describe(h.model.tabs))")
    #expect(h.model.expandedFolders == folders, "clause 12.12: expected folders \(folders), got \(h.model.expandedFolders)")
    h.model.sidebarMode = .files
    #expect(h.model.sidebarMode == .files, "clause 12.12: expected .files again, got \(h.model.sidebarMode)")
    #expect(h.model.tabs == tabs && h.model.expandedFolders == folders, "clause 12.12: expected the tabs and folders unchanged after choosing Files")
}

// clear-clause: viewer-window#12.12
// clear-needs: app
@Test("viewer-window#12.12: the sidebar's top is one pill holding a folder symbol (Files), a checkmark in a diamond (Evidence, in a CLEAR project), a checklist (Tasks, in a CLEAR project) and a magnifying glass (Search), the chosen one in the accent colour on a grey circle, the others in the primary colour, with help tags",
      .disabled("NOT RUN: needs app: the sidebar's top shows one pill across the sidebar's width (glass on macOS 26 and later; before macOS 26 the window's material with a hairline edge) with no line under it, holding the folder symbol and the magnifying glass, each in the middle of its half of the pill, as Xcode's navigator bar shows its tools; the folder, chosen at first, is in the accent colour (#D97757, or #E08A6D in dark appearance) on a grey circle, and the magnifying glass is in the primary colour; choose Search: the circle and the accent colour move to the magnifying glass and the folder turns primary; hovering shows the help tags \"Files\" and \"Search\". Then open a CLEAR project (a folder listing clear/rules.md): the pill holds four parts in the order folder, checkmark in a diamond, checklist, magnifying glass, each in the middle of its quarter; choose Evidence: the circle and the accent colour move to the checkmark; hovering it shows the help tag \"Evidence\"; choose Tasks: they move to the checklist, whose help tag is \"Tasks\". Open a folder without clear/rules.md in that window while Evidence or Tasks is chosen: the pill holds two parts again and Files is chosen"))
func psControlLook() {}

// clear-clause: viewer-window#12.2
@Test("viewer-window#12.2: Find in Project shows the Search section and gives the project search field focus")
func psShowProjectSearch() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    h.model.showProjectSearch()
    #expect(h.model.sidebarMode == .search, "clause 12.2: expected .search, got \(h.model.sidebarMode)")
    #expect(h.model.focusedField == .project, "clause 12.2: expected focusedField .project, got \(describe(h.model.focusedField))")
}

// clear-clause: viewer-window#12.2
// clear-needs: app
@Test("viewer-window#12.2: Find in Project (⇧⌘F) shows the sidebar if it is hidden",
      .disabled("NOT RUN: needs app: hide the sidebar, press ⇧⌘F: the sidebar shows with the Search section and the cursor in its field"))
func psShowsHiddenSidebar() {}

// clear-clause: viewer-window#12.3
@Test("viewer-window#12.3: a new window's project search is empty, with Match Case and Regular Expression off, Contains")
func psStartsEmpty() {
    let h = FullHarness()
    let q = h.model.projectSearch
    #expect(q.text == "" && !q.matchCase && !q.usesRegularExpression && q.mode == .contains, "clause 12.3: expected \"\" with matchCase false, usesRegularExpression false, .contains; got \(describe(q))")
}

// clear-clause: viewer-window#12.3
@Test("viewer-window#12.3: the search keeps its text and options while the window is open")
func psKeepsOptions() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "b.md"])
    let query = ProjectSearchQuery(text: "Cat", matchCase: true, usesRegularExpression: true, mode: .wholeWord)
    await h.model.setProjectSearch(query).value
    h.model.sidebarMode = .search
    h.model.sidebarMode = .files
    await h.model.select("b.md").value
    await h.model.newTab().value
    #expect(h.model.projectSearch == query, "clause 12.3: expected \(describe(query)) kept, got \(describe(h.model.projectSearch))")
    await h.openFolder(url("/tmp/Q"), files: ["q.md"])
    #expect(h.model.projectSearch == query, "clause 12.3: expected \(describe(query)) kept after opening another folder, got \(describe(h.model.projectSearch))")
}

// clear-clause: viewer-window#12.3
// clear-needs: app
@Test("viewer-window#12.3: the options menu holds the six items, its symbol shows Regular Expression, and a clear button shows",
      .disabled("NOT RUN: needs app: the search field's options menu holds Match Case and Regular Expression, a divider, then Contains, Starts With, Whole Word, Ends With with one chosen; its symbol is a filled magnifying glass in a circle while Regular Expression is on, and plain otherwise; the field shows a clear button while it holds text"))
func psOptionsMenuLook() {}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: a search asks the searcher once, with every listed file in the sidebar's order")
func psAsksOnceInListOrder() async {
    let h = FullHarness()
    await h.openFolder(files: ["README.md", "docs/b.md", "specs/a/x.md"])
    await h.model.setProjectSearch(cat).value
    let calls = h.searcher.calls
    #expect(calls.count == 1, "clause 12.4: expected the searcher asked once, got \(calls.count) times")
    #expect(calls.first?.query == cat, "clause 12.4: expected the query \(describe(cat)), got \(describe(calls.first?.query))")
    #expect(calls.first?.paths == ["README.md", "docs/b.md", "specs/a/x.md"], "clause 12.4: expected the files [README.md, docs/b.md, specs/a/x.md], got \(describe(calls.first?.paths))")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: only the newest search's results show, and the earlier search is cancelled")
func psNewestWins() async {
    let h = FullHarness()
    await h.openFolder(files: ["README.md", "docs/b.md"])
    let ca = ProjectSearchQuery(text: "ca"), cat = ProjectSearchQuery(text: "cat")
    let caResults = [h.result("README.md", lines: [(1, 1)])]
    let catResults = [h.result("docs/b.md", lines: [(2, 1)])]
    h.searcher.set(ca, .success(caResults))
    h.searcher.set(cat, .success(catResults))
    h.searcher.hold(ca)
    let first = h.model.setProjectSearch(ca)
    await h.waitSearched(1, clause: "12.4")
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearchResults == catResults, "clause 12.4: expected \"cat\"'s results, got \(describe(h.model.projectSearchResults))")
    h.searcher.release(ca)
    _ = await finishes(first, clause: "12.4", "the first search task")
    await settle(0.2)
    #expect(h.model.projectSearchResults == catResults, "clause 12.4: expected \"cat\"'s results after \"ca\"'s search returned, got \(describe(h.model.projectSearchResults))")
    #expect(h.searcher.cancelledCount(ca) == 1, "clause 12.4: expected \"ca\"'s search cancelled once, got \(h.searcher.cancelledCount(ca))")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: Must not: an older search's results never show once a newer search has started")
func psOlderNeverShows() async {
    let h = FullHarness()
    await h.openFolder(files: ["README.md", "docs/b.md"])
    let c = ProjectSearchQuery(text: "c"), ca = ProjectSearchQuery(text: "ca"), cat = ProjectSearchQuery(text: "cat")
    let cResults = [h.result("README.md", lines: [(1, 2)]), h.result("docs/b.md", lines: [(2, 1)])]
    let caResults = [h.result("README.md", lines: [(1, 1)])]
    let catResults = [h.result("docs/b.md", lines: [(2, 1)])]
    h.searcher.set(c, .success(cResults))
    h.searcher.set(ca, .success(caResults))
    h.searcher.set(cat, .success(catResults))
    await h.model.setProjectSearch(c).value
    #expect(h.model.projectSearchResults == cResults, "clause 12.4: instrument fault: expected \"c\"'s results shown, got \(describe(h.model.projectSearchResults))")
    h.searcher.hold(ca)
    h.searcher.hold(cat)
    let first = h.model.setProjectSearch(ca)
    await h.waitSearched(2, clause: "12.4")
    let second = h.model.setProjectSearch(cat)
    await h.waitSearched(3, clause: "12.4")
    h.searcher.release(ca)
    _ = await finishes(first, clause: "12.4", "the first search task")
    await settle(0.2)
    #expect(h.model.projectSearchResults != caResults, "clause 12.4: expected \"ca\"'s results not shown while \"cat\" runs, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchResults == cResults, "clause 12.4: expected the results shown before (\"c\"'s) to stay until \"cat\"'s arrive, got \(describe(h.model.projectSearchResults))")
    h.searcher.release(cat)
    _ = await finishes(second, clause: "12.4", "the second search task")
    #expect(h.model.projectSearchResults == catResults, "clause 12.4: expected \"cat\"'s results, got \(describe(h.model.projectSearchResults))")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: while a newer search runs, the results shown stay until its results arrive")
func psResultsStayUntilNewest() async {
    let h = FullHarness()
    await h.openFolder(files: ["README.md", "docs/b.md"])
    let c = ProjectSearchQuery(text: "c"), ca = ProjectSearchQuery(text: "ca")
    let caMatchCase = ProjectSearchQuery(text: "ca", matchCase: true)
    let cResults = [h.result("README.md", lines: [(1, 2)]), h.result("docs/b.md", lines: [(2, 1)])]
    let caResults = [h.result("docs/b.md", lines: [(2, 1)])]
    let caMatchCaseResults = [h.result("README.md", lines: [(5, 1)])]
    h.searcher.set(c, .success(cResults))
    h.searcher.set(ca, .success(caResults))
    h.searcher.set(caMatchCase, .success(caMatchCaseResults))
    await h.model.setProjectSearch(c).value
    #expect(h.model.projectSearchResults == cResults, "clause 12.4: instrument fault: expected \"c\"'s results shown, got \(describe(h.model.projectSearchResults))")
    // The text changes.
    h.searcher.hold(ca)
    let typed = h.model.setProjectSearch(ca)
    await h.waitSearched(2, clause: "12.4")
    await settle(0.2)
    #expect(h.model.projectSearchResults == cResults, "clause 12.4: expected \"c\"'s results to stay while \"ca\"'s search runs, got \(describe(h.model.projectSearchResults))")
    h.searcher.release(ca)
    _ = await finishes(typed, clause: "12.4", "\"ca\"'s search task")
    #expect(h.model.projectSearchResults == caResults, "clause 12.4: expected \"ca\"'s results once they arrive, got \(describe(h.model.projectSearchResults))")
    // An option changes.
    h.searcher.hold(caMatchCase)
    let toggled = h.model.setProjectSearch(caMatchCase)
    await h.waitSearched(3, clause: "12.4")
    await settle(0.2)
    #expect(h.model.projectSearchResults == caResults, "clause 12.4: expected \"ca\"'s results to stay while the Match Case search runs, got \(describe(h.model.projectSearchResults))")
    h.searcher.release(caMatchCase)
    _ = await finishes(toggled, clause: "12.4", "the Match Case search task")
    #expect(h.model.projectSearchResults == caMatchCaseResults, "clause 12.4: expected the Match Case search's results once they arrive, got \(describe(h.model.projectSearchResults))")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: empty text shows no results and searches nothing")
func psEmptyText() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.model.setProjectSearch(ProjectSearchQuery(text: "")).value
    #expect(h.model.projectSearchResults.isEmpty, "clause 12.4: expected no results, got \(describe(h.model.projectSearchResults))")
    #expect(h.searcher.calls.isEmpty, "clause 12.4: expected the searcher not asked, got \(h.searcher.calls.count) calls")
    h.searcher.set(cat, .success([h.result("a.md", lines: [(1, 1)])]))
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearchResults.count == 1, "clause 12.4: instrument fault: expected 1 result for \"cat\", got \(h.model.projectSearchResults.count)")
    let asked = h.searcher.calls.count
    await h.model.setProjectSearch(ProjectSearchQuery(text: "")).value
    #expect(h.model.projectSearchResults.isEmpty, "clause 12.4: expected no results after clearing the text, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchSummary == "", "clause 12.4: expected summary \"\" after clearing the text, got \(h.model.projectSearchSummary)")
    #expect(h.searcher.calls.count == asked, "clause 12.4: expected the searcher not asked for empty text, asked \(h.searcher.calls.count - asked) more")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: emptying the text while a search runs cancels it and shows none of its results")
func psEmptyWhileRunning() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    h.searcher.set(cat, .success([h.result("a.md", lines: [(1, 1)])]))
    h.searcher.hold(cat)
    let running = h.model.setProjectSearch(cat)
    await h.waitSearched(1, clause: "12.4")
    await h.model.setProjectSearch(ProjectSearchQuery(text: "")).value
    h.searcher.release(cat)
    _ = await finishes(running, clause: "12.4", "the running search task")
    await settle(0.2)
    #expect(h.model.projectSearchResults.isEmpty, "clause 12.4: expected no results, got \(describe(h.model.projectSearchResults))")
    #expect(h.searcher.cancelledCount(cat) == 1, "clause 12.4: expected the search cancelled once, got \(h.searcher.cancelledCount(cat))")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: changing an option searches again with it")
func psOptionSearchesAgain() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.model.setProjectSearch(cat).value
    var query = cat
    query.matchCase = true
    await h.model.setProjectSearch(query).value
    query.usesRegularExpression = true
    await h.model.setProjectSearch(query).value
    query.mode = .endsWith
    await h.model.setProjectSearch(query).value
    let asked = h.searcher.calls.map(\.query)
    #expect(asked.count == 4, "clause 12.4: expected the searcher asked 4 times, got \(asked.count)")
    #expect(asked.dropFirst().map(\.matchCase) == [true, true, true], "clause 12.4: expected matchCase true from the second search on, got \(asked.map(\.matchCase))")
    #expect(asked.last == query, "clause 12.4: expected the last query \(describe(query)), got \(describe(asked.last))")
    #expect(asked.dropFirst(2).map(\.usesRegularExpression) == [true, true], "clause 12.4: expected usesRegularExpression true from the third search on, got \(asked.map(\.usesRegularExpression))")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: a single file's tree is searched too")
func psSingleFile() async {
    let h = FullHarness()
    let file = url("/tmp/P/notes.md")
    h.scanner.gate.set(file, .success(TreeOracle.singleFileTree(folder: url("/tmp/P"), fileName: "notes.md")))
    await h.model.open([file]).value
    await h.model.setProjectSearch(cat).value
    #expect(h.searcher.calls.map(\.paths) == [["notes.md"]], "clause 12.4: expected the searcher asked for [notes.md], got \(h.searcher.calls.map(\.paths))")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: property: each search lists every file in the sidebar's order, the results shown stay until the newest search's arrive, and the newest search wins")
func psProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 124)
    for round in 0..<100 {
        let h = FullHarness()
        let tree = await h.openFolder(files: TreeGenerator.randomFiles(&rng))
        let listed = TreeOracle.allFiles(tree.items)
        // What shows before the run: nothing, or an earlier search's results.
        var shownBefore: [ProjectSearchFileResult] = []
        if Bool.random(using: &rng) {
            let earlier = ProjectSearchQuery(text: "p")
            shownBefore = [h.result(listed.randomElement(using: &rng)!.relativePath, lines: [(9, 9)])]
            h.searcher.set(earlier, .success(shownBefore))
            await h.model.setProjectSearch(earlier).value
            #expect(h.model.projectSearchResults == shownBefore, "clause 12.4: round \(round): instrument fault: expected the earlier search's results shown, got \(describe(h.model.projectSearchResults)) \(seedNote(rng))")
        }
        let earlierCalls = h.searcher.calls.count
        let count = Int.random(in: 1...4, using: &rng)
        let queries = (0..<count).map { ProjectSearchQuery(text: "q\($0)", matchCase: Bool.random(using: &rng)) }
        var staged: [[ProjectSearchFileResult]] = []
        for (index, query) in queries.enumerated() {
            let file = listed.randomElement(using: &rng)!
            let result = h.result(file.relativePath, lines: [(index + 1, index + 1)])
            staged.append([result])
            h.searcher.set(query, .success([result]))
            h.searcher.hold(query)
        }
        var tasks: [Task<Void, Never>] = []
        for (index, query) in queries.enumerated() {
            tasks.append(h.model.setProjectSearch(query))
            await h.waitSearched(earlierCalls + index + 1, clause: "12.4")
        }
        for call in h.searcher.calls {
            #expect(call.paths == listed.map(\.relativePath), "clause 12.4: round \(round): expected the files \(listed.map(\.relativePath)), got \(call.paths) \(seedNote(rng))")
        }
        await settle(0.01)
        #expect(h.model.projectSearchResults == shownBefore, "clause 12.4: round \(round): while \(count) search(es) run: expected the results shown before \(describe(shownBefore)), got \(describe(h.model.projectSearchResults)) \(seedNote(rng))")
        var newestArrived = false
        for index in (0..<count).shuffled(using: &rng) {
            h.searcher.release(queries[index])
            _ = await finishes(tasks[index], clause: "12.4", "search task \(index)")
            await settle(0.01)
            if index == count - 1 { newestArrived = true }
            let expected = newestArrived ? staged[count - 1] : shownBefore
            let shown = h.model.projectSearchResults
            #expect(shown == expected, "clause 12.4: round \(round): after releasing search \(index) of \(count) (the newest \(newestArrived ? "has arrived" : "still runs")): expected \(newestArrived ? "the newest search's results" : "the results shown before") \(describe(expected)), got \(describe(shown)) \(seedNote(rng))")
        }
        for task in tasks { _ = await finishes(task, clause: "12.4", "a search task") }
        #expect(h.model.projectSearchResults == staged[count - 1], "clause 12.4: round \(round): expected the newest search's results \(describe(staged[count - 1])), got \(describe(h.model.projectSearchResults)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: the same text and options set again are not searched again")
func psSameQueryNotAskedAgain() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    await h.model.setProjectSearch(cat).value
    await h.model.setProjectSearch(cat).value
    await settle(0.2)
    #expect(h.searcher.calls.count == 1, "clause 12.4: expected the searcher asked once for \"cat\" then \"cat\" again, got \(h.searcher.calls.count) times: \(describe(h.searcher.calls.map(\.query)))")
    #expect(h.searcher.calls.first?.query == cat, "clause 12.4: expected the one search to be for \(describe(cat)), got \(describe(h.searcher.calls.first?.query))")
}

// clear-clause: viewer-window#12.4
@Test("viewer-window#12.4: fuzz: any text and options typed never crash the search or reach the searcher altered")
func psFuzz() async {
    var rng = SplitMix64.fromEnvironment(offset: 1240)
    let alphabet = Array("abcXYZ 0123.*+?()[]{}\\^$|\n\t\u{0}é日😀")
    for round in 0..<100 {
        let h = FullHarness()
        await h.openFolder(files: TreeGenerator.randomFiles(&rng))
        for step in 0..<6 {
            let text = String((0..<Int.random(in: 0...12, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
            let query = ProjectSearchQuery(text: text, matchCase: Bool.random(using: &rng), usesRegularExpression: Bool.random(using: &rng),
                                           mode: ProjectSearchMode.allCases.randomElement(using: &rng)!)
            let previous = h.model.projectSearch
            let before = h.searcher.calls.count
            switch Int.random(in: 0..<4, using: &rng) {
            case 0: h.searcher.set(query, .failure(.invalidPattern))
            case 1: h.searcher.set(query, .success([]))
            default: break
            }
            await h.model.setProjectSearch(query).value
            let note = "round \(round) step \(step), query \(describe(query)), previously \(describe(previous)) \(seedNote(rng))"
            #expect(h.model.projectSearch == query, "clause 12.3: \(note): expected the search kept, got \(describe(h.model.projectSearch))")
            if text.isEmpty {
                #expect(h.searcher.calls.count == before, "clause 12.4: \(note): expected the searcher not asked for empty text")
                #expect(h.model.projectSearchResults.isEmpty && h.model.projectSearchSummary == "" && h.model.projectSearchError == nil, "clause 12.5: \(note): expected nothing shown for empty text, got \(describe(h.model.projectSearchResults)), \(h.model.projectSearchSummary), \(describe(h.model.projectSearchError))")
            } else {
                if query != previous {
                    #expect(h.searcher.calls.count == before + 1 && h.searcher.calls.last?.query == query, "clause 12.4: \(note): expected the searcher asked once with exactly that query, got \(describe(h.searcher.calls.last?.query))")
                } else {
                    // 12.4's new Example: the same text and options again is not searched again.
                    let asked = h.searcher.calls.dropFirst(before)
                    #expect(asked.isEmpty, "clause 12.4: \(note): the query is unchanged: expected the searcher not asked again, got \(describe(asked.map(\.query)))")
                }
                let summary = FindOracle.summary(text: text, results: h.model.projectSearchResults)
                if h.model.projectSearchError == nil {
                    #expect(h.model.projectSearchSummary == summary, "clause 12.5: \(note): expected the summary \(summary), got \(h.model.projectSearchSummary)")
                } else {
                    #expect(h.model.projectSearchError == "Invalid regular expression" && h.model.projectSearchSummary == "" && h.model.projectSearchResults.isEmpty, "clause 12.5: \(note): expected the error alone, got \(describe(h.model.projectSearchError)), \(h.model.projectSearchSummary)")
                }
            }
        }
    }
}

// clear-clause: viewer-window#12.5
@Test("viewer-window#12.5: the summary counts the matches and files, and the results are the searcher's in order")
func psSummaryExample() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "b.md"])
    let results = [h.result("a.md", lines: [(1, 1), (3, 1)]), h.result("b.md", lines: [(2, 2)])]
    h.searcher.set(cat, .success(results))
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearchSummary == "4 matches in 2 files", "clause 12.5: expected \"4 matches in 2 files\", got \(h.model.projectSearchSummary)")
    #expect(h.model.projectSearchResults == results, "clause 12.5: expected the two files in order, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchError == nil, "clause 12.5: expected no error, got \(describe(h.model.projectSearchError))")
}

// clear-clause: viewer-window#12.5
@Test("viewer-window#12.5: the summary says 1 match in 1 file, 2 matches in 1 file, and No matches")
func psSummaryForms() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "b.md"])
    let cases: [(ProjectSearchQuery, [ProjectSearchFileResult], String)] = [
        (ProjectSearchQuery(text: "one"), [h.result("a.md", lines: [(1, 1)])], "1 match in 1 file"),
        (ProjectSearchQuery(text: "two"), [h.result("a.md", lines: [(1, 2)])], "2 matches in 1 file"),
        (ProjectSearchQuery(text: "none"), [], "No matches"),
    ]
    for (query, results, expected) in cases {
        h.searcher.set(query, .success(results))
        await h.model.setProjectSearch(query).value
        #expect(h.model.projectSearchSummary == expected, "clause 12.5: expected \"\(expected)\" for \(query.text), got \(h.model.projectSearchSummary)")
    }
}

// clear-clause: viewer-window#12.5
@Test("viewer-window#12.5: an invalid regular expression shows its error in place of the summary and no results")
func psInvalidPattern() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md"])
    h.searcher.set(cat, .success([h.result("a.md", lines: [(1, 1)])]))
    await h.model.setProjectSearch(cat).value
    let bad = ProjectSearchQuery(text: "(", usesRegularExpression: true)
    h.searcher.set(bad, .failure(.invalidPattern))
    await h.model.setProjectSearch(bad).value
    #expect(h.model.projectSearchError == "Invalid regular expression", "clause 12.5: expected the error \"Invalid regular expression\", got \(describe(h.model.projectSearchError))")
    #expect(h.model.projectSearchResults.isEmpty, "clause 12.5: expected no results, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchSummary == "", "clause 12.5: expected summary \"\", got \(h.model.projectSearchSummary)")
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearchError == nil, "clause 12.5: expected no error after a valid search, got \(describe(h.model.projectSearchError))")
    #expect(h.model.projectSearchSummary == "1 match in 1 file", "clause 12.5: expected \"1 match in 1 file\", got \(h.model.projectSearchSummary)")
}

// clear-clause: viewer-window#12.5
@Test("viewer-window#12.5: the summary is empty while the text is empty")
func psSummaryEmptyText() async {
    let h = FullHarness()
    #expect(h.model.projectSearchSummary == "" && h.model.projectSearchError == nil, "clause 12.5: expected \"\" and no error for a new window, got \(h.model.projectSearchSummary), \(describe(h.model.projectSearchError))")
    await h.openFolder(files: ["a.md"])
    await h.model.setProjectSearch(ProjectSearchQuery(text: "")).value
    #expect(h.model.projectSearchSummary == "" && h.model.projectSearchError == nil, "clause 12.5: expected \"\" and no error for empty text, got \(h.model.projectSearchSummary), \(describe(h.model.projectSearchError))")
}

// clear-clause: viewer-window#12.5
@Test("viewer-window#12.5: property: the summary follows the results' match and file counts")
func psSummaryProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 125)
    for round in 0..<100 {
        let h = FullHarness()
        let tree = await h.openFolder(files: TreeGenerator.randomFiles(&rng))
        let listed = TreeOracle.allFiles(tree.items).map(\.relativePath)
        let hitFiles = listed.filter { _ in Bool.random(using: &rng) }
        var results: [ProjectSearchFileResult] = []
        for path in hitFiles {
            let lines = (1...Int.random(in: 1...3, using: &rng)).map { (number: $0 * 2, matches: Int.random(in: 1...3, using: &rng)) }
            results.append(h.result(path, lines: lines))
        }
        h.searcher.set(cat, .success(results))
        await h.model.setProjectSearch(cat).value
        let expected = FindOracle.summary(text: "cat", results: results)
        #expect(h.model.projectSearchSummary == expected, "clause 12.5: round \(round): expected \"\(expected)\", got \"\(h.model.projectSearchSummary)\" \(seedNote(rng))")
        #expect(h.model.projectSearchResults == results, "clause 12.5: round \(round): expected the searcher's results in its order, got \(describe(h.model.projectSearchResults)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#12.5
// clear-needs: app
@Test("viewer-window#12.5: each file shows its name, folder and count, and each line its number and text with matches highlighted",
      .disabled("NOT RUN: needs app: a result's file row shows its name, its folder's path and how many matches it holds; under it each line shows its number and its text with each match highlighted; \"Invalid regular expression\" shows in red in place of the summary"))
func psResultLook() {}

// clear-clause: viewer-window#12.12
// clear-needs: app
@Test("viewer-window#12.12: for accessibility the sidebar's section buttons are named Files, Evidence and Tasks (in a CLEAR project) and Search, and the chosen one is marked selected",
      .disabled("NOT RUN: needs app: inspect the sidebar's top control with VoiceOver or Accessibility Inspector: the folder button is named \"Files\", the checkmark-in-a-diamond button (in a CLEAR project) \"Evidence\", the checklist button (in a CLEAR project) \"Tasks\" and the magnifying-glass button \"Search\"; the chosen one is reported selected and the others not; choosing the other with a press moves the selected state to it; each button's help tag is its name"))
func psSectionControlAccessibility() {}

// clear-clause: viewer-window#12.5
// clear-needs: app
@Test("viewer-window#12.5: a result line's text loses its leading spaces and tabs, and is shortened from 16 UTF-16 units before the first match, after an ellipsis, when that match starts more than 40 units in",
      .disabled("NOT RUN: needs app (contract gap: the model hands the view the searcher's lines unchanged, and the shortening is the view's, which the contract doesn't expose): search a folder whose files hold these lines, and read each result line. (a) \"   \\t  cat here\" (spaces and tabs before the match) shows \"cat here\", no leading whitespace. (b) a line with 40 characters of text, then \"cat\" (the match starts at unit 40 after the indent is dropped) shows in full, with no ellipsis. (c) a line with 41 characters, then \"cat\" shows \"…\" followed by the text from 16 units before the match, so the 16 characters before \"cat\", then the match highlighted, then the rest of the line. (d) the same as (c) with 6 leading spaces: the 40 and 41 are counted after the spaces are dropped. (e) a line whose first match is early but with a second match after unit 40 shows in full, since only the first match counts. (f) a line with emoji before the match counts each emoji as 2 units. In each, every match that is still in the shown text is highlighted"))
func psResultLineShortening() {}

/// A searched tree for 12.6: `shown` (`b.md`) is shown in a tab with a page, and the search finds "cat" in `a.md` on
/// line 1 (one match) and line 4 (two matches). The page's find comes to `pageMatches` matches with `pageCurrent`
/// current: 0 when the page has no selection, a later match when its selection lies after the first
/// (markdown-view#6.1).
private func clickSetup(files: [String] = ["a.md", "b.md"], shown: String = "b.md", search: ProjectSearchQuery = cat,
                        pageMatches: Int = 3, pageCurrent: Int? = 0) async -> FullHarness {
    let h = FullHarness()
    await h.openFolder(files: files)
    await h.model.select(shown).value
    await h.attachPageToCurrentTab(matches: pageMatches, current: pageCurrent)
    h.searcher.set(search, .success([h.result("a.md", lines: [(1, 1), (4, 2)])]))
    h.model.sidebarMode = .search
    await h.model.setProjectSearch(search).value
    return h
}

private func asFind(_ q: ProjectSearchQuery) -> MarkdownFindSearch {
    findSearch(q.text, matchCase: q.matchCase, regex: q.usesRegularExpression, mode: MarkdownFindMode(rawValue: q.mode.rawValue)!)
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: clicking a result's line shows its file, shows the find bar with the search, and selects the match")
func psClickLine() async {
    let h = await clickSetup()
    let page = h.currentPage
    page.resetCalls()
    await h.model.openSearchResult("a.md", line: 4).value
    #expect(h.tabsText == "[a.md*]", "clause 12.6: expected the tabs [a.md*], got \(h.tabsText)")
    #expect(h.model.findBar.isShown, "clause 12.6: expected the find bar shown")
    #expect(h.model.findBar.search == findSearch("cat"), "clause 12.6: expected the find bar to hold \(describe(findSearch("cat"))), got \(describe(h.model.findBar.search))")
    let expected: [FakePage.Call] = [.show(MarkdownDocument(text: "text of /tmp/P/a.md", relativePath: "a.md")), .find(findSearch("cat")), .selectMatch(1)]
    #expect(page.calls == expected, "clause 12.6: expected the page asked \(describe(expected)), got \(describe(page.calls))")
    #expect(h.model.sidebarMode == .search, "clause 12.6: expected the sidebar to stay on Search, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: clicking a file's row asks the page to find the search in the shown file")
func psClickRow() async {
    let h = await clickSetup()
    let page = h.currentPage
    page.resetCalls()
    await h.model.openSearchResult("a.md", line: nil).value
    #expect(h.tabsText == "[a.md*]", "clause 12.6: expected the tabs [a.md*], got \(h.tabsText)")
    #expect(page.findCalls.contains { $0 == findSearch("cat") }, "clause 12.6: expected the page asked to find \"cat\", got \(describe(page.calls))")
    #expect(h.model.findBar.isShown && h.model.findBar.search == findSearch("cat"), "clause 12.6: expected the find bar shown with \"cat\", got \(describe(h.model.findBar))")
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: a file's row asks for no selectMatch when the find's current match is already the first")
func psClickRowFirstAlreadyCurrent() async {
    let h = await clickSetup(pageMatches: 3, pageCurrent: 0)
    let page = h.currentPage
    page.resetCalls()
    await h.model.openSearchResult("a.md", line: nil).value
    let expected: [FakePage.Call] = [.show(MarkdownDocument(text: "text of /tmp/P/a.md", relativePath: "a.md")), .find(findSearch("cat"))]
    #expect(page.calls == expected, "clause 12.6: the find came to the first match: expected the page asked \(describe(expected)), and not to selectMatch, got \(describe(page.calls))")
    let result = MarkdownFindResult(count: 3, current: 0, error: nil)
    #expect(h.model.findBar.result == result, "clause 12.6: expected the find bar's result \(describe(result)), got \(describe(h.model.findBar.result))")
    #expect(h.model.sidebarMode == .search, "clause 12.6: expected the sidebar to stay on Search, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: a file's row asks the page to selectMatch(0) when the find's current match isn't the first")
func psClickRowFirstNotCurrent() async {
    // The page's selection lies after the first match, so its find comes to match 2 (markdown-view#6.1).
    let h = await clickSetup(pageMatches: 3, pageCurrent: 2)
    let page = h.currentPage
    page.resetCalls()
    await h.model.openSearchResult("a.md", line: nil).value
    let expected: [FakePage.Call] = [.show(MarkdownDocument(text: "text of /tmp/P/a.md", relativePath: "a.md")), .find(findSearch("cat")), .selectMatch(0)]
    #expect(page.calls == expected, "clause 12.6: the find came to match 2: expected the page asked \(describe(expected)), got \(describe(page.calls))")
    let result = MarkdownFindResult(count: 3, current: 0, error: nil)
    #expect(h.model.findBar.result == result, "clause 12.6: expected the first match current, \(describe(result)), got \(describe(h.model.findBar.result))")
    #expect(h.model.sidebarMode == .search, "clause 12.6: expected the sidebar to stay on Search, got \(h.model.sidebarMode)")
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: a file's row clicked before the page loads: the page finds the search once it loads, and selects the first match only when the find's current isn't already the first")
func psClickRowBeforePageLoads() async {
    for findCurrent in [0, 2] {
        let h = FullHarness()
        await h.openFolder(files: ["a.md", "b.md"])
        await h.model.select("b.md").value
        h.searcher.set(cat, .success([h.result("a.md", lines: [(1, 1), (4, 2)])]))
        await h.model.setProjectSearch(cat).value
        _ = await finishes(h.model.openSearchResult("a.md", line: nil), clause: "12.6", "openSearchResult while the page hasn't loaded")
        #expect(h.tabsText == "[a.md*]", "clause 12.6: find's current \(findCurrent): expected the tabs [a.md*], got \(h.tabsText)")
        let page = await h.attachPageToCurrentTab(matches: 3, current: findCurrent)
        let calls = page.callsWithoutShow
        let note = "the page's find comes to match \(findCurrent); the page was asked \(describe(page.calls))"
        #expect(calls.first == .find(findSearch("cat")), "clause 12.6: \(note): expected it asked first to find \"cat\"")
        #expect(calls.allSatisfy { $0 == .find(findSearch("cat")) || $0 == .selectMatch(0) }, "clause 12.6: \(note): expected only finds of \"cat\" and selectMatch(0)")
        if findCurrent == 0 {
            #expect(page.selectCalls.isEmpty, "clause 12.6: \(note): expected no selectMatch")
        } else {
            #expect(calls.last == .selectMatch(0), "clause 12.6: \(note): expected it asked last to selectMatch(0)")
        }
        let result = MarkdownFindResult(count: 3, current: 0, error: nil)
        #expect(h.model.findBar.result == result, "clause 12.6: \(note): expected the find bar's result \(describe(result)), got \(describe(h.model.findBar.result))")
    }
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: property: wherever the page's find lands, a click leaves the clicked match current, and a file's row asks selectMatch(0) only when the find's current match isn't the first")
func psClickCurrentProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 1261)
    for round in 0..<100 {
        let h = FullHarness()
        await h.openFolder(files: ["a.md", "b.md"])
        await h.model.select("b.md").value
        let lines = (0..<Int.random(in: 1...5, using: &rng)).map { (number: $0 * 3 + 1, matches: Int.random(in: 1...3, using: &rng)) }
        let result = h.result("a.md", lines: lines)
        h.searcher.set(cat, .success([result]))
        h.model.sidebarMode = .search
        await h.model.setProjectSearch(cat).value
        let pageCount = Int.random(in: 1...12, using: &rng)
        let findCurrent = Int.random(in: 0..<pageCount, using: &rng)
        let page = await h.attachPageToCurrentTab(matches: pageCount, current: findCurrent)
        var trace: [String] = []
        // Half the rounds click with the find bar already holding the search, its current match moved on.
        let warm = Bool.random(using: &rng)
        if warm {
            let first = result.lines.randomElement(using: &rng)!.number
            await h.model.openSearchResult("a.md", line: first).value
            trace.append("openSearchResult(a.md, line: \(first))")
            for _ in 0..<Int.random(in: 0...3, using: &rng) {
                await h.model.findNext().value
                trace.append("findNext()")
            }
        }
        let currentBefore = page.result.current
        page.resetCalls()
        let line: Int? = Bool.random(using: &rng) ? nil : result.lines.randomElement(using: &rng)!.number
        await h.model.openSearchResult("a.md", line: line).value
        trace.append("openSearchResult(a.md, line: \(line.map(String.init) ?? "nil"))")
        let target = line.map { FindOracle.clickedMatch(lines: result.lines, line: $0, pageCount: pageCount)! } ?? 0
        let note = "round \(round): \(trace.joined(separator: ", ")); lines \(result.lines.map { ($0.number, $0.matches.count) }), the page holds \(pageCount) and its find comes to \(findCurrent); the page was asked \(describe(page.calls)) \(seedNote(rng))"
        #expect(page.result.current == target, "clause 12.6: \(note): expected the page's current match \(target), got \(describe(page.result.current))")
        let expectedResult = MarkdownFindResult(count: pageCount, current: target, error: nil)
        #expect(h.model.findBar.result == expectedResult, "clause 12.6: \(note): expected the find bar's result \(describe(expectedResult)), got \(describe(h.model.findBar.result))")
        let found = page.findCalls.contains { $0 == findSearch("cat") }
        if !warm {
            #expect(found && page.findCalls.allSatisfy { $0 == findSearch("cat") }, "clause 12.6: \(note): expected the page asked to find \"cat\", and nothing else")
        }
        if line == nil {
            let current = found ? findCurrent : currentBefore
            let expectedSelects = current == 0 ? [Int]() : [0]
            #expect(page.selectCalls == expectedSelects, "clause 12.6: \(note): the find's current match was \(describe(current)): expected selectMatch calls \(expectedSelects), got \(page.selectCalls)")
        }
        #expect(h.model.sidebarMode == .search, "clause 12.6: \(note): expected the sidebar to stay on Search, got \(h.model.sidebarMode)")
    }
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: a line's match is the last match when the page has fewer")
func psClickLineFewerMatches() async {
    let h = await clickSetup(pageMatches: 1)
    let page = h.currentPage
    page.resetCalls()
    await h.model.openSearchResult("a.md", line: 4).value
    #expect(page.selectCalls == [0], "clause 12.6: expected the page asked to selectMatch(0), got \(page.selectCalls)")
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: clicking a result that isn't listed changes nothing")
func psClickUnlisted() async {
    let h = await clickSetup()
    let page = h.currentPage
    page.resetCalls()
    let tabs = h.model.tabs, bar = h.model.findBar, selection = h.model.selection, detail = h.model.detail
    await h.model.openSearchResult("nope.md", line: 1).value
    #expect(h.model.tabs == tabs && h.model.findBar == bar && h.model.selection == selection && h.model.detail == detail,
            "clause 12.6: expected nothing changed, got tabs \(h.tabsText), bar \(describe(h.model.findBar))")
    #expect(page.calls.isEmpty, "clause 12.6: expected the page not asked, got \(describe(page.calls))")
    #expect(h.model.sidebarMode == .search, "clause 12.6: expected the sidebar to stay on Search")
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: a tab whose page hasn't loaded searches and selects once the page is handed over")
func psClickBeforePageLoads() async {
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "b.md"])
    await h.model.select("b.md").value
    h.searcher.set(cat, .success([h.result("a.md", lines: [(1, 1), (4, 2)])]))
    await h.model.setProjectSearch(cat).value
    let task = h.model.openSearchResult("a.md", line: 4)
    _ = await finishes(task, clause: "12.6", "openSearchResult while the page hasn't loaded")
    #expect(h.tabsText == "[a.md*]", "clause 12.6: expected the tabs [a.md*], got \(h.tabsText)")
    let page = await h.attachPageToCurrentTab(matches: 3)
    let calls = page.callsWithoutShow
    #expect(calls.first == .find(findSearch("cat")) && calls.last == .selectMatch(1),
            "clause 12.6: expected the page asked to find \"cat\" and then selectMatch(1), got \(describe(page.calls))")
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: the find bar holds the project search's options, and the folders holding the file open")
func psClickOptionsAndFolders() async {
    let query = ProjectSearchQuery(text: "Cat", matchCase: true, usesRegularExpression: true, mode: .wholeWord)
    let h = FullHarness()
    await h.openFolder(files: ["a.md", "clear/c.md", "specs/b/x.md"])
    await h.attachPageToCurrentTab(matches: 2)
    h.model.setFolder("clear", expanded: true)
    h.searcher.set(query, .success([h.result("specs/b/x.md", lines: [(3, 1)])]))
    await h.model.setProjectSearch(query).value
    await h.model.openSearchResult("specs/b/x.md", line: 3).value
    #expect(h.model.findBar.search == asFind(query), "clause 12.6: expected the find bar to hold \(describe(asFind(query))), got \(describe(h.model.findBar.search))")
    #expect(h.model.expandedFolders == ["clear", "specs", "specs/b"], "clause 12.6: expected folders {clear, specs, specs/b}, got \(h.model.expandedFolders)")
    #expect(h.model.selection == "specs/b/x.md", "clause 12.6: expected selection specs/b/x.md, got \(describe(h.model.selection))")
    #expect(h.currentPage.selectCalls == [0], "clause 12.6: expected the page asked to selectMatch(0), got \(h.currentPage.selectCalls)")
}

// clear-clause: viewer-window#12.6
@Test("viewer-window#12.6: property: a line's match is the number of matches in the file's lines before it")
func psClickProperty() async {
    var rng = SplitMix64.fromEnvironment(offset: 126)
    for round in 0..<100 {
        let h = FullHarness()
        await h.openFolder(files: ["a.md", "b.md"])
        await h.model.select("b.md").value
        let lineCount = Int.random(in: 1...5, using: &rng)
        let lines = (0..<lineCount).map { (number: $0 * 3 + 1, matches: Int.random(in: 1...3, using: &rng)) }
        let result = h.result("a.md", lines: lines)
        h.searcher.set(cat, .success([result]))
        await h.model.setProjectSearch(cat).value
        let pageCount = Int.random(in: 1...12, using: &rng)
        await h.attachPageToCurrentTab(matches: pageCount)
        let chosen = result.lines.randomElement(using: &rng)!
        await h.model.openSearchResult("a.md", line: chosen.number).value
        let expected = FindOracle.clickedMatch(lines: result.lines, line: chosen.number, pageCount: pageCount)!
        #expect(h.currentPage.selectCalls == [expected], "clause 12.6: round \(round): line \(chosen.number) of \(result.lines.map { ($0.number, $0.matches.count) }), page holds \(pageCount): expected selectMatch(\(expected)), got \(h.currentPage.selectCalls) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#12.7
@Test("viewer-window#12.7: opening another folder removes the results at once and searches it for the same text")
func psOpenAnother() async {
    let h = FullHarness()
    await h.openFolder(url("/tmp/A"), files: ["a.md"])
    h.searcher.set(cat, .success([h.result("a.md", lines: [(1, 1)])]))
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearchResults.count == 1, "clause 12.7: instrument fault: expected 1 result in /tmp/A, got \(h.model.projectSearchResults.count)")
    let b = url("/tmp/B")
    h.stage(folder: b, files: ["x.md", "docs/y.md"])
    h.scanner.gate.hold(b)
    let task = h.model.open([b])
    await h.waitScanned(b, clause: "12.7")
    #expect(h.model.projectSearchResults.isEmpty, "clause 12.7: expected no results while /tmp/B loads, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchSummary == "", "clause 12.7: expected summary \"\" while /tmp/B loads, got \(h.model.projectSearchSummary)")
    #expect(h.searcher.calls.count == 1, "clause 12.7: expected the searcher not asked while loading, got \(h.searcher.calls.count) calls")
    h.scanner.gate.release(b)
    await task.value
    _ = await waitUntil(clause: "12.7", "the searcher was asked a second time, for /tmp/B's files") { h.searcher.calls.count >= 2 }
    #expect(h.searcher.calls.count == 2, "clause 12.7: expected the searcher asked twice, got \(h.searcher.calls.count)")
    #expect(h.searcher.calls.last?.query == cat, "clause 12.7: expected the query \(describe(cat)), got \(describe(h.searcher.calls.last?.query))")
    #expect(h.searcher.calls.last?.paths == ["x.md", "docs/y.md"], "clause 12.7: expected /tmp/B's files [x.md, docs/y.md], got \(describe(h.searcher.calls.last?.paths))")
}

// clear-clause: viewer-window#12.8
@Test("viewer-window#12.8: with nothing open the search keeps its text, shows nothing and searches nothing")
func psNothingOpen() async {
    let h = FullHarness()
    await h.model.setProjectSearch(cat).value
    #expect(h.model.projectSearch == cat, "clause 12.8: expected the search \"cat\" kept, got \(describe(h.model.projectSearch))")
    #expect(h.model.projectSearchResults.isEmpty, "clause 12.8: expected no results, got \(describe(h.model.projectSearchResults))")
    #expect(h.model.projectSearchSummary == "", "clause 12.8: expected summary \"\", got \(h.model.projectSearchSummary)")
    #expect(h.searcher.calls.isEmpty, "clause 12.8: expected the searcher not asked, got \(h.searcher.calls.count) calls")
}

// clear-clause: viewer-window#12.8
@Test("viewer-window#12.8: while a folder loads, or after an open failed, the search shows nothing and searches nothing")
func psLoadingAndFailed() async {
    let h = FullHarness()
    let root = url("/tmp/P")
    h.stage(folder: root, files: ["a.md"])
    h.scanner.gate.hold(root)
    let task = h.model.open([root])
    await h.waitScanned(root, clause: "12.8")
    let query = ProjectSearchQuery(text: "cat", matchCase: true, mode: .startsWith)
    await h.model.setProjectSearch(query).value
    #expect(h.model.projectSearch == query, "clause 12.8: expected the search kept while loading, got \(describe(h.model.projectSearch))")
    #expect(h.model.projectSearchResults.isEmpty && h.model.projectSearchSummary == "", "clause 12.8: expected nothing shown while loading, got \(describe(h.model.projectSearchResults)), \(h.model.projectSearchSummary)")
    #expect(h.searcher.calls.isEmpty, "clause 12.8: expected the searcher not asked while loading, got \(h.searcher.calls.count) calls")
    h.scanner.gate.release(root)
    await task.value
    let gone = url("/tmp/Gone")
    h.scanner.gate.set(gone, .failure(.notFound))
    await h.model.open([gone]).value
    let before = h.searcher.calls.count
    var other = query
    other.text = "dog"
    await h.model.setProjectSearch(other).value
    #expect(h.model.projectSearch == other, "clause 12.8: expected the search kept after a failed open, got \(describe(h.model.projectSearch))")
    #expect(h.model.projectSearchResults.isEmpty && h.model.projectSearchSummary == "", "clause 12.8: expected nothing shown after a failed open, got \(describe(h.model.projectSearchResults)), \(h.model.projectSearchSummary)")
    #expect(h.searcher.calls.count == before, "clause 12.8: expected the searcher not asked after a failed open, asked \(h.searcher.calls.count - before) more")
}

// clear-clause: viewer-window#12.9, viewer-window#12.5
// clear-needs: app
@Test("viewer-window#12.9: when the results change, each line shows under its own file, also where lines of different files have the same number",
      .disabled("NOT RUN: needs app: open a folder holding a.md (\"# Alpha\", \"\", \"alpha apple\", \"alpha avocado\"), b.md (\"# Beta\", \"\", \"beta apple\", \"beta banana\") and c.md (\"# Gamma\", \"\", \"gamma avocado\", \"gamma apple\"); in the Search section search \"a\", then add \"p\" to make \"ap\": under a.md shows \"3 alpha apple\", under b.md \"3 beta apple\" and under c.md \"4 gamma apple\", and no line shows under another file's row (also after deleting the p and typing it again)"))
func searchLinesUnderOwnFile() {}

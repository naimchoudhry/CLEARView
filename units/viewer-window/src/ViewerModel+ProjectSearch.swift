// clear-implements: viewer-window#10.4
// clear-implements: viewer-window#12.2
// clear-implements: viewer-window#12.3
// clear-implements: viewer-window#12.4
// clear-implements: viewer-window#12.5
// clear-implements: viewer-window#12.6
// clear-implements: viewer-window#12.7
// clear-implements: viewer-window#12.8
// clear-implements: viewer-window#12.13
// clear-implements: viewer-window#15.6
// clear-implements: viewer-window#15.7
import MarkdownViewContract
import ProjectFilesContract
import ViewerWindowContract

/// The project search: every listed file searched as the query changes, and a clicked result shown with its match
/// found.
extension ViewerModel {
    @discardableResult func setProjectSearch(_ query: ProjectSearchQuery) -> Task<Void, Never> {
        guard query != projectSearch else { return searchTask ?? Task {} }
        projectSearch = query
        return searchProject()
    }

    func showProjectSearch() {
        sidebarMode = .search
        focusedField = .project
    }

    @discardableResult func openSearchResult(_ relativePath: String, line: Int?) -> Task<Void, Never> {
        guard case .open(let tree) = state, let current = currentIndex, let file = listedFiles[relativePath] else {
            return Task {}
        }
        let id = openTabs[current].id
        let search = MarkdownFindSearch(query: projectSearch.text, matchCase: projectSearch.matchCase,
                                        usesRegularExpression: projectSearch.usesRegularExpression,
                                        mode: MarkdownFindMode(rawValue: projectSearch.mode.rawValue) ?? .contains)
        let matchIndex = line.map { matchCount(beforeLine: $0, in: relativePath) }
        expandedFolders.formUnion(Self.folders(holding: relativePath))
        beforeLastSelect = nil
        openTabs[current].findBar.search = search
        openTabs[current].findBar.isShown = true
        let reading = showInCurrentTab(.file(file), tree: tree)
        return find(search, matchIndex: matchIndex, after: reading, showing: .file(file), inTab: id)
    }

    /// Once a tab's item has loaded, while the tab still shows it and its find bar still shows `search`, finds `search`
    /// in its page and makes a match current (`find(_:in:)`); a page that hasn't loaded yet does so once it has (12.6,
    /// 15.6, 15.7). A double-click that puts the bar back as it was (10.4), or a later search, leaves this one unfound.
    func find(_ search: MarkdownFindSearch, matchIndex: Int?, after loading: Task<Void, Never>,
                      showing item: ShownItem, inTab id: ViewerTab.ID) -> Task<Void, Never> {
        Task {
            await loading.value
            guard !hasClosed, let index = index(ofTab: id), openTabs[index].shown == item,
                  openTabs[index].findBar.isShown, openTabs[index].findBar.search == search,
                  let document = Self.document(of: openTabs[index].detail)
            else { return }
            let result = ResultToFind(document: document, search: search, matchIndex: matchIndex)
            guard let page = pages[id]?.page else {
                pendingResults[id] = result
                return
            }
            await find(result, in: page)
        }
    }

    /// The document a tab's page shows for its detail, or nil for a message.
    private static func document(of detail: ViewerDetail) -> MarkdownDocument? {
        switch detail {
        case .document(let document): document
        case .folder(let page): ViewerFolderPageMarkdown.document(for: page)
        case .evidenceFile(let file): ViewerEvidencePageMarkdown.document(for: file)
        case .message: nil
        }
    }

    /// Searches every listed file, in the sidebar's order, for the project search. A search still running is
    /// cancelled, and only the newest search's results show; those shown stay until they come. A search that can't
    /// be made, or that the searcher stopped for running too long, says so in place of the summary.
    @discardableResult func searchProject() -> Task<Void, Never> {
        searchTask?.cancel()
        searchTask = nil
        searchNumber += 1
        guard case .open = state, !projectSearch.text.isEmpty, !hasClosed else {
            projectSearchResults = []
            projectSearchSummary = ""
            projectSearchError = nil
            return Task {}
        }
        let number = searchNumber
        let query = projectSearch
        let files = filesInListOrder
        let task = Task {
            do throws(ProjectSearchError) {
                let results = try await searcher.search(query, in: files)
                guard number == searchNumber else { return }
                projectSearchResults = results
                projectSearchSummary = Self.summary(of: results)
                projectSearchError = nil
            } catch {
                let message: String? = switch error {
                case .invalidPattern: "Invalid regular expression"
                case .tooSlow: "Search took too long"
                case .cancelled: nil
                }
                guard number == searchNumber, let message else { return }
                projectSearchResults = []
                projectSearchSummary = ""
                projectSearchError = message
            }
        }
        searchTask = task
        return task
    }

    /// "N match(es) in M file(s)", or "No matches".
    private static func summary(of results: [ProjectSearchFileResult]) -> String {
        let matches = results.reduce(0) { sum, result in sum + result.lines.reduce(0) { $0 + $1.matches.count } }
        guard matches > 0 else { return "No matches" }
        return "\(matches) \(matches == 1 ? "match" : "matches") in \(results.count) "
            + (results.count == 1 ? "file" : "files")
    }

    /// How many matches the results hold in a file's lines before `line`: the index of that line's first match.
    private func matchCount(beforeLine line: Int, in relativePath: String) -> Int {
        guard let result = projectSearchResults.first(where: { $0.file.relativePath == relativePath }) else { return 0 }
        return result.lines.filter { $0.number < line }.reduce(0) { $0 + $1.matches.count }
    }

    /// Shows a clicked result's document in its tab's page and finds the search there, making current the clicked
    /// line's first match, or the last match when the page has fewer, or the first match for a file's row.
    func find(_ result: ResultToFind, in page: any MarkdownFinding) async {
        await page.show(result.document)
        let found = await page.find(result.search)
        guard found.count > 0 else { return }
        if let matchIndex = result.matchIndex {
            _ = await page.selectMatch(min(matchIndex, found.count - 1))
        } else if found.current != 0 {
            _ = await page.selectMatch(0)
        }
    }
}

/// A clicked search result to find in its tab's page: the document, the search, and the match to make current, or
/// nil for the first.
struct ResultToFind {
    let document: MarkdownDocument
    let search: MarkdownFindSearch
    let matchIndex: Int?
}

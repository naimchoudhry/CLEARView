// clear-implements: viewer-window#12.6
// clear-implements: viewer-window#13.1
// clear-implements: viewer-window#13.2
// clear-implements: viewer-window#13.3
// clear-implements: viewer-window#13.4
// clear-implements: viewer-window#13.5
// clear-implements: viewer-window#13.6
// clear-implements: viewer-window#13.7
// clear-implements: viewer-window#13.8
// clear-implements: viewer-window#15.6
// clear-implements: viewer-window#15.7
import MarkdownViewContract
import ViewerWindowContract

/// Each tab's find bar, and asking the tab's page to find.
extension ViewerModel {
    var findBar: ViewerFindBar {
        currentTab?.findBar ?? .hiddenAndEmpty
    }

    var findMatchDescription: String {
        let bar = findBar
        if let error = bar.result.error { return error }
        guard !bar.search.query.isEmpty else { return "" }
        let count = bar.result.count
        guard count > 0 else { return "No matches" }
        if let current = bar.result.current { return "\(current + 1) of \(count)" }
        return count == 1 ? "1 match" : "\(count) matches"
    }

    @discardableResult func toggleFindBar() -> Task<Void, Never> {
        guard let current = currentIndex else { return Task {} }
        return openTabs[current].findBar.isShown ? hideFindBar() : showFindBar(at: current)
    }

    @discardableResult func hideFindBar() -> Task<Void, Never> {
        guard let current = currentIndex, openTabs[current].findBar.isShown else { return Task {} }
        let id = openTabs[current].id
        openTabs[current].findBar.isShown = false
        openTabs[current].findBar.result = .none
        pendingResults[id] = nil
        if focusedField == .find { focusedField = nil }
        return askPage(ofTab: id) { page in _ = await page.find(nil) }
    }

    @discardableResult func setFindSearch(_ search: MarkdownFindSearch) -> Task<Void, Never> {
        guard let current = currentIndex, openTabs[current].findBar.search != search else { return Task {} }
        let id = openTabs[current].id
        openTabs[current].findBar.search = search
        pendingResults[id] = nil
        guard openTabs[current].findBar.isShown else { return Task {} }
        return askPage(ofTab: id) { page in _ = await page.find(search) }
    }

    func setFindWrapsAround(_ wrapsAround: Bool) {
        guard let current = currentIndex else { return }
        openTabs[current].findBar.wrapsAround = wrapsAround
    }

    @discardableResult func findNext() -> Task<Void, Never> {
        moveToMatch(by: 1)
    }

    @discardableResult func findPrevious() -> Task<Void, Never> {
        moveToMatch(by: -1)
    }

    @discardableResult func pageDidLoad(_ finder: any MarkdownFinding, inTab id: ViewerTab.ID) -> Task<Void, Never> {
        guard !hasClosed, let index = index(ofTab: id) else { return Task {} }
        pages[id] = PageReference(page: finder)
        if let result = pendingResults.removeValue(forKey: id) {
            return Task { await find(result, in: finder) }
        }
        let bar = openTabs[index].findBar
        guard bar.isShown, !bar.search.query.isEmpty else { return Task {} }
        return Task { _ = await finder.find(bar.search) }
    }

    func pageDidFind(_ result: MarkdownFindResult, inTab id: ViewerTab.ID) {
        guard !hasClosed, let index = index(ofTab: id), openTabs[index].findBar.isShown else { return }
        openTabs[index].findBar.result = result
    }

    /// Shows the bar, gives its field keyboard focus, and searches the page for the query it holds.
    private func showFindBar(at index: Int) -> Task<Void, Never> {
        openTabs[index].findBar.isShown = true
        focusedField = .find
        let search = openTabs[index].findBar.search
        guard !search.query.isEmpty else { return Task {} }
        return askPage(ofTab: openTabs[index].id) { page in _ = await page.find(search) }
    }

    /// Find Next (+1) and Find Previous (-1): the next or previous match, or with no current match the first or the
    /// last; past either end, round to the other while Wrap Around is on. A hidden bar is shown instead.
    private func moveToMatch(by step: Int) -> Task<Void, Never> {
        guard let current = currentIndex else { return Task {} }
        let bar = openTabs[current].findBar
        guard bar.isShown else { return showFindBar(at: current) }
        let count = bar.result.count
        guard count > 0 else { return Task {} }
        var target = step > 0 ? 0 : count - 1
        if let match = bar.result.current {
            target = match + step
            if !(0..<count).contains(target) {
                guard bar.wrapsAround else { return Task {} }
                target = (target + count) % count
            }
        }
        return askPage(ofTab: openTabs[current].id) { page in _ = await page.selectMatch(target) }
    }

    /// Asks the tab's page, if it has loaded; a page that loads later is searched then.
    func askPage(ofTab id: ViewerTab.ID, _ request: @escaping @MainActor (any MarkdownFinding) async -> Void)
        -> Task<Void, Never>
    {
        guard let page = pages[id]?.page else { return Task {} }
        return Task { await request(page) }
    }
}

/// A tab's page, held weakly: the tab's view owns it.
struct PageReference {
    weak var page: (any MarkdownFinding)?
}

extension ViewerFindBar {
    /// A new tab's find bar: hidden, with an empty query, Match Case and Regular Expression off, Contains, Wrap Around
    /// on, and no result.
    static let hiddenAndEmpty = ViewerFindBar(isShown: false, search: MarkdownFindSearch(query: ""), wrapsAround: true,
                                              result: .none)
}

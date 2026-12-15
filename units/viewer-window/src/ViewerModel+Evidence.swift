// clear-implements: viewer-window#10.4
// clear-implements: viewer-window#15.1
// clear-implements: viewer-window#15.6
// clear-implements: viewer-window#15.7
// clear-implements: viewer-window#15.11
// clear-implements: viewer-window#16.5
// clear-implements: viewer-window#18.6
// clear-implements: viewer-window#18.8
import EvidenceContract
import MarkdownViewContract
import ProjectFilesContract
import ViewerWindowContract

/// The Evidence section: the project's evidence index, which of its rows are open, and a test's or clause's file shown
/// in a tab.
extension ViewerModel {
    func setEvidenceRow(_ id: String, expanded: Bool) {
        if expanded {
            expandedEvidence.insert(id)
        } else {
            expandedEvidence.remove(id)
        }
    }

    @discardableResult func showEvidence(_ row: ViewerEvidenceRow) -> Task<Void, Never> {
        guard let target = evidenceTarget(row) else { return Task {} }
        return showInCurrentTab(target)
    }

    @discardableResult func openEvidenceInNewTab(_ row: ViewerEvidenceRow) -> Task<Void, Never> {
        guard let target = evidenceTarget(row) else { return Task {} }
        return openInNewTab(target)
    }

    @discardableResult func openEvidenceInNewTabFromDoubleClick(_ row: ViewerEvidenceRow) -> Task<Void, Never> {
        guard let target = evidenceTarget(row) else { return Task {} }
        return openInNewTabFromDoubleClick(target)
    }

    /// Shows an Evidence row or a task in the current tab, its find bar holding the target's search, if it has one
    /// (15.6, 15.7, 16.5).
    func showInCurrentTab(_ target: EvidenceTarget) -> Task<Void, Never> {
        guard case .open(let tree) = state, let current = currentIndex else { return Task {} }
        let before = TabContent(tab: openTabs[current])
        let id = openTabs[current].id
        if let search = target.search {
            openTabs[current].findBar.search = search
            openTabs[current].findBar.isShown = true
        }
        let loading = showInCurrentTab(target.item, tree: tree)
        beforeLastSelect = before
        guard let search = target.search else { return loading }
        return find(search, matchIndex: nil, after: loading, showing: target.item, inTab: id)
    }

    /// Opens an Evidence row or a task in a new tab after the current one (10.4, 15.6, 15.7, 16.5).
    func openInNewTab(_ target: EvidenceTarget) -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex else { return Task {} }
        return openInNewTab(target, after: current, detail: placeholder(for: target.item, shownIn: openTabs[current]))
    }

    /// A double-click on an Evidence row or a task, whose first click showed it in the current tab: that tab shows
    /// again what it showed before, and the target opens in a new tab (10.4).
    func openInNewTabFromDoubleClick(_ target: EvidenceTarget) -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex else { return Task {} }
        let tab = openTabs[current]
        let detail = placeholder(for: target.item, shownIn: tab)
        // The double-click's first click showed the row in this tab: it shows again what it showed before, its find
        // bar too, which the click may have shown with the row's search.
        if let before = beforeLastSelect, before.tabID == tab.id, tab.shown == target.item {
            openTabs[current].shown = before.shown
            openTabs[current].detail = before.detail
            if openTabs[current].findBar != before.findBar {
                openTabs[current].findBar = before.findBar
                pendingResults[tab.id] = nil
                let bar = before.findBar
                _ = askPage(ofTab: tab.id) { page in _ = await page.find(bar.isShown ? bar.search : nil) }
            }
        }
        return openInNewTab(target, after: current, detail: detail)
    }

    /// Reads the opened project's evidence index, or its main checkout's (18.6), showing that it is reading only until it has first been read, and
    /// then what it read last until the newest reading is in (15.1, 15.11).
    @discardableResult func readEvidence() -> Task<Void, Never> {
        guard !hasClosed, let folder = sectionsFolder else { return Task {} }
        evidenceTask?.cancel()
        evidenceNumber += 1
        let number = evidenceNumber
        if evidence == .notRead {
            evidence = .reading
        }
        let task = Task {
            let read: ViewerEvidence
            do throws(EvidenceError) {
                read = .read(try await evidenceReader.index(of: folder))
            } catch {
                read = .failed(ViewerMessages.cantReadEvidence(error))
            }
            guard number == evidenceNumber else { return }
            evidence = read
        }
        evidenceTask = task
        return task
    }

    /// Drops the evidence read for the tree that was open, and any reading still under way.
    func forgetEvidence() {
        evidenceTask?.cancel()
        evidenceTask = nil
        evidenceNumber += 1
        evidence = .notRead
    }

    /// What a row of the Evidence list shows: a test's file's page with its `func` line found, or its spec's
    /// `requirements.md` with a clause's `[<id>]` found (15.6, 15.7); nothing while the section shows the main
    /// checkout's, for reading (18.8).
    private func evidenceTarget(_ row: ViewerEvidenceRow) -> EvidenceTarget? {
        guard isCLEARProject else { return nil }
        switch row {
        case .test(let test):
            return EvidenceTarget(item: .evidence(test.file),
                                  search: test.function.map { MarkdownFindSearch(query: "func \($0)") })
        case .clause(let spec, let id):
            return requirementsFile(of: spec).map { EvidenceTarget(item: .file($0), search: MarkdownFindSearch(query: "[\(id)]")) }
        case .spec(let spec):
            return requirementsFile(of: spec).map { EvidenceTarget(item: .file($0), search: nil) }
        }
    }

    /// A spec's `requirements.md`, from the evidence index read last, while the tree lists it.
    func requirementsFile(of spec: String) -> ProjectFile? {
        guard case .read(let index) = evidence, let found = index.specs.first(where: { $0.name == spec }) else {
            return nil
        }
        return listedFiles[found.requirementsPath]
    }

    /// Opens an Evidence row in a new tab after the current one, its find bar holding the row's search, if it has one.
    private func openInNewTab(_ target: EvidenceTarget, after current: Int, detail: ViewerDetail) -> Task<Void, Never> {
        let id = addTab(showing: target.item, detail: detail, at: current + 1)
        if let search = target.search, let index = index(ofTab: id) {
            openTabs[index].findBar.search = search
            openTabs[index].findBar.isShown = true
        }
        let loading = makeCurrent(id)
        guard let search = target.search else { return loading }
        return find(search, matchIndex: nil, after: loading, showing: target.item, inTab: id)
    }
}

/// What a row of the Evidence list shows, and the search its find bar gets, or nil to leave the bar as it is.
struct EvidenceTarget {
    let item: ShownItem
    let search: MarkdownFindSearch?
}

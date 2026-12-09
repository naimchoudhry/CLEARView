// clear-implements: viewer-window#10.3
// clear-implements: viewer-window#10.4
// clear-implements: viewer-window#10.5
// clear-implements: viewer-window#10.6
// clear-implements: viewer-window#10.7
// clear-implements: viewer-window#10.8
// clear-implements: viewer-window#10.12
// clear-implements: viewer-window#10.13
// clear-implements: viewer-window#10.14
// clear-implements: viewer-window#10.15
// clear-implements: viewer-window#13.1
// clear-implements: viewer-window#15.17
import ViewerWindowContract

/// The window's tabs: adding, choosing, moving and closing them, and making one current.
extension ViewerModel {
    var tabs: [ViewerTab] {
        openTabs.map { tab in
            ViewerTab(id: tab.id, relativePath: tab.shown?.relativePath,
                      title: tab.shown?.relativePath ?? "No File", detail: tab.detail)
        }
    }

    var currentIndex: Int? {
        openTabs.firstIndex { $0.id == currentTabID }
    }

    var currentTab: OpenTab? {
        currentIndex.map { openTabs[$0] }
    }

    func index(ofTab id: ViewerTab.ID) -> Int? {
        openTabs.firstIndex { $0.id == id }
    }

    @discardableResult func newTab() -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex else { return Task {} }
        let tab = openTabs[current]
        return makeCurrent(addTab(showing: tab.shown, detail: tab.detail, at: current + 1))
    }

    @discardableResult func openInNewTab(_ relativePath: String) -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex, let item = listedItem(relativePath) else {
            return Task {}
        }
        return makeCurrent(addTab(showing: item, detail: placeholder(for: item, shownIn: openTabs[current]),
                                  at: current + 1))
    }

    @discardableResult func openInNewTabFromDoubleClick(_ relativePath: String) -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex, let item = listedItem(relativePath) else {
            return Task {}
        }
        let tab = openTabs[current]
        let detail = placeholder(for: item, shownIn: tab)
        // The double-click's first click showed the item in this tab: it shows again what it showed before.
        if let before = beforeLastSelect, before.tabID == tab.id, tab.shown == item {
            openTabs[current].shown = before.shown
            openTabs[current].detail = before.detail
        }
        return makeCurrent(addTab(showing: item, detail: detail, at: current + 1))
    }

    @discardableResult func selectTab(_ id: ViewerTab.ID) -> Task<Void, Never> {
        guard id != currentTabID, index(ofTab: id) != nil else { return Task {} }
        return makeCurrent(id)
    }

    @discardableResult func closeTab(_ id: ViewerTab.ID) -> Task<Void, Never> {
        guard openTabs.count > 1, let index = index(ofTab: id) else { return Task {} }
        openTabs.remove(at: index)
        pages[id] = nil
        pendingResults[id] = nil
        if beforeLastSelect?.tabID == id { beforeLastSelect = nil }
        guard id == currentTabID else { return Task {} }
        return makeCurrent(openTabs[min(index, openTabs.count - 1)].id)
    }

    func moveTab(_ id: ViewerTab.ID, to index: Int) {
        guard let from = self.index(ofTab: id) else { return }
        let to = min(max(index, 0), openTabs.count - 1)
        guard to != from else { return }
        openTabs.insert(openTabs.remove(at: from), at: to)
    }

    @discardableResult func closeOtherTabs(_ id: ViewerTab.ID) -> Task<Void, Never> {
        guard openTabs.count > 1, let index = index(ofTab: id) else { return Task {} }
        for tab in openTabs where tab.id != id {
            pages[tab.id] = nil
            pendingResults[tab.id] = nil
        }
        if let tabID = beforeLastSelect?.tabID, tabID != id { beforeLastSelect = nil }
        openTabs = [openTabs[index]]
        guard id != currentTabID else { return Task {} }
        return makeCurrent(id)
    }

    func movedTab(_ id: ViewerTab.ID) -> ViewerMovedTab? {
        guard !hasClosed, openTabs.count > 1, let openedURL, let index = index(ofTab: id) else { return nil }
        let shown = openTabs[index].shown
        return ViewerMovedTab(url: openedURL, relativePath: shown?.relativePath, isEvidenceFile: shown?.isEvidence == true)
    }

    @discardableResult func showNextTab() -> Task<Void, Never> {
        showTab(after: 1)
    }

    @discardableResult func showPreviousTab() -> Task<Void, Never> {
        showTab(after: -1)
    }

    private func showTab(after offset: Int) -> Task<Void, Never> {
        guard openTabs.count > 1, let current = currentIndex else { return Task {} }
        return makeCurrent(openTabs[(current + offset + openTabs.count) % openTabs.count].id)
    }

    /// Adds a tab showing a file, a folder or an evidence file, or none of them; a new tab gets an id no tab of the
    /// window has had.
    func addTab(showing item: ShownItem?, detail: ViewerDetail, at index: Int) -> ViewerTab.ID {
        let id = nextTabID
        nextTabID += 1
        openTabs.insert(OpenTab(id: id, shown: item, detail: detail), at: index)
        return id
    }

    /// What a new tab shows until its file has been read or its folder's page made: what the current tab shows, if it
    /// shows the same file or folder.
    func placeholder(for item: ShownItem, shownIn tab: OpenTab) -> ViewerDetail {
        guard tab.shown != item else { return tab.detail }
        return switch item {
        case .file(let file): .message(ViewerMessages.opening(file.url))
        case .folder(let folder): .message(ViewerMessages.opening(named: folder.name))
        case .evidence(let path): .message(ViewerMessages.opening(named: Self.name(of: path)))
        }
    }

    /// Makes a tab current: reads its file again, or makes its folder's page again, and shows it; watches its file in
    /// place of the file of the tab that was current; and opens the folders that hold a listed file or folder, so its
    /// row shows selected.
    func makeCurrent(_ id: ViewerTab.ID) -> Task<Void, Never> {
        guard case .open(let tree) = state, let index = index(ofTab: id) else { return Task {} }
        currentTabID = id
        beforeLastSelect = nil
        let shown = openTabs[index].shown
        watch(shown)
        guard let shown else {
            cancelRead()
            openTabs[index].detail = .message(noFileMessage(tree))
            return Task {}
        }
        if !shown.isEvidence {
            expandedFolders.formUnion(Self.folders(holding: shown.relativePath))
        }
        return load(shown, intoTab: id)
    }
}

/// A tab: the file or folder it shows, what its pane shows, and its find bar.
struct OpenTab {
    let id: ViewerTab.ID
    var shown: ShownItem?
    var detail: ViewerDetail
    var findBar = ViewerFindBar.hiddenAndEmpty
}

/// What a tab showed, and its find bar.
struct TabContent {
    let tabID: ViewerTab.ID
    let shown: ShownItem?
    let detail: ViewerDetail
    let findBar: ViewerFindBar

    init(tab: OpenTab) {
        tabID = tab.id
        shown = tab.shown
        detail = tab.detail
        findBar = tab.findBar
    }
}

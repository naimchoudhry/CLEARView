// clear-implements: viewer-window#1.1
// clear-implements: viewer-window#1.2
// clear-implements: viewer-window#1.3
// clear-implements: viewer-window#2.2
// clear-implements: viewer-window#2.3
// clear-implements: viewer-window#2.4
// clear-implements: viewer-window#2.5
// clear-implements: viewer-window#3.1
// clear-implements: viewer-window#3.2
// clear-implements: viewer-window#3.3
// clear-implements: viewer-window#3.4
// clear-implements: viewer-window#3.5
// clear-implements: viewer-window#3.6
// clear-implements: viewer-window#3.7
// clear-implements: viewer-window#4.1
// clear-implements: viewer-window#5.2
// clear-implements: viewer-window#5.3
// clear-implements: viewer-window#5.4
// clear-implements: viewer-window#5.5
// clear-implements: viewer-window#5.6
// clear-implements: viewer-window#5.7
// clear-implements: viewer-window#5.8
// clear-implements: viewer-window#6.1
// clear-implements: viewer-window#6.2
// clear-implements: viewer-window#8.1
// clear-implements: viewer-window#8.2
// clear-implements: viewer-window#8.3
// clear-implements: viewer-window#8.4
// clear-implements: viewer-window#9.6
// clear-implements: viewer-window#9.10
// clear-implements: viewer-window#10.1
// clear-implements: viewer-window#10.2
// clear-implements: viewer-window#10.3
// clear-implements: viewer-window#10.4
// clear-implements: viewer-window#10.5
// clear-implements: viewer-window#10.6
// clear-implements: viewer-window#10.7
// clear-implements: viewer-window#10.8
// clear-implements: viewer-window#12.1
// clear-implements: viewer-window#12.2
// clear-implements: viewer-window#12.3
// clear-implements: viewer-window#12.4
// clear-implements: viewer-window#12.5
// clear-implements: viewer-window#12.6
// clear-implements: viewer-window#12.7
// clear-implements: viewer-window#12.8
// clear-implements: viewer-window#13.1
// clear-implements: viewer-window#13.2
// clear-implements: viewer-window#13.3
// clear-implements: viewer-window#13.4
// clear-implements: viewer-window#13.5
// clear-implements: viewer-window#13.6
// clear-implements: viewer-window#13.7
// clear-implements: viewer-window#13.8
import Foundation
import MarkdownViewContract
import Observation
import ProjectFilesContract
import ViewerWindowContract

/// One window's state: what is open, the window's tabs and what each shows, which folders are open, the project
/// search, and each tab's find bar.
@Observable
final class ViewerModel: ViewerModeling {
    private(set) var state: ViewerState = .nothingOpen
    private(set) var expandedFolders: Set<String> = []
    var isOpenPanelShown = false
    var alert: ViewerMessage?
    var sidebarMode: ViewerSidebarMode = .files
    var focusedField: ViewerSearchField?
    private(set) var currentTabID: ViewerTab.ID?
    private(set) var projectSearch = ProjectSearchQuery(text: "")
    private(set) var projectSearchResults: [ProjectSearchFileResult] = []
    private(set) var projectSearchSummary = ""
    private(set) var projectSearchError: String?
    /// The number of the open that has been loading for 5 seconds, which then offers Cancel (3.7).
    private var slowOpenNumber: Int?
    /// The tabs, in the tab bar's order.
    private var openTabs: [OpenTab] = []
    /// Whether Markdown Studio was installed when last checked: when the model was made, and each time a file was
    /// shown.
    private var markdownStudioIsInstalled: Bool

    @ObservationIgnored private let scanner: any ProjectScanning
    @ObservationIgnored private let reader: any ProjectFileReading
    @ObservationIgnored private let watcher: any ProjectFileWatching
    @ObservationIgnored private let editor: any ViewerFileEditing
    @ObservationIgnored private let searcher: any ProjectSearching
    @ObservationIgnored private var hasBeenAskedToOpen = false
    /// Set once the window has closed: nothing is shown after that.
    @ObservationIgnored private var hasClosed = false
    /// Each open, read and project search gets a number; a result whose number is no longer the latest is never shown.
    @ObservationIgnored private var openNumber = 0
    @ObservationIgnored private var readNumber = 0
    @ObservationIgnored private var searchNumber = 0
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var readTask: Task<Void, Never>?
    @ObservationIgnored private var watchTask: Task<Void, Never>?
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var slowOpeningTimer: Task<Void, Never>?
    @ObservationIgnored private var openedURL: URL?
    @ObservationIgnored private var accessedURL: URL?
    @ObservationIgnored private var listedFiles: [String: ProjectFile] = [:]
    @ObservationIgnored private var listedFolders: Set<String> = []
    /// The listed files as the sidebar lists them with every folder open: the order the project search goes in.
    @ObservationIgnored private var filesInListOrder: [ProjectFile] = []
    @ObservationIgnored private var nextTabID = 1
    /// Each tab's page, once it has loaded. The tab's view owns it.
    @ObservationIgnored private var pages: [ViewerTab.ID: PageReference] = [:]
    /// A search result clicked before its tab's page had loaded, to find once it has.
    @ObservationIgnored private var pendingResults: [ViewerTab.ID: ResultToFind] = [:]
    /// What the current tab showed before the latest `select`, which a double-click puts back.
    @ObservationIgnored private var beforeLastSelect: TabContent?

    init(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching,
         editor: any ViewerFileEditing, searcher: any ProjectSearching) {
        self.scanner = scanner
        self.reader = reader
        self.watcher = watcher
        self.editor = editor
        self.searcher = searcher
        markdownStudioIsInstalled = editor.isAvailable
    }

    // MARK: What the window shows

    var tabs: [ViewerTab] {
        openTabs.map { tab in
            ViewerTab(id: tab.id, relativePath: tab.file?.relativePath,
                      title: tab.file?.relativePath ?? "No File", detail: tab.detail)
        }
    }

    var selection: String? {
        currentTab?.file?.relativePath
    }

    var detail: ViewerDetail {
        currentTab?.detail ?? .message(windowMessage)
    }

    var editButton: ViewerEditButton {
        guard markdownStudioIsInstalled else { return .hidden }
        if case .document = detail { return .enabled }
        return .disabled
    }

    var isOpeningSlowly: Bool {
        guard case .loading = state else { return false }
        return slowOpenNumber == openNumber
    }

    var windowTitle: String {
        switch state {
        case .nothingOpen, .failed:
            "CLEARView"
        case .loading(let url):
            url.lastPathComponent
        case .open(let tree):
            tree.kind == .folder ? tree.name : tree.firstFile?.name ?? tree.name
        }
    }

    var windowSubtitle: String {
        guard case .open(let tree) = state, tree.kind == .folder else { return "" }
        return selection ?? ""
    }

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

    /// What the detail pane says while there are no tabs: nothing open, loading, or opening failed.
    private var windowMessage: ViewerMessage {
        switch state {
        case .nothingOpen: ViewerMessages.nothingOpen
        case .loading(let url): ViewerMessages.opening(url)
        case .failed(let url, let error): ViewerMessages.cantOpen(url, error)
        case .open(let tree): noFileMessage(tree)
        }
    }

    /// What a tab showing no file says.
    private func noFileMessage(_ tree: ProjectTree) -> ViewerMessage {
        tree.items.isEmpty ? ViewerMessages.noMarkdownFiles(openedURL ?? tree.root) : ViewerMessages.noFileSelected
    }

    private var currentIndex: Int? {
        openTabs.firstIndex { $0.id == currentTabID }
    }

    private var currentTab: OpenTab? {
        currentIndex.map { openTabs[$0] }
    }

    private func index(ofTab id: ViewerTab.ID) -> Int? {
        openTabs.firstIndex { $0.id == id }
    }

    // MARK: Opening

    func appDidFinishLaunching() {
        if !hasBeenAskedToOpen {
            isOpenPanelShown = true
        }
    }

    func showOpenPanel() {
        isOpenPanelShown = true
    }

    @discardableResult func open(_ urls: [URL]) -> Task<Void, Never> {
        guard let url = urls.first, !hasClosed else { return Task {} }
        hasBeenAskedToOpen = true
        // An item from Finder can open in a window that shows the open panel; choosing in the panel would replace it.
        isOpenPanelShown = false
        scanTask?.cancel()
        cancelRead()
        openNumber += 1
        let number = openNumber
        beginAccessing(url)
        openedURL = url
        state = .loading(url)
        watch(nil)
        openTabs = []
        currentTabID = nil
        pages = [:]
        pendingResults = [:]
        beforeLastSelect = nil
        expandedFolders = []
        listedFiles = [:]
        listedFolders = []
        filesInListOrder = []
        // The earlier tree's results go at once; the new tree is searched once it's open.
        searchProject()
        let task = Task {
            do throws(ProjectFilesError) {
                let tree = try await scanner.scan(url)
                guard number == openNumber else { return }
                await present(tree)
            } catch {
                guard number == openNumber else { return }
                state = .failed(url, error)
            }
        }
        scanTask = task
        offerCancelIfSlow(number)
        return task
    }

    /// Offers Cancel once the open numbered `number` has been loading for 5 seconds: a disk's top folder, say, can
    /// take minutes to scan (3.7).
    private func offerCancelIfSlow(_ number: Int) {
        slowOpeningTimer?.cancel()
        slowOpeningTimer = Task {
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, number == openNumber, case .loading = state else { return }
            slowOpenNumber = number
        }
    }

    func cancelOpening() {
        guard case .loading(let url) = state, !hasClosed else { return }
        scanTask?.cancel()
        scanTask = nil
        slowOpeningTimer?.cancel()
        slowOpeningTimer = nil
        // The scan may not stop at once; its result is no longer the latest, so it never shows.
        openNumber += 1
        state = .failed(url, .cancelled)
    }

    /// The opened tree, with one tab showing its first file, or none.
    private func present(_ tree: ProjectTree) async {
        state = .open(tree)
        list(tree.items)
        let first = tree.firstFile
        let id = addTab(showing: first,
                        detail: .message(first == nil ? noFileMessage(tree)
                                                      : ViewerMessages.opening(openedURL ?? tree.root)),
                        at: 0)
        currentTabID = id
        searchProject()
        guard let first else { return }
        expandedFolders = Self.folders(holding: first.relativePath)
        watch(first)
        await read(first, intoTab: id).value
    }

    // MARK: The current tab's file

    @discardableResult func select(_ relativePath: String?) -> Task<Void, Never> {
        guard case .open(let tree) = state, let current = currentIndex else { return Task {} }
        var file: ProjectFile?
        if let relativePath {
            guard let listed = listedFiles[relativePath] else { return Task {} }
            file = listed
        }
        let before = TabContent(tabID: openTabs[current].id, file: openTabs[current].file,
                                detail: openTabs[current].detail)
        let reading = showInCurrentTab(file, tree: tree)
        beforeLastSelect = before
        return reading
    }

    func setFolder(_ relativePath: String, expanded: Bool) {
        guard listedFolders.contains(relativePath) else { return }
        if expanded {
            expandedFolders.insert(relativePath)
        } else {
            expandedFolders.remove(relativePath)
        }
    }

    @discardableResult func openLinkedFile(_ relativePath: String) -> Task<Void, Never> {
        guard case .open(let tree) = state, currentIndex != nil, let file = listedFiles[relativePath] else {
            return Task {}
        }
        expandedFolders.formUnion(Self.folders(holding: relativePath))
        beforeLastSelect = nil
        return showInCurrentTab(file, tree: tree)
    }

    @discardableResult func editInMarkdownStudio() -> Task<Void, Never> {
        guard !hasClosed, editButton == .enabled, case .document(let document) = detail,
              let file = listedFiles[document.relativePath]
        else { return Task {} }
        return Task {
            do {
                try await editor.edit(file.url)
            } catch {
                alert = ViewerMessages.cantEdit(file, error)
            }
        }
    }

    func windowDidClose() {
        hasClosed = true
        for task in [scanTask, readTask, watchTask, searchTask, slowOpeningTimer] {
            task?.cancel()
        }
        scanTask = nil
        readTask = nil
        watchTask = nil
        searchTask = nil
        slowOpeningTimer = nil
        openNumber += 1
        readNumber += 1
        searchNumber += 1
        pages = [:]
        pendingResults = [:]
        accessedURL?.stopAccessingSecurityScopedResource()
        accessedURL = nil
    }

    /// Shows a listed file, or none, in the current tab: reads it now and watches it.
    private func showInCurrentTab(_ file: ProjectFile?, tree: ProjectTree) -> Task<Void, Never> {
        guard let current = currentIndex else { return Task {} }
        let id = openTabs[current].id
        openTabs[current].file = file
        pendingResults[id] = nil
        watch(file)
        guard let file else {
            cancelRead()
            openTabs[current].detail = .message(noFileMessage(tree))
            return Task {}
        }
        return read(file, intoTab: id)
    }

    /// Reads the file now into its tab; only the latest read's result is shown, and only while the tab still shows the
    /// file. Each file shown checks again whether Markdown Studio is installed.
    private func read(_ file: ProjectFile, intoTab id: ViewerTab.ID) -> Task<Void, Never> {
        cancelRead()
        let number = readNumber
        let task = Task {
            let detail: ViewerDetail
            do throws(ProjectFilesError) {
                let text = try await reader.read(file.url)
                detail = .document(MarkdownDocument(text: text, relativePath: file.relativePath))
            } catch {
                detail = .message(ViewerMessages.cantRead(file, error))
            }
            guard number == readNumber, let index = index(ofTab: id), openTabs[index].file == file else { return }
            if case .document = detail {
                markdownStudioIsInstalled = editor.isAvailable
            }
            openTabs[index].detail = detail
        }
        readTask = task
        return task
    }

    private func cancelRead() {
        readTask?.cancel()
        readNumber += 1
    }

    /// Watches the current tab's file, and only that file, reading it again each time it changes.
    private func watch(_ file: ProjectFile?) {
        watchTask?.cancel()
        watchTask = nil
        guard let file, !hasClosed else { return }
        let changes = watcher.changes(of: file.url)
        watchTask = Task { [weak self] in
            for await _ in changes {
                guard let self, let id = currentTabID, currentTab?.file == file else { return }
                await read(file, intoTab: id).value
            }
        }
    }

    // MARK: Tabs

    @discardableResult func newTab() -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex else { return Task {} }
        let shown = openTabs[current]
        return makeCurrent(addTab(showing: shown.file, detail: shown.detail, at: current + 1))
    }

    @discardableResult func openInNewTab(_ relativePath: String) -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex, let file = listedFiles[relativePath] else {
            return Task {}
        }
        return makeCurrent(addTab(showing: file, detail: placeholder(for: file, shownIn: openTabs[current]),
                                  at: current + 1))
    }

    @discardableResult func openInNewTabFromDoubleClick(_ relativePath: String) -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex, let file = listedFiles[relativePath] else {
            return Task {}
        }
        let shown = openTabs[current]
        let detail = placeholder(for: file, shownIn: shown)
        // The double-click's first click showed the file in this tab: it shows again what it showed before.
        if let before = beforeLastSelect, before.tabID == shown.id, shown.file == file {
            openTabs[current].file = before.file
            openTabs[current].detail = before.detail
        }
        return makeCurrent(addTab(showing: file, detail: detail, at: current + 1))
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

    /// Adds a tab showing a file, or none; a new tab gets an id no tab of the window has had.
    private func addTab(showing file: ProjectFile?, detail: ViewerDetail, at index: Int) -> ViewerTab.ID {
        let id = nextTabID
        nextTabID += 1
        openTabs.insert(OpenTab(id: id, file: file, detail: detail), at: index)
        return id
    }

    /// What a new tab shows until its file has been read: the file as the current tab shows it, if it's the same file.
    private func placeholder(for file: ProjectFile, shownIn tab: OpenTab) -> ViewerDetail {
        tab.file == file ? tab.detail : .message(ViewerMessages.opening(file.url))
    }

    /// Makes a tab current: reads its file again and shows it, watches it in place of the file of the tab that was
    /// current, and opens the folders that hold it, so its row shows selected.
    private func makeCurrent(_ id: ViewerTab.ID) -> Task<Void, Never> {
        guard case .open(let tree) = state, let index = index(ofTab: id) else { return Task {} }
        currentTabID = id
        beforeLastSelect = nil
        let file = openTabs[index].file
        watch(file)
        guard let file else {
            cancelRead()
            openTabs[index].detail = .message(noFileMessage(tree))
            return Task {}
        }
        expandedFolders.formUnion(Self.folders(holding: file.relativePath))
        return read(file, intoTab: id)
    }

    // MARK: Project search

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
        let reading = showInCurrentTab(file, tree: tree)
        return Task {
            await reading.value
            guard !hasClosed, let index = index(ofTab: id), openTabs[index].file == file,
                  case .document(let document) = openTabs[index].detail
            else { return }
            let result = ResultToFind(document: document, search: search, matchIndex: matchIndex)
            guard let page = pages[id]?.page else {
                pendingResults[id] = result
                return
            }
            await find(result, in: page)
        }
    }

    /// Searches every listed file, in the sidebar's order, for the project search. A search still running is
    /// cancelled, and only the newest search's results show; those shown stay until they come.
    @discardableResult private func searchProject() -> Task<Void, Never> {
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
                guard number == searchNumber, error == .invalidPattern else { return }
                projectSearchResults = []
                projectSearchSummary = ""
                projectSearchError = "Invalid regular expression"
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
    private func find(_ result: ResultToFind, in page: any MarkdownFinding) async {
        await page.show(result.document)
        let found = await page.find(result.search)
        guard found.count > 0 else { return }
        if let matchIndex = result.matchIndex {
            _ = await page.selectMatch(min(matchIndex, found.count - 1))
        } else if found.current != 0 {
            _ = await page.selectMatch(0)
        }
    }

    // MARK: Find bar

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
    private func askPage(ofTab id: ViewerTab.ID, _ request: @escaping @MainActor (any MarkdownFinding) async -> Void)
        -> Task<Void, Never>
    {
        guard let page = pages[id]?.page else { return Task {} }
        return Task { await request(page) }
    }

    // MARK: The opened tree

    private func list(_ items: [ProjectItem]) {
        for item in items {
            switch item {
            case .file(let file):
                listedFiles[file.relativePath] = file
                filesInListOrder.append(file)
            case .folder(let folder):
                listedFolders.insert(folder.relativePath)
                list(folder.items)
            }
        }
    }

    /// The folders that hold a path: `specs/a/x.md` → `specs`, `specs/a`.
    private static func folders(holding relativePath: String) -> Set<String> {
        let names = relativePath.split(separator: "/").dropLast()
        return Set(names.indices.map { names[...$0].joined(separator: "/") })
    }

    /// A URL from the open panel is security-scoped: the app may read it only while it says it is using it.
    private func beginAccessing(_ url: URL) {
        accessedURL?.stopAccessingSecurityScopedResource()
        accessedURL = url.startAccessingSecurityScopedResource() ? url : nil
    }
}

/// A tab: the file it shows, what its pane shows, and its find bar.
private struct OpenTab {
    let id: ViewerTab.ID
    var file: ProjectFile?
    var detail: ViewerDetail
    var findBar = ViewerFindBar.hiddenAndEmpty
}

/// What a tab showed.
private struct TabContent {
    let tabID: ViewerTab.ID
    let file: ProjectFile?
    let detail: ViewerDetail
}

/// A clicked search result to find in its tab's page: the document, the search, and the match to make current, or
/// nil for the first.
private struct ResultToFind {
    let document: MarkdownDocument
    let search: MarkdownFindSearch
    let matchIndex: Int?
}

/// A tab's page, held weakly: the tab's view owns it.
private struct PageReference {
    weak var page: (any MarkdownFinding)?
}

extension ViewerFindBar {
    /// A new tab's find bar: hidden, with an empty query, Match Case and Regular Expression off, Contains, Wrap Around
    /// on, and no result.
    static let hiddenAndEmpty = ViewerFindBar(isShown: false, search: MarkdownFindSearch(query: ""), wrapsAround: true,
                                              result: .none)
}

/// What the detail pane says when it has no document to show.
enum ViewerMessages {
    static let nothingOpen = ViewerMessage(title: "No Folder Open", text: "Choose a folder or a Markdown file to view.",
                                           offersOpenButton: true)
    static let noFileSelected = ViewerMessage(title: "No File Selected", text: "Select a file in the sidebar.",
                                              offersOpenButton: false)

    /// A folder or file being opened. It has no text: the pane shows it as progress.
    static func opening(_ url: URL) -> ViewerMessage {
        ViewerMessage(title: "Opening “\(url.lastPathComponent)”…", text: "", offersOpenButton: false)
    }

    /// Shown under the progress, with Cancel, once opening has taken 5 seconds (viewer-window#3.7).
    static let openingSlowly = "CLEARView is looking for Markdown files in every folder inside it. "
        + "A whole disk can take minutes."

    static func noMarkdownFiles(_ folder: URL) -> ViewerMessage {
        ViewerMessage(title: "No Markdown Files", text: "\(folder.lastPathComponent) has no .md or .markdown files.",
                      offersOpenButton: true)
    }

    static func cantOpen(_ url: URL, _ error: ProjectFilesError) -> ViewerMessage {
        let text = switch error {
        case .unreadable: "CLEARView doesn't have permission to read it."
        case .notFound: "It no longer exists."
        case .notMarkdown: "It isn't a folder or a Markdown file."
        case .cancelled: "Opening it was cancelled."
        }
        return ViewerMessage(title: "Can't Open “\(url.lastPathComponent)”", text: text, offersOpenButton: true)
    }

    static func cantRead(_ file: ProjectFile, _ error: ProjectFilesError) -> ViewerMessage {
        let text = error == .unreadable ? "CLEARView doesn't have permission to read it."
                                        : "It may have been moved or deleted since the folder was opened."
        return ViewerMessage(title: "Can't Read “\(file.name)”", text: text, offersOpenButton: false)
    }

    static func cantEdit(_ file: ProjectFile, _ error: any Error) -> ViewerMessage {
        ViewerMessage(title: "Can't Open “\(file.name)” in Markdown Studio", text: error.localizedDescription,
                      offersOpenButton: false)
    }

    /// The symbol a message shows above its title (viewer-window#7.4).
    static func symbol(for message: ViewerMessage) -> String {
        if message == nothingOpen { return "folder" }
        if message == noFileSelected { return "sidebar.left" }
        if message.title == "No Markdown Files" { return "doc.questionmark" }
        return "exclamationmark.triangle"
    }
}

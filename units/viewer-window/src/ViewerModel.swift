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
// clear-implements: viewer-window#5.5
// clear-implements: viewer-window#5.6
// clear-implements: viewer-window#5.8
// clear-implements: viewer-window#5.10
// clear-implements: viewer-window#5.11
// clear-implements: viewer-window#5.12
// clear-implements: viewer-window#5.13
// clear-implements: viewer-window#6.1
// clear-implements: viewer-window#6.3
// clear-implements: viewer-window#8.2
// clear-implements: viewer-window#8.3
// clear-implements: viewer-window#8.4
// clear-implements: viewer-window#8.5
// clear-implements: viewer-window#8.6
// clear-implements: viewer-window#8.7
// clear-implements: viewer-window#8.8
// clear-implements: viewer-window#9.6
// clear-implements: viewer-window#9.10
// clear-implements: viewer-window#10.2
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
// clear-implements: viewer-window#12.2
// clear-implements: viewer-window#12.3
// clear-implements: viewer-window#12.4
// clear-implements: viewer-window#12.5
// clear-implements: viewer-window#12.6
// clear-implements: viewer-window#12.7
// clear-implements: viewer-window#12.8
// clear-implements: viewer-window#12.11
// clear-implements: viewer-window#13.1
// clear-implements: viewer-window#13.2
// clear-implements: viewer-window#13.3
// clear-implements: viewer-window#13.4
// clear-implements: viewer-window#13.5
// clear-implements: viewer-window#13.6
// clear-implements: viewer-window#13.7
// clear-implements: viewer-window#13.8
// clear-implements: viewer-window#14.1
// clear-implements: viewer-window#15.1
// clear-implements: viewer-window#15.6
// clear-implements: viewer-window#15.7
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#15.10
// clear-implements: viewer-window#15.11
// clear-implements: viewer-window#15.13
// clear-implements: viewer-window#15.16
// clear-implements: viewer-window#15.17
// clear-implements: viewer-window#15.18
import EvidenceContract
import Foundation
import MarkdownViewContract
import Observation
import ProjectFilesContract
import ViewerWindowContract

/// One window's state: what is open, the window's tabs and the file, folder or evidence file each shows, which folders
/// are open, the project search, a CLEAR project's evidence, and each tab's find bar.
@Observable
final class ViewerModel: ViewerModeling {
    private(set) var state: ViewerState = .nothingOpen
    private(set) var expandedFolders: Set<String> = []
    var isOpenPanelShown = false
    var alert: ViewerMessage?
    var focusedField: ViewerSearchField?
    private(set) var evidence: ViewerEvidence = .notRead
    private(set) var expandedEvidence: Set<String> = []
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
    /// Whether Xcode was installed when last checked: when the model was made, and each time an evidence file was shown.
    private var xcodeIsInstalled: Bool
    /// The section the sidebar's control last chose; while it is Evidence and the tree has no Evidence section, the
    /// sidebar shows Files.
    private var chosenSidebarMode: ViewerSidebarMode = .files

    @ObservationIgnored private let scanner: any ProjectScanning
    @ObservationIgnored private let reader: any ProjectFileReading
    @ObservationIgnored private let watcher: any ProjectFileWatching
    @ObservationIgnored private let editor: any ViewerFileEditing
    @ObservationIgnored private let searcher: any ProjectSearching
    @ObservationIgnored private let revealer: any ViewerFileRevealing
    @ObservationIgnored private let evidenceReader: any EvidenceReading
    @ObservationIgnored private let xcode: any ViewerFileEditing
    @ObservationIgnored private var hasBeenAskedToOpen = false
    /// Set once the window has closed: nothing is shown after that.
    @ObservationIgnored private var hasClosed = false
    /// Each open, read and project search gets a number; a result whose number is no longer the latest is never shown.
    @ObservationIgnored private var openNumber = 0
    @ObservationIgnored private var readNumber = 0
    @ObservationIgnored private var searchNumber = 0
    @ObservationIgnored private var evidenceNumber = 0
    @ObservationIgnored private var scanTask: Task<Void, Never>?
    @ObservationIgnored private var readTask: Task<Void, Never>?
    @ObservationIgnored private var watchTask: Task<Void, Never>?
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var evidenceTask: Task<Void, Never>?
    @ObservationIgnored private var slowOpeningTimer: Task<Void, Never>?
    @ObservationIgnored private var openedURL: URL?
    @ObservationIgnored private var accessedURL: URL?
    @ObservationIgnored private var listedFiles: [String: ProjectFile] = [:]
    @ObservationIgnored private var listedFolders: [String: ProjectFolder] = [:]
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
         editor: any ViewerFileEditing, searcher: any ProjectSearching, revealer: any ViewerFileRevealing,
         evidence: any EvidenceReading, xcode: any ViewerFileEditing) {
        self.scanner = scanner
        self.reader = reader
        self.watcher = watcher
        self.editor = editor
        self.searcher = searcher
        self.revealer = revealer
        evidenceReader = evidence
        self.xcode = xcode
        markdownStudioIsInstalled = editor.isAvailable
        xcodeIsInstalled = xcode.isAvailable
    }

    // MARK: What the window shows

    var tabs: [ViewerTab] {
        openTabs.map { tab in
            ViewerTab(id: tab.id, relativePath: tab.shown?.relativePath,
                      title: tab.shown?.relativePath ?? "No File", detail: tab.detail)
        }
    }

    var selection: String? {
        currentTab?.shown?.relativePath
    }

    var detail: ViewerDetail {
        currentTab?.detail ?? .message(windowMessage)
    }

    /// Hidden while an evidence file's page is shown, which Open in Xcode replaces (8.8).
    var editButton: ViewerEditButton {
        guard markdownStudioIsInstalled else { return .hidden }
        switch detail {
        case .document(let document): return isEvidence(document.relativePath) ? .hidden : .enabled
        case .evidenceFile: return .hidden
        case .message, .folder: return .disabled
        }
    }

    /// Shown only while an evidence file's page is shown (15.9).
    var xcodeButton: ViewerEditButton {
        guard case .evidenceFile = detail else { return .hidden }
        return xcodeIsInstalled ? .enabled : .disabled
    }

    /// Evidence is offered only while the opened tree lists `clear/rules.md` (12.11).
    var sidebarModes: [ViewerSidebarMode] {
        isCLEARProject ? [.files, .evidence, .search] : [.files, .search]
    }

    /// Choosing a section the sidebar doesn't offer changes nothing; choosing Evidence reads the index again (12.11,
    /// 15.11).
    var sidebarMode: ViewerSidebarMode {
        get {
            sidebarModes.contains(chosenSidebarMode) ? chosenSidebarMode : .files
        }
        set {
            guard sidebarModes.contains(newValue) else { return }
            chosenSidebarMode = newValue
            if newValue == .evidence {
                readEvidence()
            }
        }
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

    /// What a tab showing neither a file nor a folder says.
    private func noFileMessage(_ tree: ProjectTree) -> ViewerMessage {
        tree.items.isEmpty ? ViewerMessages.noMarkdownFiles(openedURL ?? tree.root) : ViewerMessages.noFileSelected
    }

    /// Whether the opened tree is a CLEAR project's: its folders' pages say what they are for (14.5).
    private var isCLEARProject: Bool {
        if case .open(let tree) = state { ViewerFolderSymbol.isCLEARProject(tree) } else { false }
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
        guard let url = urls.first else { return Task {} }
        return open(url, showing: nil, isEvidenceFile: false)
    }

    @discardableResult func open(_ movedTab: ViewerMovedTab) -> Task<Void, Never> {
        open(movedTab.url, showing: movedTab.relativePath, isEvidenceFile: movedTab.isEvidenceFile)
    }

    /// Opens a folder or file, its one tab showing the evidence file at `relativePath`, its page or why it can't be
    /// read, or the listed file or folder at `relativePath`, if there is one, or else the first file (3.1, 4.1, 10.14,
    /// 15.17).
    private func open(_ url: URL, showing relativePath: String?, isEvidenceFile: Bool) -> Task<Void, Never> {
        guard !hasClosed else { return Task {} }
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
        listedFolders = [:]
        filesInListOrder = []
        // The earlier tree's results and evidence go at once; the new tree is searched once it's open.
        searchProject()
        forgetEvidence()
        let task = Task {
            do throws(ProjectFilesError) {
                let tree = try await scanner.scan(url)
                guard number == openNumber else { return }
                var evidenceFile: Result<EvidenceFile, EvidenceError>?
                if isEvidenceFile, let relativePath {
                    evidenceFile = await readEvidenceFile(relativePath, in: tree)
                    guard number == openNumber else { return }
                }
                await present(tree, showing: relativePath, evidenceFile: evidenceFile)
            } catch {
                guard number == openNumber else { return }
                state = .failed(url, error)
                leaveEvidenceIfNotOffered()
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
        leaveEvidenceIfNotOffered()
    }

    /// Reads the evidence file at `relativePath` for a tab moved to this window: none can be read once the folder is
    /// no longer a CLEAR project (15.17, 15.18).
    private func readEvidenceFile(_ relativePath: String, in tree: ProjectTree) async
        -> Result<EvidenceFile, EvidenceError> {
        guard ViewerFolderSymbol.isCLEARProject(tree) else { return .failure(.notACLEARProject) }
        do throws(EvidenceError) {
            return .success(try await evidenceReader.file(relativePath, in: tree.root))
        } catch {
            return .failure(error)
        }
    }

    /// The opened tree, with one tab showing the evidence file at `relativePath`, its page or why it can't be read, and
    /// watching it; or the listed file or folder at `relativePath`, if there is one, or else its first file, or nothing.
    private func present(_ tree: ProjectTree, showing relativePath: String?,
                         evidenceFile: Result<EvidenceFile, EvidenceError>?) async {
        state = .open(tree)
        list(tree.items)
        leaveEvidenceIfNotOffered()
        if sidebarMode == .evidence {
            readEvidence()
        }
        if let evidenceFile, let relativePath {
            let detail: ViewerDetail
            switch evidenceFile {
            case .success(let file):
                xcodeIsInstalled = xcode.isAvailable
                detail = .evidenceFile(file)
            case .failure(let error):
                // The tab keeps the file's path, so its title names the file it can't read (15.17).
                detail = .message(ViewerMessages.cantReadEvidenceFile(relativePath, error))
            }
            currentTabID = addTab(showing: .evidence(relativePath), detail: detail, at: 0)
            watch(.evidence(relativePath))
            searchProject()
            return
        }
        let shown = relativePath.flatMap(listedItem) ?? tree.firstFile.map(ShownItem.file)
        let id = addTab(showing: shown,
                        detail: .message(shown == nil ? noFileMessage(tree)
                                                      : ViewerMessages.opening(openedURL ?? tree.root)),
                        at: 0)
        currentTabID = id
        searchProject()
        guard let shown else { return }
        expandedFolders = Self.folders(holding: shown.relativePath)
        watch(shown)
        await load(shown, intoTab: id).value
    }

    // MARK: The current tab's file or folder

    @discardableResult func select(_ relativePath: String?) -> Task<Void, Never> {
        guard case .open(let tree) = state, let current = currentIndex else { return Task {} }
        var item: ShownItem?
        if let relativePath {
            guard let listed = listedItem(relativePath) else { return Task {} }
            item = listed
        }
        let before = TabContent(tab: openTabs[current])
        let showing = showInCurrentTab(item, tree: tree)
        beforeLastSelect = before
        return showing
    }

    func setFolder(_ relativePath: String, expanded: Bool) {
        guard listedFolders[relativePath] != nil else { return }
        if expanded {
            expandedFolders.insert(relativePath)
        } else {
            expandedFolders.remove(relativePath)
        }
    }

    @discardableResult func openLinkedFile(_ relativePath: String) -> Task<Void, Never> {
        guard case .open(let tree) = state, let current = currentIndex else { return Task {} }
        if case .evidenceFile(let file) = openTabs[current].detail {
            // An evidence file's page leads only to the files it uses, from the top, with the find bar hidden (15.10).
            guard file.uses.contains(relativePath) else { return Task {} }
            beforeLastSelect = nil
            let hiding = hideFindBar()
            let showing = showInCurrentTab(.evidence(relativePath), tree: tree)
            return Task {
                await hiding.value
                await showing.value
            }
        }
        guard let item = listedItem(relativePath) else { return Task {} }
        expandedFolders.formUnion(Self.folders(holding: relativePath))
        beforeLastSelect = nil
        return showInCurrentTab(item, tree: tree)
    }

    @discardableResult func editInMarkdownStudio() -> Task<Void, Never> {
        guard !hasClosed, editButton == .enabled, case .document(let document) = detail,
              let file = listedFiles[document.relativePath]
        else { return Task {} }
        return Task {
            do {
                try await editor.edit([file.url])
            } catch {
                alert = ViewerMessages.cantEdit(file, error)
            }
        }
    }

    func showInFinder(_ relativePath: String) {
        guard !hasClosed, case .open(let tree) = state, let item = listedItem(relativePath) else { return }
        switch item {
        case .file(let file):
            revealer.reveal(file.url)
        case .folder(let folder):
            revealer.reveal(tree.root.appending(path: folder.relativePath, directoryHint: .isDirectory))
        case .evidence:
            // An evidence file's page isn't a listed item: the Files list never asks for one.
            break
        }
    }

    func editMenuItem(for relativePath: String) -> ViewerEditMenuItem {
        guard markdownStudioIsInstalled, case .open = state, let item = listedItem(relativePath) else { return .hidden }
        switch item {
        case .file(let file):
            return isEvidence(file.relativePath) ? .hidden : .editFile
        case .folder(let folder):
            // A shortcut menu leaves out what it can't do, rather than dimming it (8.5).
            return editableFiles(listedDirectlyIn: folder).isEmpty ? .hidden : .editAllFiles
        case .evidence:
            // Never listed: no evidence file is offered to Markdown Studio (15.13).
            return .hidden
        }
    }

    /// Whether a listed file is evidence, in a `units/<unit>/tests/audit` folder of a CLEAR project (evidence#4.1):
    /// whatever its type, it is the auditor's, so it is never offered to Markdown Studio (15.13).
    private func isEvidence(_ relativePath: String) -> Bool {
        guard isCLEARProject else { return false }
        let names = relativePath.split(separator: "/", omittingEmptySubsequences: false)
        return names.count > 4 && names[0] == "units" && names[2] == "tests" && names[3] == "audit"
    }

    /// The files listed directly in `folder` that Edit All Files hands to Markdown Studio: all but evidence (8.6, 15.13).
    private func editableFiles(listedDirectlyIn folder: ProjectFolder) -> [ProjectFile] {
        Self.files(listedDirectlyIn: folder).filter { !isEvidence($0.relativePath) }
    }

    @discardableResult func editInMarkdownStudio(_ relativePath: String) -> Task<Void, Never> {
        guard !hasClosed, editMenuItem(for: relativePath) != .hidden, let item = listedItem(relativePath) else {
            return Task {}
        }
        switch item {
        case .file(let file):
            return Task {
                do {
                    try await editor.edit([file.url])
                } catch {
                    alert = ViewerMessages.cantEdit(file, error)
                }
            }
        case .folder(let folder):
            // The folder's own files in one request, as Finder asks an app to open several files at once (8.7).
            let urls = editableFiles(listedDirectlyIn: folder).map(\.url)
            return Task {
                do {
                    try await editor.edit(urls)
                } catch {
                    alert = ViewerMessages.cantEditFiles(in: folder, error)
                }
            }
        case .evidence:
            return Task {}
        }
    }

    func windowDidClose() {
        hasClosed = true
        for task in [scanTask, readTask, watchTask, searchTask, evidenceTask, slowOpeningTimer] {
            task?.cancel()
        }
        scanTask = nil
        readTask = nil
        watchTask = nil
        searchTask = nil
        evidenceTask = nil
        slowOpeningTimer = nil
        openNumber += 1
        readNumber += 1
        searchNumber += 1
        evidenceNumber += 1
        pages = [:]
        pendingResults = [:]
        accessedURL?.stopAccessingSecurityScopedResource()
        accessedURL = nil
    }

    /// Shows a listed file or folder, an evidence file's page, or none of them, in the current tab: a file is read now
    /// and watched, a folder's page is made now, and an evidence file is read now.
    private func showInCurrentTab(_ item: ShownItem?, tree: ProjectTree) -> Task<Void, Never> {
        guard let current = currentIndex else { return Task {} }
        let id = openTabs[current].id
        openTabs[current].shown = item
        pendingResults[id] = nil
        watch(item)
        guard let item else {
            cancelRead()
            openTabs[current].detail = .message(noFileMessage(tree))
            return Task {}
        }
        return load(item, intoTab: id)
    }

    /// Reads a file, makes a folder's page, or reads an evidence file, now into its tab.
    private func load(_ item: ShownItem, intoTab id: ViewerTab.ID) -> Task<Void, Never> {
        switch item {
        case .file(let file): read(file, intoTab: id)
        case .folder(let folder): makePage(of: folder, intoTab: id)
        case .evidence(let path): readEvidenceFile(path, intoTab: id)
        }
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
            guard number == readNumber, let index = index(ofTab: id), openTabs[index].shown == .file(file) else {
                return
            }
            if case .document = detail {
                markdownStudioIsInstalled = editor.isAvailable
            }
            openTabs[index].detail = detail
        }
        readTask = task
        return task
    }

    /// Makes a folder's page now into its tab, reading each file it lists for its summary. As with a file, only the
    /// latest read's result is shown, and only while the tab still shows the folder (14.1).
    private func makePage(of folder: ProjectFolder, intoTab id: ViewerTab.ID) -> Task<Void, Never> {
        cancelRead()
        let number = readNumber
        let isCLEARProject = isCLEARProject
        let task = Task {
            let page = await ViewerFolderPageMaker.page(of: folder, isCLEARProject: isCLEARProject) { file in
                try? await reader.read(file.url)
            }
            guard number == readNumber, let index = index(ofTab: id), openTabs[index].shown == .folder(folder) else {
                return
            }
            openTabs[index].detail = .folder(page)
        }
        readTask = task
        return task
    }

    /// Reads an evidence file now into its tab, as `read` reads a listed file; each one shown checks again whether
    /// Xcode is installed (15.8, 15.9).
    private func readEvidenceFile(_ path: String, intoTab id: ViewerTab.ID) -> Task<Void, Never> {
        cancelRead()
        guard case .open(let tree) = state else { return Task {} }
        let number = readNumber
        let task = Task {
            let detail: ViewerDetail
            do throws(EvidenceError) {
                detail = .evidenceFile(try await evidenceReader.file(path, in: tree.root))
            } catch {
                detail = .message(ViewerMessages.cantReadEvidenceFile(path, error))
            }
            guard number == readNumber, let index = index(ofTab: id), openTabs[index].shown == .evidence(path) else {
                return
            }
            if case .evidenceFile = detail {
                xcodeIsInstalled = xcode.isAvailable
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

    /// Watches the current tab's listed file or evidence file, and only that file, reading it again each time it
    /// changes (5.8, 15.16). A folder's page watches nothing.
    private func watch(_ item: ShownItem?) {
        watchTask?.cancel()
        watchTask = nil
        guard let item, !hasClosed, let url = watchedURL(of: item) else { return }
        let changes = watcher.changes(of: url)
        watchTask = Task { [weak self] in
            for await _ in changes {
                guard let self, let id = currentTabID, currentTab?.shown == item else { return }
                await load(item, intoTab: id).value
            }
        }
    }

    /// The file a tab's item is read from, while a tree is open: a listed file's own, or an evidence file's in the
    /// opened folder; nil for a folder's page.
    private func watchedURL(of item: ShownItem) -> URL? {
        guard case .open(let tree) = state else { return nil }
        return switch item {
        case .file(let file): file.url
        case .evidence(let path): tree.root.appending(path: path, directoryHint: .notDirectory)
        case .folder: nil
        }
    }

    // MARK: Tabs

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
    private func addTab(showing item: ShownItem?, detail: ViewerDetail, at index: Int) -> ViewerTab.ID {
        let id = nextTabID
        nextTabID += 1
        openTabs.insert(OpenTab(id: id, shown: item, detail: detail), at: index)
        return id
    }

    /// What a new tab shows until its file has been read or its folder's page made: what the current tab shows, if it
    /// shows the same file or folder.
    private func placeholder(for item: ShownItem, shownIn tab: OpenTab) -> ViewerDetail {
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
    private func makeCurrent(_ id: ViewerTab.ID) -> Task<Void, Never> {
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
        let reading = showInCurrentTab(.file(file), tree: tree)
        return find(search, matchIndex: matchIndex, after: reading, showing: .file(file), inTab: id)
    }

    /// Once a tab's item has loaded, while the tab still shows it and its find bar still shows `search`, finds `search`
    /// in its page and makes a match current (`find(_:in:)`); a page that hasn't loaded yet does so once it has (12.6,
    /// 15.6, 15.7). A double-click that puts the bar back as it was (10.4), or a later search, leaves this one unfound.
    private func find(_ search: MarkdownFindSearch, matchIndex: Int?, after loading: Task<Void, Never>,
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

    // MARK: Evidence

    func setEvidenceRow(_ id: String, expanded: Bool) {
        if expanded {
            expandedEvidence.insert(id)
        } else {
            expandedEvidence.remove(id)
        }
    }

    @discardableResult func showEvidence(_ row: ViewerEvidenceRow) -> Task<Void, Never> {
        guard case .open(let tree) = state, let current = currentIndex, let target = evidenceTarget(row) else {
            return Task {}
        }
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

    @discardableResult func openEvidenceInNewTab(_ row: ViewerEvidenceRow) -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex, let target = evidenceTarget(row) else { return Task {} }
        return openInNewTab(target, after: current, detail: placeholder(for: target.item, shownIn: openTabs[current]))
    }

    @discardableResult func openEvidenceInNewTabFromDoubleClick(_ row: ViewerEvidenceRow) -> Task<Void, Never> {
        guard case .open = state, let current = currentIndex, let target = evidenceTarget(row) else { return Task {} }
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

    @discardableResult func openInXcode() -> Task<Void, Never> {
        guard !hasClosed, xcodeButton == .enabled, case .open(let tree) = state, case .evidenceFile(let file) = detail
        else { return Task {} }
        let url = tree.root.appending(path: file.path, directoryHint: .notDirectory)
        return Task {
            do {
                try await xcode.edit([url])
            } catch {
                alert = ViewerMessages.cantOpenInXcode(file, error)
            }
        }
    }

    @discardableResult func windowDidBecomeKey() -> Task<Void, Never> {
        guard !hasClosed, sidebarMode == .evidence else { return Task {} }
        return readEvidence()
    }

    /// Reads the opened project's evidence index, showing that it is reading only until it has first been read, and
    /// then what it read last until the newest reading is in (15.1, 15.11).
    @discardableResult private func readEvidence() -> Task<Void, Never> {
        guard !hasClosed, case .open(let tree) = state, isCLEARProject else { return Task {} }
        evidenceTask?.cancel()
        evidenceNumber += 1
        let number = evidenceNumber
        if evidence == .notRead {
            evidence = .reading
        }
        let task = Task {
            let read: ViewerEvidence
            do throws(EvidenceError) {
                read = .read(try await evidenceReader.index(of: tree.root))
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
    private func forgetEvidence() {
        evidenceTask?.cancel()
        evidenceTask = nil
        evidenceNumber += 1
        evidence = .notRead
    }

    /// Back to Files when Evidence was chosen and the tree now open has no Evidence section (12.11).
    private func leaveEvidenceIfNotOffered() {
        if chosenSidebarMode == .evidence, !sidebarModes.contains(.evidence) {
            chosenSidebarMode = .files
        }
    }

    /// What a row of the Evidence list shows: a test's file's page with its `func` line found, or its spec's
    /// `requirements.md` with a clause's `[<id>]` found (15.6, 15.7).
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
    private func requirementsFile(of spec: String) -> ProjectFile? {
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
                listedFolders[folder.relativePath] = folder
                list(folder.items)
            }
        }
    }

    /// The listed file or folder at a path, or nil.
    private func listedItem(_ relativePath: String) -> ShownItem? {
        if let file = listedFiles[relativePath] { return .file(file) }
        return listedFolders[relativePath].map(ShownItem.folder)
    }

    /// The files listed directly in a folder, in the sidebar's order, leaving out those in its sub-folders (8.7).
    private static func files(listedDirectlyIn folder: ProjectFolder) -> [ProjectFile] {
        folder.items.compactMap { item in
            if case .file(let file) = item { file } else { nil }
        }
    }

    /// A path's last name: `units/u/tests/audit/a/ATests.swift` → `ATests.swift`.
    static func name(of relativePath: String) -> String {
        relativePath.split(separator: "/").last.map(String.init) ?? relativePath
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

/// A tab: the file or folder it shows, what its pane shows, and its find bar.
private struct OpenTab {
    let id: ViewerTab.ID
    var shown: ShownItem?
    var detail: ViewerDetail
    var findBar = ViewerFindBar.hiddenAndEmpty
}

/// What a tab shows: a listed file, a listed folder's page, or an evidence file's page, by its path (15.8).
private enum ShownItem: Equatable {
    case file(ProjectFile)
    case folder(ProjectFolder)
    case evidence(String)

    var relativePath: String {
        switch self {
        case .file(let file): file.relativePath
        case .folder(let folder): folder.relativePath
        case .evidence(let path): path
        }
    }

    var isEvidence: Bool {
        if case .evidence = self { true } else { false }
    }
}

/// What a tab showed, and its find bar.
private struct TabContent {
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

/// What a row of the Evidence list shows, and the search its find bar gets, or nil to leave the bar as it is.
private struct EvidenceTarget {
    let item: ShownItem
    let search: MarkdownFindSearch?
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
        opening(named: url.lastPathComponent)
    }

    static func opening(named name: String) -> ViewerMessage {
        ViewerMessage(title: "Opening “\(name)”…", text: "", offersOpenButton: false)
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

    static func cantEditFiles(in folder: ProjectFolder, _ error: any Error) -> ViewerMessage {
        ViewerMessage(title: "Can't Open the Files in “\(folder.name)” in Markdown Studio",
                      text: error.localizedDescription, offersOpenButton: false)
    }

    /// Why the Evidence section can't list the evidence (15.1).
    static func cantReadEvidence(_ error: EvidenceError) -> ViewerMessage {
        ViewerMessage(title: "Can't Read the Evidence", text: reason(error), offersOpenButton: false)
    }

    static func cantReadEvidenceFile(_ relativePath: String, _ error: EvidenceError) -> ViewerMessage {
        ViewerMessage(title: "Can't Read “\(ViewerModel.name(of: relativePath))”", text: reason(error),
                      offersOpenButton: false)
    }

    static func cantOpenInXcode(_ file: EvidenceFile, _ error: any Error) -> ViewerMessage {
        ViewerMessage(title: "Can't Open “\(ViewerModel.name(of: file.path))” in Xcode", text: error.localizedDescription,
                      offersOpenButton: false)
    }

    private static func reason(_ error: EvidenceError) -> String {
        switch error {
        case .notACLEARProject: "The folder no longer holds clear/rules.md."
        case .notAnEvidenceFile: "It isn't in a units/<unit>/tests/audit folder."
        case .unreadable(let reason): reason
        }
    }

    /// The symbol a message shows above its title (viewer-window#7.4).
    static func symbol(for message: ViewerMessage) -> String {
        if message == nothingOpen { return "folder" }
        if message == noFileSelected { return "sidebar.left" }
        if message.title == "No Markdown Files" { return "doc.questionmark" }
        return "exclamationmark.triangle"
    }
}

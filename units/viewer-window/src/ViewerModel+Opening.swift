// clear-implements: viewer-window#1.1
// clear-implements: viewer-window#1.2
// clear-implements: viewer-window#2.2
// clear-implements: viewer-window#2.3
// clear-implements: viewer-window#2.4
// clear-implements: viewer-window#3.1
// clear-implements: viewer-window#3.2
// clear-implements: viewer-window#3.3
// clear-implements: viewer-window#3.4
// clear-implements: viewer-window#3.5
// clear-implements: viewer-window#3.6
// clear-implements: viewer-window#3.7
// clear-implements: viewer-window#4.1
// clear-implements: viewer-window#5.8
// clear-implements: viewer-window#9.10
// clear-implements: viewer-window#10.14
// clear-implements: viewer-window#10.15
// clear-implements: viewer-window#12.7
// clear-implements: viewer-window#12.15
// clear-implements: viewer-window#15.1
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#15.16
// clear-implements: viewer-window#15.17
// clear-implements: viewer-window#15.18
// clear-implements: viewer-window#16.16
// clear-implements: viewer-window#16.24
// clear-implements: viewer-window#18.1
import EvidenceContract
import Foundation
import ProjectFilesContract
import ViewerWindowContract

/// Opening a folder or file, at launch, from the open panel or Finder, or for a tab moved from another window; offering
/// Cancel when it is slow; and showing the opened tree in one tab.
extension ViewerModel {
    var isOpeningSlowly: Bool {
        guard case .loading = state else { return false }
        return slowOpenNumber == openNumber
    }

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
        // What ran or waited to run in the project that was open stops: its tasks are no longer shown.
        stopClearRuns()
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
        // The earlier tree's results, evidence and tasks go at once; the new tree is searched once it's open.
        searchProject()
        forgetEvidence()
        forgetTasks()
        forgetWorktrees()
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
                leaveSectionsIfNotOffered()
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
        leaveSectionsIfNotOffered()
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
    /// The opened folder's worktrees are read once it is open, and the open doesn't wait for them (18.1).
    private func present(_ tree: ProjectTree, showing relativePath: String?,
                         evidenceFile: Result<EvidenceFile, EvidenceError>?) async {
        state = .open(tree)
        list(tree.items)
        readWorktrees()
        leaveSectionsIfNotOffered()
        if sidebarMode == .evidence {
            readEvidence()
        }
        if sidebarMode == .tasks {
            readTasksAndRefreshIfNeeded()
        }
        watchTasksWhileShown()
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
}

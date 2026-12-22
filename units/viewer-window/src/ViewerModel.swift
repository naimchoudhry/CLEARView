// clear-implements: viewer-window#8.4
// clear-implements: viewer-window#12.15
// clear-implements: viewer-window#15.1
// clear-implements: viewer-window#16.17
// clear-implements: viewer-window#16.27
// clear-implements: viewer-window#18.1
import EvidenceContract
import Foundation
import Observation
import ProjectFilesContract
import ViewerWindowContract

/// One window's state: what is open, the window's tabs and the file, folder or evidence file each shows, which folders
/// are open, the project search, a CLEAR project's evidence and remaining tasks list, the runs of its `clear` that
/// bring the list up to date and carry tasks out, and each tab's find bar.
///
/// Its stored properties and initialiser are here; what it does is in its extensions, one file per area:
/// `ViewerModel+Opening.swift`, `ViewerModel+Tabs.swift` and the others.
@Observable
final class ViewerModel: ViewerModeling {
    var state: ViewerState = .nothingOpen
    var expandedFolders: Set<String> = []
    var isOpenPanelShown = false
    var alert: ViewerMessage?
    var focusedField: ViewerSearchField?
    var evidence: ViewerEvidence = .notRead
    var expandedEvidence: Set<String> = []
    var tasks: ViewerTasks = .notRead
    var runningTask: EvidenceTask.ID?
    var waitingTasks: [EvidenceTask.ID] = []
    /// The tasks whose action succeeded while another waited, which the list hides until it is refreshed (16.27).
    var finishedTasks: Set<EvidenceTask.ID> = []
    var clearPermissionQuestion: String?
    /// What the project's `clear/bin/clear capabilities` listed last since the folder was opened (16.17).
    var clearCapabilities: EvidenceCapabilities?
    /// Whether a check of what the command can do, for the CLEAR Command window, runs or waits for its turn.
    var isCheckingClearCapabilities = false
    /// Why the last such check couldn't run the command, until one does.
    var clearCapabilitiesFailure: String?
    /// The opened folder's worktrees, as the evidence reader last gave them (18.1).
    var worktrees: [EvidenceWorktree] = []
    /// The subcommand the last refresh found the project's command lacks, until one finds it (16.17).
    var tasksLack: String?
    /// The refreshes of the list that run or wait for their turn, the one after an action's run included (16.9).
    var refreshesUnderWay = 0
    /// Counts the changes to which projects are allowed, so that what shows `isClearAllowed` shows it anew (16.10).
    var allowedChanges = 0
    var currentTabID: ViewerTab.ID?
    var projectSearch = ProjectSearchQuery(text: "")
    var projectSearchResults: [ProjectSearchFileResult] = []
    var projectSearchSummary = ""
    var projectSearchError: String?
    /// The number of the open that has been loading for 5 seconds, which then offers Cancel (3.7).
    var slowOpenNumber: Int?
    /// The tabs, in the tab bar's order.
    var openTabs: [OpenTab] = []
    /// Whether Markdown Studio was installed when last checked: when the model was made, and each time a file was
    /// shown.
    var markdownStudioIsInstalled: Bool
    /// Whether Xcode was installed when last checked: when the model was made, and each time an evidence file was shown.
    var xcodeIsInstalled: Bool
    /// The section the sidebar's control last chose; while it is Evidence or Tasks and the tree has no such section,
    /// the sidebar shows Files.
    var chosenSidebarMode: ViewerSidebarMode = .files

    @ObservationIgnored let scanner: any ProjectScanning
    @ObservationIgnored let reader: any ProjectFileReading
    @ObservationIgnored let watcher: any ProjectFileWatching
    @ObservationIgnored let editor: any ViewerFileEditing
    @ObservationIgnored let searcher: any ProjectSearching
    @ObservationIgnored let revealer: any ViewerFileRevealing
    @ObservationIgnored let evidenceReader: any EvidenceReading
    @ObservationIgnored let clear: any EvidenceClearRunning
    @ObservationIgnored let xcode: any ViewerFileEditing
    @ObservationIgnored var hasBeenAskedToOpen = false
    /// Set once the window has closed: nothing is shown after that.
    @ObservationIgnored var hasClosed = false
    /// Each open, read and project search gets a number; a result whose number is no longer the latest is never shown.
    @ObservationIgnored var openNumber = 0
    @ObservationIgnored var readNumber = 0
    @ObservationIgnored var searchNumber = 0
    @ObservationIgnored var evidenceNumber = 0
    @ObservationIgnored var tasksNumber = 0
    @ObservationIgnored var worktreesNumber = 0
    @ObservationIgnored var scanTask: Task<Void, Never>?
    @ObservationIgnored var readTask: Task<Void, Never>?
    @ObservationIgnored var watchTask: Task<Void, Never>?
    @ObservationIgnored var searchTask: Task<Void, Never>?
    @ObservationIgnored var evidenceTask: Task<Void, Never>?
    @ObservationIgnored var tasksTask: Task<Void, Never>?
    /// The watch of the project's `clear/todo.json`, kept while the sidebar shows Tasks (16.16), and the file it watches.
    @ObservationIgnored var tasksWatchTask: Task<Void, Never>?
    @ObservationIgnored var tasksWatchedURL: URL?
    @ObservationIgnored var slowOpeningTimer: Task<Void, Never>?
    /// The runs of the project's `clear/bin/clear`, by number: each waits for the one asked for before it, the last
    /// of which is `lastClearJob` (16.13).
    @ObservationIgnored var clearJobs: [Int: Task<Void, Never>] = [:]
    @ObservationIgnored var lastClearJob: Task<Void, Never>?
    @ObservationIgnored var clearJobNumber = 0
    /// Goes up each time what runs is stopped and what waits dropped: a run of an earlier generation changes nothing.
    @ObservationIgnored var clearGeneration = 0
    /// The refresh asked for that hasn't finished, which a new one joins (16.9, 16.16).
    @ObservationIgnored var refreshJob: (number: Int, task: Task<Void, Never>)?
    /// Whether a refresh has ended with its alert since the folder was opened, and none has succeeded after it: until
    /// one does, the list is refreshed only for a click or an action, as closing the alert makes the window key, which
    /// would refresh it again, without end (16.16).
    @ObservationIgnored var lastRefreshFailed = false
    /// Whether an action's refresh was put off, as another action waited, since the list was last refreshed (16.27).
    @ObservationIgnored var refreshPutOff = false
    /// The run of the task whose action runs, which Stop cancels (16.13).
    @ObservationIgnored var actionRun: Task<ActionRun, Never>?
    /// What asked to run while the Viewer asks whether the project is allowed (16.10).
    @ObservationIgnored var askedToRun: [ClearRequest] = []
    @ObservationIgnored var openedURL: URL?
    @ObservationIgnored var listedFiles: [String: ProjectFile] = [:]
    @ObservationIgnored var listedFolders: [String: ProjectFolder] = [:]
    /// The listed files as the sidebar lists them with every folder open: the order the project search goes in.
    @ObservationIgnored var filesInListOrder: [ProjectFile] = []
    @ObservationIgnored var nextTabID = 1
    /// Each tab's page, once it has loaded. The tab's view owns it.
    @ObservationIgnored var pages: [ViewerTab.ID: PageReference] = [:]
    /// A search result clicked before its tab's page had loaded, to find once it has.
    @ObservationIgnored var pendingResults: [ViewerTab.ID: ResultToFind] = [:]
    /// What the current tab showed before the latest `select`, which a double-click puts back.
    @ObservationIgnored var beforeLastSelect: TabContent?

    init(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching,
         editor: any ViewerFileEditing, searcher: any ProjectSearching, revealer: any ViewerFileRevealing,
         evidence: any EvidenceReading, clear: any EvidenceClearRunning, xcode: any ViewerFileEditing) {
        self.scanner = scanner
        self.reader = reader
        self.watcher = watcher
        self.editor = editor
        self.searcher = searcher
        self.revealer = revealer
        evidenceReader = evidence
        self.clear = clear
        self.xcode = xcode
        markdownStudioIsInstalled = editor.isAvailable
        xcodeIsInstalled = xcode.isAvailable
    }
}

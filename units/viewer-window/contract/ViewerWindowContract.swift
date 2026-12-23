// clear-contract: viewer-window
import AppKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers
import EvidenceContract
import MarkdownViewContract
import ProjectFilesContract

// CLEARView's windows: the set of windows, the viewer model that holds each one's state, and the views that show it
// (viewer-window).

/// What the window has open (viewer-window, Requirements 1–4).
nonisolated public enum ViewerState: Hashable, Sendable {
    case nothingOpen
    /// Being scanned; the URL that was opened.
    case loading(URL)
    case open(ProjectTree)
    /// The URL that was opened, and why it couldn't be.
    case failed(URL, ProjectFilesError)
}

/// A message in the detail pane in place of a document.
nonisolated public struct ViewerMessage: Hashable, Sendable {
    public let title: String
    public let text: String
    /// Whether the message offers an Open… button (viewer-window#2.2).
    public let offersOpenButton: Bool

    public init(title: String, text: String, offersOpenButton: Bool) {
        self.title = title
        self.text = text
        self.offersOpenButton = offersOpenButton
    }
}

/// What the detail pane shows.
nonisolated public enum ViewerDetail: Hashable, Sendable {
    case message(ViewerMessage)
    case document(MarkdownDocument)
    /// A listed folder's page (viewer-window, Requirement 14).
    case folder(ViewerFolderPage)
    /// An evidence file's page, in a CLEAR project (viewer-window#15.8).
    case evidenceFile(EvidenceFile)
}

/// A folder's page: what it is for, in a CLEAR project, and what it holds (viewer-window#14.1).
nonisolated public struct ViewerFolderPage: Hashable, Sendable {
    /// The folder, relative to the tree's root.
    public let relativePath: String
    /// What the folder is for, while the tree is a CLEAR project's (viewer-window#14.5), or nil.
    public let purpose: String?
    /// The folder's files, then its folders, in the sidebar's order.
    public let entries: [ViewerFolderEntry]

    public init(relativePath: String, purpose: String?, entries: [ViewerFolderEntry]) {
        self.relativePath = relativePath
        self.purpose = purpose
        self.entries = entries
    }
}

/// A file or folder on a folder's page, with a line about it (viewer-window#14.1).
nonisolated public struct ViewerFolderEntry: Hashable, Sendable, Identifiable {
    public let name: String
    /// Relative to the tree's root.
    public let relativePath: String
    public let isFolder: Bool
    /// A file's summary (viewer-window#14.6) or a folder's line (viewer-window#14.4), or "" when there is none. Its
    /// code spans are written as in Markdown, and a backtick outside them with a backslash before it; the rest is
    /// plain text.
    public let summary: String

    public var id: String { relativePath }

    public init(name: String, relativePath: String, isFolder: Bool, summary: String) {
        self.name = name
        self.relativePath = relativePath
        self.isFolder = isFolder
        self.summary = summary
    }
}

/// The toolbar's Edit in Markdown Studio button (viewer-window#8.8), or its Open in Xcode button (viewer-window#15.9).
nonisolated public enum ViewerEditButton: Hashable, Sendable {
    /// Markdown Studio isn't installed (viewer-window#8.4), or an evidence file's page is shown. For Open in Xcode, no
    /// evidence file's page is shown.
    case hidden
    /// Markdown Studio is installed, and no listed file is shown. For Open in Xcode, Xcode isn't installed.
    case disabled
    /// Markdown Studio is installed, and a listed file is shown. For Open in Xcode, Xcode is installed.
    case enabled
}

/// The Markdown Studio item in a listed file's or folder's shortcut menu in the sidebar (viewer-window#8.5).
nonisolated public enum ViewerEditMenuItem: Hashable, Sendable {
    /// No item: Markdown Studio isn't installed (viewer-window#8.4), nothing is listed there, or the folder's listed
    /// files are all in its sub-folders.
    case hidden
    /// Edit in Markdown Studio, for a listed file (viewer-window#8.6).
    case editFile
    /// Edit All Files in Markdown Studio, for a listed folder that holds listed files of its own (viewer-window#8.7).
    case editAllFiles
}

/// One tab of a window (viewer-window, Requirement 10).
nonisolated public struct ViewerTab: Hashable, Sendable, Identifiable {
    /// Never used for another of the window's tabs while the window is open.
    public let id: Int
    /// The listed file or folder, or the evidence file, that the tab shows, relative to the tree's root, or nil when it
    /// shows none of them (viewer-window#10.15).
    public let relativePath: String?
    /// The tab bar's title for it: its file's or folder's path in the opened folder, or "No File" (viewer-window#10.8).
    public let title: String
    /// What the tab's pane shows. The current tab's is the model's `detail`.
    public let detail: ViewerDetail

    public init(id: Int, relativePath: String?, title: String, detail: ViewerDetail) {
        self.id = id
        self.relativePath = relativePath
        self.title = title
        self.detail = detail
    }
}

/// What a new window opens for a tab moved to it with Move Tab to New Window (viewer-window#10.14).
nonisolated public struct ViewerMovedTab: Hashable, Sendable {
    /// The folder or file the tab's window opened.
    public let url: URL
    /// The listed file or folder, or the evidence file, that the tab shows, relative to the tree's root, or nil when
    /// it shows none of them.
    public let relativePath: String?
    /// Whether `relativePath` is an evidence file, whose page the tab shows (viewer-window#15.17).
    public let isEvidenceFile: Bool

    public init(url: URL, relativePath: String?, isEvidenceFile: Bool = false) {
        self.url = url
        self.relativePath = relativePath
        self.isEvidenceFile = isEvidenceFile
    }
}

/// The sidebar's sections, in the order its control shows them (viewer-window#12.15).
nonisolated public enum ViewerSidebarMode: Hashable, Sendable, CaseIterable {
    /// The opened tree (viewer-window, Requirement 5).
    case files
    /// The evidence index, only while a CLEAR project is open (viewer-window, Requirement 15).
    case evidence
    /// The remaining tasks list, only while a CLEAR project is open (viewer-window, Requirement 16).
    case tasks
    /// The project search (viewer-window, Requirement 12).
    case search
}

/// What the sidebar's Evidence section shows (viewer-window#15.1).
nonisolated public enum ViewerEvidence: Hashable, Sendable {
    /// Not read since the folder was opened.
    case notRead
    /// Being read for the first time.
    case reading
    /// The index read last, which stays while the index is read again (viewer-window#15.11).
    case read(EvidenceIndex)
    /// Why the index couldn't be read.
    case failed(ViewerMessage)
}

/// What the sidebar's Tasks section shows (viewer-window#16.20).
nonisolated public enum ViewerTasks: Hashable, Sendable {
    /// Not read since the folder was opened.
    case notRead
    /// Being read for the first time.
    case reading
    /// The project holds no `clear/todo.json` (viewer-window#16.15).
    case noList
    /// The opened folder holds no git repository, so the list isn't read (viewer-window#16.20, #16.16).
    case noRepository
    /// The list read last, which stays while the list is read again (viewer-window#16.16).
    case read(EvidenceTaskList)
    /// Why the list couldn't be read.
    case failed(ViewerMessage)
}

/// A section of the Tasks list: its kind's title and its tasks, in the list's order (viewer-window#16.20).
nonisolated public struct ViewerTaskGroup: Hashable, Sendable, Identifiable {
    public var id: String { title }
    /// Its kind's title, such as "Gate 1", "Hand checks" or "Other".
    public let title: String
    public let tasks: [EvidenceTask]

    public init(title: String, tasks: [EvidenceTask]) {
        self.title = title
        self.tasks = tasks
    }
}

/// What the Viewer asks before it runs an action of a task (viewer-window#16.26).
nonisolated public struct ViewerTaskConfirmation: Hashable, Sendable {
    public let title: String
    public let text: String
    /// The command that will run, as `clearCommandLine` writes it.
    public let command: String
    /// The confirming button's title, such as "Approve".
    public let confirmTitle: String
    /// What the note field holds at first, for an action with a note; nil for one without.
    public let note: String?
    /// What the sheet shows under its text, in the secondary colour: for a sign action, the task's why, which says
    /// whether the delta changed since it was signed; nil for any other (viewer-window#16.26).
    public let detail: String?

    public init(title: String, text: String, command: String, confirmTitle: String, note: String?,
                detail: String? = nil) {
        self.title = title
        self.text = text
        self.command = command
        self.confirmTitle = confirmTitle
        self.note = note
        self.detail = detail
    }
}

/// The steps the sheet of a hand check's pass or fail shows (viewer-window#16.26).
nonisolated public enum ViewerTaskSteps: Hashable, Sendable {
    /// None: the sheet shows no Steps.
    case none
    /// The auditor's observation of the clause, from the file the task's path names (viewer-window#15.20).
    case observation(String)
    /// The steps of each NOT RUN test of the clause, in the index's order (evidence#1.5).
    case tests([String])
}

/// The auditor's observation of a clause in a file: its heading, such as "1.1 pass", and its lines
/// (viewer-window#15.20).
nonisolated public struct ViewerClauseObservation: Hashable, Sendable {
    public let heading: String
    public let text: String

    public init(heading: String, text: String) {
        self.heading = heading
        self.text = text
    }
}

/// What a clause's row in the Evidence list shows of its check on the built product: its words, help tag and symbol,
/// and the file of its observation, which a click shows (viewer-window#15.19, #15.20).
nonisolated public struct ViewerProductCheckLabel: Hashable, Sendable {
    public let text: String
    public let help: String
    /// An SF Symbol, such as "eye".
    public let symbol: String
    /// The file of the auditor's observation, for "Observed", or nil.
    public let observation: String?

    public init(text: String, help: String, symbol: String, observation: String?) {
        self.text = text
        self.help = help
        self.symbol = symbol
        self.observation = observation
    }
}

/// A row of the Evidence list (viewer-window#15.1): a spec, one of its clauses, or one of a clause's tests.
nonisolated public enum ViewerEvidenceRow: Hashable, Sendable {
    /// A spec, by name.
    case spec(String)
    /// A clause, by its spec's name and its ID.
    case clause(spec: String, id: String)
    case test(EvidenceTest)
}

/// How the Evidence list shows a state, on a row or above its specs, and the Tasks list how current it is: its words,
/// its help tag and its colour (viewer-window#15.2–15.4, #15.15, #16.15).
nonisolated public struct ViewerEvidenceLabel: Hashable, Sendable {
    public let text: String
    public let help: String
    public let tone: ViewerEvidenceTone

    public init(text: String, help: String, tone: ViewerEvidenceTone) {
        self.text = text
        self.help = help
        self.tone = tone
    }
}

/// A label's colour (viewer-window#15.2–15.4, #15.15, #16.15).
nonisolated public enum ViewerEvidenceTone: Hashable, Sendable {
    /// Green.
    case good
    /// Red.
    case bad
    /// Orange.
    case warning
    /// The secondary colour.
    case quiet
}

/// A tab's find bar (viewer-window, Requirement 13).
nonisolated public struct ViewerFindBar: Hashable, Sendable {
    public var isShown: Bool
    /// The query and how the page matches it (markdown-view#6.3).
    public var search: MarkdownFindSearch
    /// Whether Find Next and Find Previous go on from the last match to the first, and back (viewer-window#13.3).
    public var wrapsAround: Bool
    /// The result the tab's page reported last, which the bar shows (viewer-window#13.6, #13.7).
    public var result: MarkdownFindResult

    public init(isShown: Bool, search: MarkdownFindSearch, wrapsAround: Bool, result: MarkdownFindResult) {
        self.isShown = isShown
        self.search = search
        self.wrapsAround = wrapsAround
        self.result = result
    }
}

/// A search field the window gives keyboard focus to (viewer-window#12.2, #13.2).
nonisolated public enum ViewerSearchField: Hashable, Sendable {
    /// The current tab's find bar.
    case find
    /// The sidebar's project search.
    case project
}

/// Opens files in another app: Markdown Studio, to edit them (viewer-window, Requirement 8), or Xcode
/// (viewer-window#15.9). `app/` passes the ones `ViewerWindowEntryPoint.makeMarkdownStudioEditor()` and
/// `makeXcodeEditor()` make.
public protocol ViewerFileEditing: AnyObject {
    /// Whether the app is installed now (viewer-window#8.4, #15.9).
    var isAvailable: Bool { get }
    /// Asks the app to open the files, in this order, in one request. Throws, with a `localizedDescription` to show,
    /// when it can't (viewer-window#8.2, #8.3, #8.6, #8.7, #15.9).
    func edit(_ urls: [URL]) async throws
}

/// Shows files and folders in Finder (viewer-window#5.13). `app/` passes the one
/// `ViewerWindowEntryPoint.makeFinderRevealer()` makes.
public protocol ViewerFileRevealing: AnyObject {
    /// Asks Finder to come to the front showing the folder that holds the file or folder at `url`, with it selected
    /// (viewer-window#5.13).
    func reveal(_ url: URL)
}

/// One window's state. The window's views show it, and pass the user's actions to it.
public protocol ViewerModeling: AnyObject, Observable {
    var state: ViewerState { get }
    /// The current tab's file or folder, relative to the tree's root, or nil (viewer-window#5.10, #10.2).
    var selection: String? { get }
    /// The relative paths of the folders open in the sidebar (viewer-window#3.2, #5.2).
    var expandedFolders: Set<String> { get }
    /// What the current tab shows, or a message when there is no tab (viewer-window#10.2).
    var detail: ViewerDetail { get }
    /// The window's title: for a folder, the main checkout's folder's name in a linked worktree of a CLEAR project,
    /// the folder's own name in a CLEAR project, and otherwise the project's name (viewer-window#6.5).
    var windowTitle: String { get }
    /// What the opened folder has checked out, then the current tab's path (viewer-window#6.4).
    var windowSubtitle: String { get }
    /// Whether the open panel is showing; the window sets it back to false when the panel closes.
    var isOpenPanelShown: Bool { get set }
    /// The toolbar's Edit in Markdown Studio button (viewer-window#8.8).
    var editButton: ViewerEditButton { get }
    /// The toolbar's Open in Xcode button, in Edit in Markdown Studio's place while an evidence file's page is shown
    /// (viewer-window#15.9).
    var xcodeButton: ViewerEditButton { get }
    /// An alert to show, or nil; the window sets it back to nil when the alert is dismissed (viewer-window#8.3,
    /// #16.9, #16.27).
    var alert: ViewerMessage? { get set }

    /// Called once, when the app has finished launching (viewer-window#1.1, #1.2).
    func appDidFinishLaunching()
    /// File ▸ Open… and the Open… buttons (viewer-window#2.2).
    func showOpenPanel()
    /// Opens the first of `urls`: a folder or a Markdown file. The returned task finishes once the scan has returned
    /// and the first file, if any, has been read (viewer-window, Requirements 2–4). It stops the `clear/bin/clear`
    /// that runs for the folder it replaces and drops those that wait (viewer-window#16.27).
    @discardableResult func open(_ urls: [URL]) -> Task<Void, Never>
    /// Whether what is being opened has been loading for 5 seconds or more; the progress message then offers Cancel
    /// (viewer-window#3.7).
    var isOpeningSlowly: Bool { get }
    /// The progress message's Cancel button: stops what is being opened (viewer-window#3.7).
    func cancelOpening()
    /// Shows a listed file, a listed folder's page, or nothing, in the current tab; the returned task finishes once it
    /// has been read (viewer-window#5.10, #10.2, #14.1).
    @discardableResult func select(_ relativePath: String?) -> Task<Void, Never>
    /// Opens or closes a folder in the sidebar (viewer-window#5.2).
    func setFolder(_ relativePath: String, expanded: Bool)
    /// A link in the shown document or folder page led to this path, a file's or a folder's (viewer-window#5.11); the
    /// task finishes once it is shown.
    @discardableResult func openLinkedFile(_ relativePath: String) -> Task<Void, Never>
    /// The Edit in Markdown Studio button (viewer-window#8.2, #8.3); the task finishes once the editor has answered.
    @discardableResult func editInMarkdownStudio() -> Task<Void, Never>
    /// Show in Finder, from a listed file's or folder's shortcut menu in the sidebar: asks the revealer to show it
    /// (viewer-window#5.13).
    func showInFinder(_ relativePath: String)
    /// The Markdown Studio item that the shortcut menu of the listed file or folder at `relativePath` offers in the
    /// sidebar (viewer-window#8.5).
    func editMenuItem(for relativePath: String) -> ViewerEditMenuItem
    /// Edit in Markdown Studio or Edit All Files in Markdown Studio, from a listed file's or folder's shortcut menu in
    /// the sidebar: asks the editor to open the file, or the files listed directly in the folder (viewer-window#8.6,
    /// #8.7); the task finishes once the editor has answered.
    @discardableResult func editInMarkdownStudio(_ relativePath: String) -> Task<Void, Never>
    /// The window is closing: it stops watching, reading, scanning and searching (viewer-window#9.6), and stops the
    /// `clear/bin/clear` that runs and drops those that wait (viewer-window#16.27).
    func windowDidClose()

    // Tabs (viewer-window, Requirement 10). Each returned task finishes once the tab made current has been read.

    /// The window's tabs, in the tab bar's order.
    var tabs: [ViewerTab] { get }
    /// The current tab's id, or nil while there are no tabs.
    var currentTabID: ViewerTab.ID? { get }
    /// File ▸ New Tab (viewer-window#10.3).
    @discardableResult func newTab() -> Task<Void, Never>
    /// Command-click, or Open in New Tab, on a listed file or folder (viewer-window#10.4).
    @discardableResult func openInNewTab(_ relativePath: String) -> Task<Void, Never>
    /// A double-click on a listed file or folder, whose first click showed it in the current tab (`select`): that tab
    /// shows again what it showed before that `select`, and the file or folder opens in a new tab (viewer-window#10.4).
    @discardableResult func openInNewTabFromDoubleClick(_ relativePath: String) -> Task<Void, Never>
    /// A click on a tab in the tab bar (viewer-window#10.5).
    @discardableResult func selectTab(_ id: ViewerTab.ID) -> Task<Void, Never>
    /// A tab's close button, or File ▸ Close Tab (viewer-window#10.6).
    @discardableResult func closeTab(_ id: ViewerTab.ID) -> Task<Void, Never>
    /// Window ▸ Show Next Tab and Show Previous Tab (viewer-window#10.7).
    @discardableResult func showNextTab() -> Task<Void, Never>
    @discardableResult func showPreviousTab() -> Task<Void, Never>
    /// Dragging a tab along the tab bar, or its Move Left and Move Right actions: moves the tab to `index` in `tabs`,
    /// or to the nearer end for an index outside them (viewer-window#10.12).
    func moveTab(_ id: ViewerTab.ID, to index: Int)
    /// Close Other Tabs in a tab's shortcut menu (viewer-window#10.13).
    @discardableResult func closeOtherTabs(_ id: ViewerTab.ID) -> Task<Void, Never>
    /// What a new window opens for the tab, for Move Tab to New Window; nil while the window has fewer than two tabs,
    /// or no tab has the id (viewer-window#10.14). It changes nothing: the window set closes the tab.
    func movedTab(_ id: ViewerTab.ID) -> ViewerMovedTab?
    /// Opens a moved tab's folder or file, as `open` does, showing the tab's file or folder in the window's one tab
    /// (viewer-window#10.14); the task finishes once it has been opened and the tab's file read.
    @discardableResult func open(_ movedTab: ViewerMovedTab) -> Task<Void, Never>

    // The sidebar and the project search (viewer-window, Requirement 12).

    /// Which section the sidebar shows; the sidebar's control sets it. Choosing Evidence reads the evidence index
    /// again, and choosing Tasks the remaining tasks list (viewer-window#12.15, #15.11, #16.16).
    var sidebarMode: ViewerSidebarMode { get set }
    /// The sections the sidebar's control offers, in order: Evidence and Tasks only while the opened folder's tree
    /// lists `clear/rules.md`, or the window shows its main checkout's (viewer-window#12.15, #18.6).
    var sidebarModes: [ViewerSidebarMode] { get }
    /// The project search's text and options (viewer-window#12.3).
    var projectSearch: ProjectSearchQuery { get }
    /// The latest search's results, in the tree's list order (viewer-window#12.4, #12.5).
    var projectSearchResults: [ProjectSearchFileResult] { get }
    /// The line above the results, such as "3 matches in 2 files", or "" (viewer-window#12.5).
    var projectSearchSummary: String { get }
    /// "Invalid regular expression" while the query is one, or nil (viewer-window#12.5).
    var projectSearchError: String? { get }
    /// Typing in the search field or changing its options; the task finishes once the results are shown
    /// (viewer-window#12.4).
    @discardableResult func setProjectSearch(_ query: ProjectSearchQuery) -> Task<Void, Never>
    /// Edit ▸ Find ▸ Find in Project… (viewer-window#12.2).
    func showProjectSearch()
    /// A click on a result: a file's row (`line` nil) or one of its lines (its number). The task finishes once the
    /// file has been read and the tab's find bar has searched it (viewer-window#12.6).
    @discardableResult func openSearchResult(_ relativePath: String, line: Int?) -> Task<Void, Never>

    // The sidebar's Evidence section, in a CLEAR project (viewer-window, Requirement 15).

    /// What the Evidence section shows (viewer-window#15.1).
    var evidence: ViewerEvidence { get }
    /// The open rows of the Evidence list: a spec's name, or `<spec>#<id>` for a clause (viewer-window#15.1).
    var expandedEvidence: Set<String> { get }
    /// A row's disclosure triangle, or the Right and Left keys (viewer-window#15.1, #15.12).
    func setEvidenceRow(_ id: String, expanded: Bool)
    /// A click on a row of the Evidence list, which shows it in the current tab. The task finishes once its file has
    /// been read and, for a test or a clause, the tab's find bar has searched it (viewer-window#15.6, #15.7).
    @discardableResult func showEvidence(_ row: ViewerEvidenceRow) -> Task<Void, Never>
    /// Command-click on a row of the Evidence list (viewer-window#15.6, #15.7).
    @discardableResult func openEvidenceInNewTab(_ row: ViewerEvidenceRow) -> Task<Void, Never>
    /// A double-click on a row of the Evidence list, whose first click showed it in the current tab (`showEvidence`):
    /// that tab shows again what it showed before, and the row opens in a new tab (viewer-window#10.4, #15.6, #15.7).
    @discardableResult func openEvidenceInNewTabFromDoubleClick(_ row: ViewerEvidenceRow) -> Task<Void, Never>
    /// The toolbar's Open in Xcode button (viewer-window#15.9).
    @discardableResult func openInXcode() -> Task<Void, Never>
    /// The window became the key window: reads the evidence index again while the sidebar shows Evidence, and the
    /// remaining tasks list while it shows Tasks, refreshing it when it is out of date and the project is allowed;
    /// and reads the opened folder's worktrees again, whatever the sidebar shows. The task finishes once they have
    /// been read, and the list refreshed and read again if it was, or at once when nothing is read
    /// (viewer-window#15.11, #16.16, #18.1).
    @discardableResult func windowDidBecomeKey() -> Task<Void, Never>

    // The worktrees of the opened folder's git repository (viewer-window, Requirement 18).

    /// The opened folder's worktrees, as the evidence reader last gave them, or none while no folder is open
    /// (viewer-window#18.1).
    var worktrees: [EvidenceWorktree] { get }

    /// The main checkout whose Evidence and Tasks the window shows, for reading: while the opened folder is a linked
    /// worktree that isn't a CLEAR project and its main checkout is one; nil otherwise (viewer-window#18.6, #18.8).
    var sectionsCheckout: EvidenceWorktree? { get }

    // The sidebar's Tasks section, in a CLEAR project (viewer-window, Requirement 16).

    /// What the Tasks section shows (viewer-window#16.20).
    var tasks: ViewerTasks { get }
    /// A click on a task, or Return on the selected one, which shows what it is about in the current tab. The task
    /// finishes once its file has been read and, for a clause, the tab's find bar has searched it
    /// (viewer-window#16.5, #16.7).
    @discardableResult func showTask(_ task: EvidenceTask) -> Task<Void, Never>
    /// Command-click on a task (viewer-window#16.5).
    @discardableResult func openTaskInNewTab(_ task: EvidenceTask) -> Task<Void, Never>
    /// A double-click on a task, whose first click showed it in the current tab (`showTask`): that tab shows again
    /// what it showed before, and the task opens in a new tab (viewer-window#10.4, #16.5).
    @discardableResult func openTaskInNewTabFromDoubleClick(_ task: EvidenceTask) -> Task<Void, Never>
    /// Whether a refresh of the list runs or waits for its turn (viewer-window#16.9, #16.15, #16.27).
    var isRefreshingTasks: Bool { get }
    /// The id of the task whose action runs, or nil (viewer-window#16.27).
    var runningTask: EvidenceTask.ID? { get }
    /// The id of the task of each action that waits for its turn, in their order, so a task with two actions waiting
    /// is in it twice (viewer-window#16.27).
    var waitingTasks: [EvidenceTask.ID] { get }
    /// The tasks whose action succeeded while another action waited, so that the refresh after it was put off: the
    /// list shows none of them, unless one of its actions runs or waits, until the list is next read after a run of
    /// `clear/bin/clear todo` (viewer-window#16.27).
    var finishedTasks: Set<EvidenceTask.ID> { get }
    /// The Refresh button: once the project is allowed, runs `clear/bin/clear todo` in its turn, then reads the list
    /// again; asked for while a refresh runs or waits, it joins that one. The task finishes once the list has been
    /// read, or at once when nothing runs (viewer-window#16.9).
    @discardableResult func refreshTasks() -> Task<Void, Never>
    /// Runs `action` of `task`, which the person has confirmed, with `note` after its arguments for an action with a
    /// note, once the project is allowed and in its turn; then refreshes the list, or, while another action waits,
    /// puts that refresh off to the last one's turn. For an action with a note, a nil note, or one the confirming
    /// button wouldn't take, runs nothing. The task finishes once its turn has ended, the list read again when it
    /// was refreshed, or at once when nothing runs (viewer-window#16.26, #16.27). The same as
    /// `perform(_:of:note:shown:)` with no time of showing.
    @discardableResult func perform(_ action: EvidenceTaskAction, of task: EvidenceTask, note: String?)
        -> Task<Void, Never>
    /// As `perform(_:of:note:)`, and for an action with times (evidence#6.6) and a time given, with `--shown` and
    /// `shown`, then `--answered` and the time of this call, each in UTC written `YYYY-MM-DDTHH:MM:SSZ`, after the
    /// note (viewer-window#16.27).
    @discardableResult func perform(_ action: EvidenceTaskAction, of task: EvidenceTask, note: String?, shown: Date?)
        -> Task<Void, Never>
    /// The Stop button of the task whose action runs: stops the action's run, not the refresh after it
    /// (viewer-window#16.27).
    func stopRunningTask()
    /// The opened folder's name while the Viewer asks whether to allow its `clear/bin/clear` to run, or nil
    /// (viewer-window#16.10).
    var clearPermissionQuestion: String? { get }
    /// The answer to that question: Allow (true) allows the project and goes on with what asked; Cancel (false) runs
    /// nothing. The task finishes once what it let run has ended, and the list has been read again, or at once for
    /// Cancel (viewer-window#16.10).
    @discardableResult func answerClearPermissionQuestion(allow: Bool) -> Task<Void, Never>
    /// Whether the opened project's `clear/bin/clear` is allowed to run (viewer-window#16.10).
    var isClearAllowed: Bool { get }
    /// Allows the opened project's `clear/bin/clear` to run, or, for Don't Run This Project's clear, stops allowing it,
    /// and then stops the one that runs and drops those that wait (viewer-window#16.10).
    func setClearAllowed(_ allowed: Bool)
    /// What the opened project's `clear/bin/clear capabilities` listed last, or nil before it was run since the folder
    /// was opened (viewer-window#16.17).
    var clearCapabilities: EvidenceCapabilities? { get }
    /// Whether the opened tree is a CLEAR project's: it lists `clear/rules.md` at its top (viewer-window#5.9).
    var isCLEARProject: Bool { get }
    /// Whether a check of what the command can do runs or waits for its turn (viewer-window#17.1).
    var isCheckingClearCapabilities: Bool { get }
    /// Why the last check of what the command can do couldn't run it, until one does, or nil (viewer-window#17.1).
    var clearCapabilitiesFailure: String? { get }
    /// For the CLEAR Command window: once the project is allowed, runs `clear/bin/clear capabilities` in its turn and
    /// keeps what it lists in `clearCapabilities`. Never asks whether to allow the project: until it is allowed, runs
    /// nothing. The task finishes once the run has ended, or at once when nothing runs (viewer-window#17.1).
    @discardableResult func checkClearCapabilities() -> Task<Void, Never>
    /// The subcommand that the last refresh found the project's command lacks, "todo", until a refresh finds it or
    /// another folder opens; or nil (viewer-window#16.17).
    var tasksLack: String? { get }
    /// The steps the sheet of `task`'s pass or fail shows, once read (viewer-window#16.26).
    func taskSteps(_ task: EvidenceTask) async -> ViewerTaskSteps
    /// Shows the auditor's observation of `clause` in the file at `path` in the current tab, with the find bar holding
    /// its heading. The task finishes once the file has been read and searched (viewer-window#15.20, #16.21).
    @discardableResult func showObservation(_ clause: String, in path: String) -> Task<Void, Never>
    /// Command-click on Observed: the same in a new tab (viewer-window#15.20).
    @discardableResult func openObservationInNewTab(_ clause: String, in path: String) -> Task<Void, Never>

    // The current tab's find bar (viewer-window, Requirement 13). Each returned task finishes once the page has
    // answered.

    /// The current tab's find bar; hidden and empty while there are no tabs.
    var findBar: ViewerFindBar { get }
    /// What the end of the find field shows (viewer-window#13.6).
    var findMatchDescription: String { get }
    /// A search field to give keyboard focus to, or nil; the window sets it back to nil once it has
    /// (viewer-window#12.2, #13.2).
    var focusedField: ViewerSearchField? { get set }
    /// Edit ▸ Find ▸ Find… and the toolbar's Find button (viewer-window#13.2).
    @discardableResult func toggleFindBar() -> Task<Void, Never>
    /// Done, Escape in the find field, and Edit ▸ Find ▸ Hide Find Bar (viewer-window#13.4).
    @discardableResult func hideFindBar() -> Task<Void, Never>
    /// Typing in the find field or changing its options (viewer-window#13.5).
    @discardableResult func setFindSearch(_ search: MarkdownFindSearch) -> Task<Void, Never>
    /// The find options menu's Wrap Around (viewer-window#13.3).
    func setFindWrapsAround(_ wrapsAround: Bool)
    /// Find Next and Find Previous (viewer-window#13.3).
    @discardableResult func findNext() -> Task<Void, Never>
    @discardableResult func findPrevious() -> Task<Void, Never>
    /// A tab's page has loaded and can be searched (markdown-view#6.10, viewer-window#13.8).
    @discardableResult func pageDidLoad(_ finder: any MarkdownFinding, inTab id: ViewerTab.ID) -> Task<Void, Never>
    /// A tab's page came to a find result (markdown-view#6.11, viewer-window#13.7).
    func pageDidFind(_ result: MarkdownFindResult, inTab id: ViewerTab.ID)
}

/// The app's viewer windows: one model per window (viewer-window, Requirement 9). One for the app, made with
/// `ViewerWindowEntryPoint.makeWindows(makeModel:)`.
public protocol ViewerWindowsModeling: AnyObject, Observable {
    /// One model per window, including one being opened, in the order they were made.
    var models: [any ViewerModeling] { get }
    /// The model of the window in front (viewer-window#9.4), or nil while there is none.
    var frontModel: (any ViewerModeling)? { get }
    /// A window has opened and needs its model: one made by `open` and waiting for a window, or else a new one
    /// (viewer-window#9.2, #9.3).
    func modelForNewWindow() -> any ViewerModeling
    /// Folders and files Finder hands the app (viewer-window#7.3, #9.3); the task finishes once it has been opened.
    @discardableResult func open(_ urls: [URL]) -> Task<Void, Never>
    /// Called once, when the app has finished launching (viewer-window#9.8).
    func appDidFinishLaunching()
    /// The window showing `model` has come to the front (viewer-window#9.4).
    func activate(_ model: any ViewerModeling)
    /// The window showing `model` has closed (viewer-window#9.1, #9.6).
    func close(_ model: any ViewerModeling)
    /// Move Tab to New Window in a tab's shortcut menu: a new window, in front, opening what the tab of `model`'s
    /// window shows, and that window then closes the tab (viewer-window#10.14). The task finishes once the new
    /// window's model has opened it and read the tab's file.
    @discardableResult func moveTabToNewWindow(_ id: ViewerTab.ID, of model: any ViewerModeling) -> Task<Void, Never>
    /// A worktree chosen in File ▸ Open Worktree or at the foot of the sidebar: a new window opening its folder,
    /// unless it is the folder asked about or is missing (viewer-window#18.4). The task finishes once it has been
    /// opened, or at once when nothing opens.
    @discardableResult func openWorktree(_ worktree: EvidenceWorktree) -> Task<Void, Never>
}

/// What a tab's pane asks `app/` to show: a document, the opened folder its images come from, and what the page
/// tells the window (viewer-window#5.11, #13.7, #13.8).
public struct ViewerDocumentRequest {
    public let document: MarkdownDocument
    /// The opened folder: the tree's root.
    public let root: URL
    /// A link in the document led to this path (viewer-window#5.11).
    public let onOpenLocalFile: (String) -> Void
    /// The page has loaded and can be searched (markdown-view#6.10).
    public let onFinderReady: (any MarkdownFinding) -> Void
    /// The page came to a find result (markdown-view#6.11).
    public let onFindResult: (MarkdownFindResult) -> Void

    public init(document: MarkdownDocument, root: URL, onOpenLocalFile: @escaping (String) -> Void,
                onFinderReady: @escaping (any MarkdownFinding) -> Void,
                onFindResult: @escaping (MarkdownFindResult) -> Void) {
        self.document = document
        self.root = root
        self.onOpenLocalFile = onOpenLocalFile
        self.onFinderReady = onFinderReady
        self.onFindResult = onFindResult
    }
}

/// Shows a tab's document. `app/` passes the Markdown view's, at the app's zoom.
public typealias ViewerDocumentViewMaker = (ViewerDocumentRequest) -> AnyView

/// Names `app/` and the window's views share.
nonisolated public enum ViewerWindowNames {
    /// The id of the app's viewer window group, which File ▸ New Window opens another window of (viewer-window#9.2).
    public static let windowGroupID = "viewer"
}

/// The entry point the evidence and `app/` call: `public enum ViewerWindowUnit: ViewerWindowEntryPoint` in `src/`.
public protocol ViewerWindowEntryPoint {
    /// What the open panel lets the user choose (viewer-window#2.1).
    static var openPanelContentTypes: [UTType] { get }
    static var openPanelAllowsMultipleSelection: Bool { get }
    /// A model that watches the current tab's file with `watcher` (viewer-window#5.8), opens files in Markdown Studio
    /// with `editor` (viewer-window, Requirement 8), searches the project with `searcher` (viewer-window,
    /// Requirement 12), shows files and folders in Finder with `revealer` (viewer-window#5.13), reads a CLEAR
    /// project's evidence and remaining tasks list with `evidence` (viewer-window, Requirements 15 and 16), runs its
    /// `clear/bin/clear` with `clear` (viewer-window#16.8–#16.12, #16.16, #16.27) and opens evidence files in Xcode with
    /// `xcode` (viewer-window#15.9).
    static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                          watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                          searcher: any ProjectSearching, revealer: any ViewerFileRevealing,
                          evidence: any EvidenceReading, clear: any EvidenceClearRunning,
                          xcode: any ViewerFileEditing) -> any ViewerModeling
    /// As above, with a clear runner that allows no folder and runs nothing.
    static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                          watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                          searcher: any ProjectSearching, revealer: any ViewerFileRevealing,
                          evidence: any EvidenceReading, xcode: any ViewerFileEditing) -> any ViewerModeling
    /// As above, with an evidence reader that finds no specs, no records, no tasks list and no worktrees, and an
    /// Xcode that isn't installed.
    static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                          watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                          searcher: any ProjectSearching, revealer: any ViewerFileRevealing) -> any ViewerModeling
    /// As above, with a revealer that shows nothing in Finder.
    static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                          watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                          searcher: any ProjectSearching) -> any ViewerModeling
    /// As above, with a searcher that finds nothing.
    static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                          watcher: any ProjectFileWatching, editor: any ViewerFileEditing) -> any ViewerModeling
    /// A model that watches nothing, finds no Markdown Studio, searches nothing and shows nothing in Finder: its
    /// `editButton` and every `editMenuItem(for:)` are always `.hidden`.
    static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading) -> any ViewerModeling
    /// Markdown Studio as installed on this Mac, found by its bundle identifier (viewer-window#8.4).
    static func makeMarkdownStudioEditor() -> any ViewerFileEditing
    /// Finder, which comes to the front showing the folder that holds a file or folder, with it selected
    /// (viewer-window#5.13).
    static func makeFinderRevealer() -> any ViewerFileRevealing
    /// Xcode as installed on this Mac, found by its bundle identifier, which opens evidence files (viewer-window#15.9).
    static func makeXcodeEditor() -> any ViewerFileEditing
    /// The app's set of windows, which makes each window's model with `makeModel` (viewer-window, Requirement 9).
    static func makeWindows(makeModel: @escaping () -> any ViewerModeling) -> any ViewerWindowsModeling
    /// A window's content: sidebar, tab bar, find bar, detail pane, toolbar and open panel, showing the model it gets
    /// from `windows`. `toolbarItems` are placed at the toolbar's right-hand end, before the window's own
    /// (viewer-window#11.2).
    static func makeWindowView(windows: any ViewerWindowsModeling, documentView: @escaping ViewerDocumentViewMaker,
                               toolbarItems: AnyView) -> AnyView
    /// File menu: New Window, New Tab, Open…, Open Worktree, Close Tab and Close Window, acting on the window in
    /// front (viewer-window#9.2, #9.5, #10.9, #7.2, #18.3).
    static func makeFileMenuItems(windows: any ViewerWindowsModeling) -> AnyView
    /// Edit ▸ Find: Find…, Find Next, Find Previous, Hide Find Bar and Find in Project… (viewer-window#13.9).
    static func makeFindMenuItems(windows: any ViewerWindowsModeling) -> AnyView
    /// Window menu: Show Next Tab and Show Previous Tab (viewer-window#10.9).
    static func makeTabMenuItems(windows: any ViewerWindowsModeling) -> AnyView
    /// What the tab bar shows of a tab's title: the longest form of it that `measure` says fits `width`
    /// (viewer-window#10.8).
    static func fittedTabTitle(_ title: String, width: Double, measure: (String) -> Double) -> String
    /// The room each tab's title has in a tab bar whose tabs share `tabsWidth` (viewer-window#10.8).
    static func tabTitleWidth(tabsWidth: Double, tabCount: Int) -> Double
    /// The symbol the sidebar shows for the folder at `relativePath` in `tree`: CLEAR's own for CLEAR's folders while
    /// `tree` lists `clear/rules.md`, else "folder". Of `tree`, only whether it lists that file counts; the path
    /// decides the rest (viewer-window#5.9).
    static func folderSymbol(_ relativePath: String, in tree: ProjectTree) -> String
    /// A file's summary on a folder's page: the opening sentences of its first paragraph (viewer-window#14.6).
    static func fileSummary(_ text: String) -> String
    /// What the folder at `relativePath` is for, while `tree` lists `clear/rules.md`, or nil (viewer-window#14.5).
    static func folderPurpose(_ relativePath: String, in tree: ProjectTree) -> String?
    /// The Markdown document a folder's page is shown as (viewer-window#14.2).
    static func folderPageDocument(_ page: ViewerFolderPage) -> MarkdownDocument
    /// The Markdown document an evidence file's page is shown as (viewer-window#15.8).
    static func evidenceFileDocument(_ file: EvidenceFile) -> MarkdownDocument
    /// The Markdown document the page of a file that isn't a Markdown file is shown as: its name, its path and its
    /// text, `text`, as a code block, at the file's path `relativePath` (viewer-window#5.17).
    static func textFileDocument(relativePath: String, text: String) -> MarkdownDocument
    /// The language that names the code block of `textFileDocument` for a file named `name` holding `text`, or nil
    /// for none (viewer-window#5.17).
    static func textFileLanguage(name: String, text: String) -> String?
    /// What a spec's row shows of its Gate 2 state, or nil for a Tier 3 spec (viewer-window#15.2).
    static func evidenceGate2Label(_ gate2: EvidenceGate2) -> ViewerEvidenceLabel?
    /// What a clause's row shows of its result in its spec's report (viewer-window#15.3).
    static func evidenceResultLabel(_ clause: EvidenceClause) -> ViewerEvidenceLabel
    /// The No tests flag for a clause that no test is tagged with, or nil (viewer-window#15.4).
    static func evidenceFlag(_ clause: EvidenceClause) -> ViewerEvidenceLabel?
    /// What a clause's row shows of its check on the built product, or nil when its report says nothing of it
    /// (viewer-window#15.19).
    static func evidenceProductCheckLabel(_ clause: EvidenceClause) -> ViewerProductCheckLabel?
    /// The auditor's observation of `clause` in `text`, an observation file's text, or nil when it holds none
    /// (viewer-window#15.20).
    static func clauseObservation(_ clause: String, in text: String) -> ViewerClauseObservation?
    /// What a test's row shows under its name of what it needs, or nil when it isn't disabled (viewer-window#15.5).
    static func evidenceTestNote(_ test: EvidenceTest) -> String?
    /// The line above the Evidence list's specs saying why the index's records weren't read, or nil when they were
    /// (viewer-window#15.15).
    static func evidenceRecordsNote(_ records: EvidenceRecords) -> ViewerEvidenceLabel?
    /// The Tasks list's sections, one for each kind with tasks, in their order, each holding its tasks in the list's
    /// order (viewer-window#16.20).
    static func taskGroups(_ list: EvidenceTaskList) -> [ViewerTaskGroup]
    /// The symbol a task's row shows for its kind (viewer-window#16.18).
    static func taskSymbol(_ kind: EvidenceTaskKind) -> String
    /// What a task's row names under its kind's section: its subject, or its what when it has none
    /// (viewer-window#16.18).
    static func taskTitle(_ task: EvidenceTask) -> String
    /// The line above the Tasks list's groups saying how current the list is, or, for nil, that there is no list yet
    /// (viewer-window#16.15).
    static func tasksListNote(_ list: EvidenceTaskList?) -> ViewerEvidenceLabel
    /// An action's button and menu item title, such as "Approve…", or nil for an action of a kind the Viewer doesn't
    /// know (viewer-window#16.25).
    static func taskActionTitle(_ kind: EvidenceTaskActionKind) -> String?
    /// What the Viewer asks before it runs `action` of `task` in the folder named `folderName` (viewer-window#16.26).
    static func taskConfirmation(_ action: EvidenceTaskAction, of task: EvidenceTask, inFolder folderName: String)
        -> ViewerTaskConfirmation
    /// "clear/bin/clear" followed by `arguments`, each written as a shell would need it (viewer-window#16.26).
    static func clearCommandLine(_ arguments: [String]) -> String
    /// Whether `subcommand`, as `capabilities` lists it, covers `arguments`: its words are their first words
    /// (viewer-window#16.17).
    static func clearCovers(_ subcommand: String, arguments: [String]) -> Bool
    /// The Tasks list's line while the project's command lacks `subcommand`, such as "No todo" (viewer-window#16.17).
    static func tasksLackNote(_ subcommand: String) -> ViewerEvidenceLabel
    /// The note under the Tasks list's line while the command lists nothing or what it lists can't be read, or nil
    /// (viewer-window#16.17).
    static func clearCapabilitiesNote(_ capabilities: EvidenceCapabilities?) -> ViewerEvidenceLabel?
    /// Puts `command` on `pasteboard` as plain text, in place of what it held (viewer-window#16.4).
    static func copyCommand(_ command: String, to pasteboard: NSPasteboard)
    /// What a worktree has checked out, as the subtitle and the foot of the sidebar say it: a branch's name,
    /// "detached at 1a2b3c4", or "" when it is unknown (viewer-window#18.2).
    static func worktreeLabel(_ head: EvidenceWorktreeHead) -> String
    /// A worktree's title in a menu, such as "project-rewrite-traced-2ce0ca — clear-batch-3" or
    /// "P-fix — fix (missing)" (viewer-window#18.2).
    static func worktreeTitle(_ worktree: EvidenceWorktree) -> String
}

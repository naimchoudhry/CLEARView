// clear-implements: viewer-window#2.1
// clear-implements: viewer-window#5.9
// clear-implements: viewer-window#5.13
// clear-implements: viewer-window#5.17
// clear-implements: viewer-window#8.4
// clear-implements: viewer-window#8.8
// clear-implements: viewer-window#9.1
// clear-implements: viewer-window#10.8
// clear-implements: viewer-window#12.4
// clear-implements: viewer-window#14.2
// clear-implements: viewer-window#14.5
// clear-implements: viewer-window#14.6
// clear-implements: viewer-window#15.2
// clear-implements: viewer-window#15.3
// clear-implements: viewer-window#15.4
// clear-implements: viewer-window#15.5
// clear-implements: viewer-window#15.8
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#15.15
// clear-implements: viewer-window#15.19
// clear-implements: viewer-window#15.20
// clear-implements: viewer-window#16.4
// clear-implements: viewer-window#16.15
// clear-implements: viewer-window#16.17
// clear-implements: viewer-window#16.18
// clear-implements: viewer-window#16.20
// clear-implements: viewer-window#16.25
// clear-implements: viewer-window#16.26
// clear-implements: viewer-window#18.2
import AppKit
import EvidenceContract
import Foundation
import MarkdownViewContract
import ProjectFilesContract
import SwiftUI
import UniformTypeIdentifiers
import ViewerWindowContract

/// The viewer-window unit: CLEARView's windows, the model behind each, and their menus.
public enum ViewerWindowUnit: ViewerWindowEntryPoint {
    /// One folder or one Markdown file. A package isn't a folder, and plain text isn't Markdown.
    public static var openPanelContentTypes: [UTType] {
        [.folder, UTType("net.daringfireball.markdown") ?? UTType(importedAs: "net.daringfireball.markdown",
                                                                   conformingTo: .plainText)]
    }

    public static var openPanelAllowsMultipleSelection: Bool {
        false
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                                 watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                                 searcher: any ProjectSearching, revealer: any ViewerFileRevealing,
                                 evidence: any EvidenceReading, clear: any EvidenceClearRunning,
                                 xcode: any ViewerFileEditing) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor, searcher: searcher,
                    revealer: revealer, evidence: evidence, clear: clear, xcode: xcode)
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                                 watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                                 searcher: any ProjectSearching, revealer: any ViewerFileRevealing,
                                 evidence: any EvidenceReading, xcode: any ViewerFileEditing) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor, searcher: searcher,
                    revealer: revealer, evidence: evidence, clear: NoClear(), xcode: xcode)
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                                 watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                                 searcher: any ProjectSearching, revealer: any ViewerFileRevealing) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor, searcher: searcher,
                    revealer: revealer, evidence: NoEvidence(), clear: NoClear(), xcode: NoXcode())
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                                 watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                                 searcher: any ProjectSearching) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor, searcher: searcher,
                    revealer: NothingRevealed(), evidence: NoEvidence(), clear: NoClear(), xcode: NoXcode())
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                                 watcher: any ProjectFileWatching, editor: any ViewerFileEditing) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor, searcher: NothingSearched(),
                    revealer: NothingRevealed(), evidence: NoEvidence(), clear: NoClear(), xcode: NoXcode())
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading) -> any ViewerModeling {
        ViewerModel(scanner: scanner, reader: reader, watcher: UnwatchedFiles(), editor: NoMarkdownStudio(),
                    searcher: NothingSearched(), revealer: NothingRevealed(), evidence: NoEvidence(), clear: NoClear(),
                    xcode: NoXcode())
    }

    public static func makeMarkdownStudioEditor() -> any ViewerFileEditing {
        MarkdownStudioEditor()
    }

    public static func makeXcodeEditor() -> any ViewerFileEditing {
        XcodeEditor()
    }

    public static func makeFinderRevealer() -> any ViewerFileRevealing {
        FinderRevealer()
    }

    public static func makeWindows(makeModel: @escaping () -> any ViewerModeling) -> any ViewerWindowsModeling {
        ViewerWindows(makeModel: makeModel)
    }

    public static func makeWindowView(windows: any ViewerWindowsModeling, documentView: @escaping ViewerDocumentViewMaker,
                                      toolbarItems: AnyView) -> AnyView
    {
        AnyView(ViewerWindowView(windows: windows, documentView: documentView, toolbarItems: toolbarItems))
    }

    public static func makeFileMenuItems(windows: any ViewerWindowsModeling) -> AnyView {
        AnyView(ViewerFileMenuItems(windows: windows))
    }

    public static func makeFindMenuItems(windows: any ViewerWindowsModeling) -> AnyView {
        AnyView(ViewerFindMenuItems(windows: windows))
    }

    public static func makeTabMenuItems(windows: any ViewerWindowsModeling) -> AnyView {
        AnyView(ViewerTabMenuItems(windows: windows))
    }

    public static func fittedTabTitle(_ title: String, width: Double, measure: (String) -> Double) -> String {
        ViewerTabTitle.fitted(title, width: width, measure: measure)
    }

    public static func tabTitleWidth(tabsWidth: Double, tabCount: Int) -> Double {
        ViewerTabTitle.width(tabsWidth: tabsWidth, tabCount: tabCount)
    }

    public static func folderSymbol(_ relativePath: String, in tree: ProjectTree) -> String {
        ViewerFolderSymbol.symbol(of: relativePath, isCLEARProject: ViewerFolderSymbol.isCLEARProject(tree))
    }

    public static func fileSummary(_ text: String) -> String {
        ViewerFileSummary.of(text)
    }

    public static func folderPurpose(_ relativePath: String, in tree: ProjectTree) -> String? {
        ViewerFolderPurpose.of(relativePath, isCLEARProject: ViewerFolderSymbol.isCLEARProject(tree))
    }

    public static func folderPageDocument(_ page: ViewerFolderPage) -> MarkdownDocument {
        ViewerFolderPageMarkdown.document(for: page)
    }

    public static func evidenceFileDocument(_ file: EvidenceFile) -> MarkdownDocument {
        ViewerEvidencePageMarkdown.document(for: file)
    }

    public static func textFileDocument(relativePath: String, text: String) -> MarkdownDocument {
        ViewerEvidencePageMarkdown.textDocument(relativePath: relativePath, text: text)
    }

    public static func textFileLanguage(name: String, text: String) -> String? {
        ViewerEvidencePageMarkdown.language(name: name, text: text)
    }

    public static func evidenceGate2Label(_ gate2: EvidenceGate2) -> ViewerEvidenceLabel? {
        ViewerEvidenceLabels.gate2(gate2)
    }

    public static func evidenceResultLabel(_ clause: EvidenceClause) -> ViewerEvidenceLabel {
        ViewerEvidenceLabels.result(clause)
    }

    public static func evidenceFlag(_ clause: EvidenceClause) -> ViewerEvidenceLabel? {
        ViewerEvidenceLabels.flag(clause)
    }

    public static func evidenceProductCheckLabel(_ clause: EvidenceClause) -> ViewerProductCheckLabel? {
        ViewerEvidenceLabels.productCheck(clause)
    }

    public static func clauseObservation(_ clause: String, in text: String) -> ViewerClauseObservation? {
        ViewerObservations.observation(of: clause, in: text)
    }

    public static func evidenceTestNote(_ test: EvidenceTest) -> String? {
        ViewerEvidenceLabels.testNote(test)
    }

    public static func evidenceRecordsNote(_ records: EvidenceRecords) -> ViewerEvidenceLabel? {
        ViewerEvidenceLabels.recordsNote(records)
    }

    public static func taskGroups(_ list: EvidenceTaskList) -> [ViewerTaskGroup] {
        ViewerTaskLabels.groups(list)
    }

    public static func taskSymbol(_ kind: EvidenceTaskKind) -> String {
        ViewerTaskLabels.symbol(kind)
    }

    public static func taskTitle(_ task: EvidenceTask) -> String {
        ViewerTaskLabels.title(task)
    }

    public static func tasksListNote(_ list: EvidenceTaskList?) -> ViewerEvidenceLabel {
        ViewerTaskLabels.listNote(list)
    }

    public static func taskActionTitle(_ kind: EvidenceTaskActionKind) -> String? {
        ViewerTaskLabels.actionTitle(kind)
    }

    public static func taskConfirmation(_ action: EvidenceTaskAction, of task: EvidenceTask,
                                        inFolder folderName: String) -> ViewerTaskConfirmation {
        ViewerTaskLabels.confirmation(action, of: task, inFolder: folderName)
    }

    public static func clearCommandLine(_ arguments: [String]) -> String {
        ViewerTaskLabels.commandLine(arguments)
    }

    public static func clearCovers(_ subcommand: String, arguments: [String]) -> Bool {
        ViewerTaskLabels.covers(subcommand, arguments: arguments)
    }

    public static func tasksLackNote(_ subcommand: String) -> ViewerEvidenceLabel {
        ViewerTaskLabels.lackNote(subcommand)
    }

    public static func clearCapabilitiesNote(_ capabilities: EvidenceCapabilities?) -> ViewerEvidenceLabel? {
        ViewerTaskLabels.capabilitiesNote(capabilities)
    }

    public static func copyCommand(_ command: String, to pasteboard: NSPasteboard) {
        ViewerTaskLabels.copy(command, to: pasteboard)
    }

    public static func worktreeLabel(_ head: EvidenceWorktreeHead) -> String {
        ViewerWorktreeLabels.label(head)
    }

    public static func worktreeTitle(_ worktree: EvidenceWorktree) -> String {
        ViewerWorktreeLabels.title(worktree)
    }
}

/// For a model that searches nothing: no file holds a match.
nonisolated struct NothingSearched: ProjectSearching {
    func search(_ query: ProjectSearchQuery, in files: [ProjectFile]) async throws(ProjectSearchError)
        -> [ProjectSearchFileResult]
    {
        []
    }
}

/// For a model that watches nothing: no file ever changes.
nonisolated struct UnwatchedFiles: ProjectFileWatching {
    func changes(of url: URL) -> AsyncStream<Void> {
        AsyncStream { _ in }
    }
}

/// For a model that shows nothing in Finder.
final class NothingRevealed: ViewerFileRevealing {
    func reveal(_ url: URL) {}
}

/// For a model that reads no evidence: it finds no repository, so no records and no tasks list (16.20), no specs and
/// no evidence file, and reads no command's capabilities.
nonisolated struct NoEvidence: EvidenceReading {
    func index(of folder: URL) async throws(EvidenceError) -> EvidenceIndex {
        EvidenceIndex(specs: [], records: .noRepository)
    }

    func file(_ relativePath: String, in folder: URL) async throws(EvidenceError) -> EvidenceFile {
        throw .unreadable("CLEARView reads no evidence here.")
    }

    func tasks(of folder: URL) async throws(EvidenceError) -> EvidenceTaskList? {
        nil
    }

    func holdsRepository(_ folder: URL) async -> Bool {
        false
    }

    func worktrees(of folder: URL) async -> [EvidenceWorktree] {
        []
    }

    func capabilities(status: Int32, output: String) -> EvidenceCapabilities {
        .listsNothing
    }
}

/// For a model whose project's `clear/bin/clear` never runs: it allows no folder and runs nothing.
nonisolated struct NoClear: EvidenceClearRunning {
    func isAllowed(_ folder: URL) -> Bool {
        false
    }

    func setAllowed(_ allowed: Bool, for folder: URL) {}

    func run(_ arguments: [String], in folder: URL) async throws(EvidenceError) -> EvidenceClearRun {
        throw .notAllowed
    }
}

/// For a model that finds no Xcode.
final class NoXcode: ViewerFileEditing {
    var isAvailable: Bool { false }

    func edit(_ urls: [URL]) async throws {
        throw XcodeNotInstalled()
    }
}

/// For a model that finds no Markdown Studio.
final class NoMarkdownStudio: ViewerFileEditing {
    var isAvailable: Bool { false }

    func edit(_ urls: [URL]) async throws {
        throw MarkdownStudioNotInstalled()
    }
}

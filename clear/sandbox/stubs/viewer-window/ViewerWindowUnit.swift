// Stub for the auditor's sandbox: satisfies the contract so the evidence compiles. Not the implementation.
import AppKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers
import EvidenceContract
import MarkdownViewContract
import ProjectFilesContract
import ViewerWindowContract

public enum ViewerWindowUnit: ViewerWindowEntryPoint {
    public static var openPanelContentTypes: [UTType] { fatalError("stub: the auditor's sandbox has no implementation") }
    public static var openPanelAllowsMultipleSelection: Bool { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching, editor: any ViewerFileEditing, searcher: any ProjectSearching, revealer: any ViewerFileRevealing, evidence: any EvidenceReading, clear: any EvidenceClearRunning, xcode: any ViewerFileEditing) -> any ViewerModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching, editor: any ViewerFileEditing, searcher: any ProjectSearching, revealer: any ViewerFileRevealing, evidence: any EvidenceReading, xcode: any ViewerFileEditing) -> any ViewerModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching, editor: any ViewerFileEditing, searcher: any ProjectSearching, revealer: any ViewerFileRevealing) -> any ViewerModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching, editor: any ViewerFileEditing, searcher: any ProjectSearching) -> any ViewerModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading, watcher: any ProjectFileWatching, editor: any ViewerFileEditing) -> any ViewerModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading) -> any ViewerModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeMarkdownStudioEditor() -> any ViewerFileEditing { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeFinderRevealer() -> any ViewerFileRevealing { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeXcodeEditor() -> any ViewerFileEditing { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeWindows(makeModel: @escaping () -> any ViewerModeling) -> any ViewerWindowsModeling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeWindowView(windows: any ViewerWindowsModeling, documentView: @escaping ViewerDocumentViewMaker, toolbarItems: AnyView) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeFileMenuItems(windows: any ViewerWindowsModeling) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeFindMenuItems(windows: any ViewerWindowsModeling) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeTabMenuItems(windows: any ViewerWindowsModeling) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func fittedTabTitle(_ title: String, width: Double, measure: (String) -> Double) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func tabTitleWidth(tabsWidth: Double, tabCount: Int) -> Double { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func folderSymbol(_ relativePath: String, in tree: ProjectTree) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func fileSummary(_ text: String) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func folderPurpose(_ relativePath: String, in tree: ProjectTree) -> String? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func folderPageDocument(_ page: ViewerFolderPage) -> MarkdownDocument { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func evidenceFileDocument(_ file: EvidenceFile) -> MarkdownDocument { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func textFileDocument(relativePath: String, text: String) -> MarkdownDocument { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func textFileLanguage(name: String, text: String) -> String? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func evidenceGate2Label(_ gate2: EvidenceGate2) -> ViewerEvidenceLabel? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func evidenceResultLabel(_ clause: EvidenceClause) -> ViewerEvidenceLabel { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func evidenceFlag(_ clause: EvidenceClause) -> ViewerEvidenceLabel? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func evidenceProductCheckLabel(_ clause: EvidenceClause) -> ViewerProductCheckLabel? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func clauseObservation(_ clause: String, in text: String) -> ViewerClauseObservation? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func evidenceTestNote(_ test: EvidenceTest) -> String? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func evidenceRecordsNote(_ records: EvidenceRecords) -> ViewerEvidenceLabel? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func taskGroups(_ list: EvidenceTaskList) -> [ViewerTaskGroup] { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func taskSymbol(_ kind: EvidenceTaskKind) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func taskTitle(_ task: EvidenceTask) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func tasksListNote(_ list: EvidenceTaskList?) -> ViewerEvidenceLabel { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func taskActionTitle(_ kind: EvidenceTaskActionKind) -> String? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func taskConfirmation(_ action: EvidenceTaskAction, of task: EvidenceTask, inFolder folderName: String) -> ViewerTaskConfirmation { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func clearCommandLine(_ arguments: [String]) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func clearCovers(_ subcommand: String, arguments: [String]) -> Bool { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func tasksLackNote(_ subcommand: String) -> ViewerEvidenceLabel { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func clearCapabilitiesNote(_ capabilities: EvidenceCapabilities?) -> ViewerEvidenceLabel? { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func copyCommand(_ command: String, to pasteboard: NSPasteboard) { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func worktreeLabel(_ head: EvidenceWorktreeHead) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func worktreeTitle(_ worktree: EvidenceWorktree) -> String { fatalError("stub: the auditor's sandbox has no implementation") }
}

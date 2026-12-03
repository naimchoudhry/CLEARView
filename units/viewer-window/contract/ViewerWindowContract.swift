// clear-contract: viewer-window
import Foundation
import SwiftUI
import UniformTypeIdentifiers
import MarkdownViewContract
import ProjectFilesContract

// CLEARView's window: the viewer model that holds its state, and the views that show it (viewer-window).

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
}

/// The toolbar's Edit in Markdown Studio button (viewer-window#8.1).
nonisolated public enum ViewerEditButton: Hashable, Sendable {
    /// Markdown Studio isn't installed (viewer-window#8.4).
    case hidden
    /// Markdown Studio is installed, and no file is shown.
    case disabled
    /// Markdown Studio is installed, and a file is shown.
    case enabled
}

/// Opens files in Markdown Studio to edit them (viewer-window, Requirement 8). `app/` passes the one
/// `ViewerWindowEntryPoint.makeMarkdownStudioEditor()` makes.
public protocol ViewerFileEditing: AnyObject {
    /// Whether Markdown Studio is installed now (viewer-window#8.4).
    var isAvailable: Bool { get }
    /// Asks Markdown Studio to open the file. Throws, with a `localizedDescription` to show, when it can't
    /// (viewer-window#8.2, #8.3).
    func edit(_ url: URL) async throws
}

/// The window's state. The window's views show it, and pass the user's actions to it.
public protocol ViewerModeling: AnyObject, Observable {
    var state: ViewerState { get }
    /// The selected file's path relative to the tree's root, or nil (viewer-window#5.3).
    var selection: String? { get }
    /// The relative paths of the folders open in the sidebar (viewer-window#3.2, #5.2).
    var expandedFolders: Set<String> { get }
    var detail: ViewerDetail { get }
    var windowTitle: String { get }
    var windowSubtitle: String { get }
    /// Whether the open panel is showing; the window sets it back to false when the panel closes.
    var isOpenPanelShown: Bool { get set }
    /// The toolbar's Edit in Markdown Studio button (viewer-window#8.1).
    var editButton: ViewerEditButton { get }
    /// An alert to show, or nil; the window sets it back to nil when the alert is dismissed (viewer-window#8.3).
    var alert: ViewerMessage? { get set }

    /// Called once, when the app has finished launching (viewer-window#1.1, #1.2).
    func appDidFinishLaunching()
    /// File ▸ Open… and the Open… buttons (viewer-window#2.2).
    func showOpenPanel()
    /// Opens the first of `urls`: a folder or a Markdown file. The returned task finishes once the scan has returned
    /// and the first file, if any, has been read (viewer-window, Requirements 2–4).
    @discardableResult func open(_ urls: [URL]) -> Task<Void, Never>
    /// Selects a listed file, or nothing; the returned task finishes once it has been read (viewer-window#5.3).
    @discardableResult func select(_ relativePath: String?) -> Task<Void, Never>
    /// Opens or closes a folder in the sidebar (viewer-window#5.2).
    func setFolder(_ relativePath: String, expanded: Bool)
    /// A link in the shown document led to this path (viewer-window#5.4); the task finishes once it is shown.
    @discardableResult func openLinkedFile(_ relativePath: String) -> Task<Void, Never>
    /// The Edit in Markdown Studio button (viewer-window#8.2, #8.3); the task finishes once the editor has answered.
    @discardableResult func editInMarkdownStudio() -> Task<Void, Never>
}

/// Shows a document in the detail pane: the document, the opened folder its images come from, and what to call when
/// a link leads to a local file. `app/` passes the Markdown view's.
public typealias ViewerDocumentViewMaker = (MarkdownDocument, URL, @escaping (String) -> Void) -> AnyView

/// The entry point the evidence and `app/` call: `public enum ViewerWindowUnit: ViewerWindowEntryPoint` in `src/`.
public protocol ViewerWindowEntryPoint {
    /// What the open panel lets the user choose (viewer-window#2.1).
    static var openPanelContentTypes: [UTType] { get }
    static var openPanelAllowsMultipleSelection: Bool { get }
    /// A model that watches the selected file with `watcher` (viewer-window#5.8) and opens files in Markdown Studio
    /// with `editor` (viewer-window, Requirement 8).
    static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                          watcher: any ProjectFileWatching, editor: any ViewerFileEditing) -> any ViewerModeling
    /// A model that watches nothing and finds no Markdown Studio: its `editButton` is always `.hidden`.
    static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading) -> any ViewerModeling
    /// Markdown Studio as installed on this Mac, found by its bundle identifier (viewer-window#8.4).
    static func makeMarkdownStudioEditor() -> any ViewerFileEditing
    /// The window's content: sidebar, detail pane and open panel, showing `model`.
    static func makeWindowView(model: any ViewerModeling, documentView: @escaping ViewerDocumentViewMaker) -> AnyView
}

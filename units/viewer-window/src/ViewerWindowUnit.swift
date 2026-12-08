// clear-implements: viewer-window#2.1
// clear-implements: viewer-window#5.9
// clear-implements: viewer-window#5.13
// clear-implements: viewer-window#8.1
// clear-implements: viewer-window#8.4
// clear-implements: viewer-window#9.1
// clear-implements: viewer-window#10.8
// clear-implements: viewer-window#12.4
// clear-implements: viewer-window#14.2
// clear-implements: viewer-window#14.5
// clear-implements: viewer-window#14.6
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
                                 searcher: any ProjectSearching, revealer: any ViewerFileRevealing) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor, searcher: searcher,
                    revealer: revealer)
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                                 watcher: any ProjectFileWatching, editor: any ViewerFileEditing,
                                 searcher: any ProjectSearching) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor, searcher: searcher,
                    revealer: NothingRevealed())
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading,
                                 watcher: any ProjectFileWatching, editor: any ViewerFileEditing) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor, searcher: NothingSearched(),
                    revealer: NothingRevealed())
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading) -> any ViewerModeling {
        ViewerModel(scanner: scanner, reader: reader, watcher: UnwatchedFiles(), editor: NoMarkdownStudio(),
                    searcher: NothingSearched(), revealer: NothingRevealed())
    }

    public static func makeMarkdownStudioEditor() -> any ViewerFileEditing {
        MarkdownStudioEditor()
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

/// For a model that finds no Markdown Studio.
final class NoMarkdownStudio: ViewerFileEditing {
    var isAvailable: Bool { false }

    func edit(_ urls: [URL]) async throws {
        throw MarkdownStudioNotInstalled()
    }
}

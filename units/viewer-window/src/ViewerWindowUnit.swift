// clear-implements: viewer-window#2.1
// clear-implements: viewer-window#8.1
// clear-implements: viewer-window#8.4
import Foundation
import ProjectFilesContract
import SwiftUI
import UniformTypeIdentifiers
import ViewerWindowContract

/// The viewer-window unit: CLEARView's window and the model behind it.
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
                                 watcher: any ProjectFileWatching, editor: any ViewerFileEditing) -> any ViewerModeling
    {
        ViewerModel(scanner: scanner, reader: reader, watcher: watcher, editor: editor)
    }

    public static func makeModel(scanner: any ProjectScanning, reader: any ProjectFileReading) -> any ViewerModeling {
        ViewerModel(scanner: scanner, reader: reader, watcher: UnwatchedFiles(), editor: NoMarkdownStudio())
    }

    public static func makeMarkdownStudioEditor() -> any ViewerFileEditing {
        MarkdownStudioEditor()
    }

    public static func makeWindowView(model: any ViewerModeling, documentView: @escaping ViewerDocumentViewMaker)
        -> AnyView
    {
        AnyView(ViewerWindowView(model: model, documentView: documentView))
    }
}

/// For a model that watches nothing: no file ever changes.
nonisolated struct UnwatchedFiles: ProjectFileWatching {
    func changes(of url: URL) -> AsyncStream<Void> {
        AsyncStream { _ in }
    }
}

/// For a model that finds no Markdown Studio.
final class NoMarkdownStudio: ViewerFileEditing {
    var isAvailable: Bool { false }

    func edit(_ url: URL) async throws {
        throw MarkdownStudioNotInstalled()
    }
}

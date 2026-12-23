// clear-implements: help#2.3
// clear-implements: help#2.4
// clear-implements: help#4.3
// clear-implements: help#4.17
// clear-implements: help#5.2
// clear-implements: markdown-view#2.4
// clear-implements: view-options#1.1
// clear-implements: view-options#4.1
// clear-implements: viewer-window#5.8
// clear-implements: viewer-window#5.13
// clear-implements: viewer-window#8.4
// clear-implements: viewer-window#11.2
// clear-implements: viewer-window#12.4
// clear-implements: viewer-window#15.1
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#15.16
// clear-implements: viewer-window#16.8
import AppKit
import Evidence
import EvidenceContract
import Help
import HelpContract
import MarkdownView
import MarkdownViewContract
import ProjectFiles
import SwiftUI
import ViewOptions
import ViewOptionsContract
import ViewerWindow
import ViewerWindowContract

/// The app-wide objects, one each, made at launch and passed to the windows and menus that need them.
final class AppServices {
    let defaults = UserDefaults.standard

    let zoom: any ViewZoomControlling
    let pinch: any PinchToZooming
    let appearance: any AppAppearanceControlling
    let windows: any ViewerWindowsModeling
    let guideNavigation: any GuideNavigating
    let versionHistoryMarkdown: String

    init() {
        zoom = ViewOptionsUnit.makeZoom(defaults: defaults)
        pinch = ViewOptionsUnit.makePinchToZoom(zoom: zoom)
        // Sets the whole app's appearance, including the pages' `prefers-color-scheme`.
        appearance = ViewOptionsUnit.makeAppearance(defaults: defaults) { appearance in
            switch appearance {
            case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
            case .system: NSApp.appearance = nil
            case .light: NSApp.appearance = NSAppearance(named: .aqua)
            }
        }
        // Each window's model watches the shown file, opens files in Markdown Studio, searches the project, shows
        // files in Finder, reads a CLEAR project's evidence, runs its clear/bin/clear in a project the person allows,
        // and opens evidence files in Xcode. The allowed projects are kept in the app's defaults.
        let clear = EvidenceUnit.makeClearRunner(defaults: defaults)
        windows = ViewerWindowUnit.makeWindows {
            ViewerWindowUnit.makeModel(scanner: ProjectFilesUnit.makeScanner(), reader: ProjectFilesUnit.makeReader(),
                                       watcher: ProjectFilesUnit.makeWatcher(),
                                       editor: ViewerWindowUnit.makeMarkdownStudioEditor(),
                                       searcher: ProjectFilesUnit.makeSearcher(),
                                       revealer: ViewerWindowUnit.makeFinderRevealer(),
                                       evidence: EvidenceUnit.makeReader(), clear: clear,
                                       xcode: ViewerWindowUnit.makeXcodeEditor())
        }
        guideNavigation = HelpUnit.makeGuideNavigation()
        versionHistoryMarkdown = HelpUnit.versionHistoryMarkdown(
            currentVersion: HelpUnit.versionText(bundleInfo: Bundle.main.infoDictionary))
    }

    /// What the CLEAR Command window knows of the command of the project in the viewer window in front.
    var clearCommandListing: ClearCommandListing {
        guard let model = windows.frontModel, model.isCLEARProject, case .open(let tree) = model.state else {
            return .noProject
        }
        let project = tree.root.lastPathComponent
        guard model.isClearAllowed else { return .notAllowed(project: project) }
        switch model.clearCapabilities {
        case .lists(let subcommands)?: return .lists(project: project, subcommands: subcommands)
        case .listsNothing?: return .listsNothing(project: project)
        case .unreadable(let reason)?: return .unreadable(project: project, reason: reason)
        case nil:
            if let failure = model.clearCapabilitiesFailure, !model.isCheckingClearCapabilities {
                return .unreadable(project: project, reason: failure)
            }
            return .checking(project: project)
        }
    }

    /// Whether Help ▸ CLEAR Command Help shows: while the viewer window in front has a CLEAR project open.
    var showsClearCommand: Bool {
        windows.frontModel?.isCLEARProject ?? false
    }

    /// A tab's document, in the Markdown view at the app's zoom.
    var documentView: ViewerDocumentViewMaker {
        { [zoom] request in
            MarkdownViewUnit.makeView(
                document: request.document,
                configuration: MarkdownViewConfiguration(root: request.root, onOpenLocalFile: request.onOpenLocalFile,
                                                         zoom: zoom.zoom, onFinderReady: request.onFinderReady,
                                                         onFindResult: request.onFindResult))
        }
    }

    /// The Dark Mode menu and the zoom buttons, at the toolbar's right-hand end.
    var toolbarItems: AnyView {
        AnyView(Group {
            ViewOptionsUnit.makeDarkModeMenu(appearance: appearance)
            ViewOptionsUnit.makeZoomButtons(zoom: zoom)
        })
    }

    /// Markdown shown read-only at the app's zoom, for the guide and Version History. Each text gets its own path, so
    /// another section starts at the top.
    var renderReadOnly: (String) -> AnyView {
        { [zoom] markdown in
            MarkdownViewUnit.makeView(
                document: MarkdownDocument(text: markdown, relativePath: "Help/\(markdown.hashValue.magnitude).md"),
                configuration: MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, zoom: zoom.zoom))
        }
    }
}

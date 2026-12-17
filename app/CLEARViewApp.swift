// clear-implements: help#1.2
// clear-implements: help#1.3
// clear-implements: help#1.5
// clear-implements: help#2.1
// clear-implements: help#4.1
// clear-implements: help#5.1
// clear-implements: help#5.2
// clear-implements: view-options#2.5
// clear-implements: view-options#4.5
// clear-implements: viewer-window#7.2
// clear-implements: viewer-window#7.4
// clear-implements: viewer-window#9.1
// clear-implements: viewer-window#9.2
// clear-implements: viewer-window#9.3
// clear-implements: viewer-window#9.5
// clear-implements: viewer-window#9.8
// clear-implements: viewer-window#9.12
// clear-implements: viewer-window#10.9
// clear-implements: viewer-window#13.9
import Help
import HelpContract
import SwiftUI
import ViewOptions
import ViewerWindow
import ViewerWindowContract

/// The composition root: any number of viewer windows, each showing the model the window set gives it, with the
/// Markdown view in its tabs; the menus; and the help windows.
@main
struct CLEARViewApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: CLEARViewAppDelegate

    private var services: AppServices { appDelegate.services }

    var body: some Scene {
        WindowGroup("CLEARView", id: ViewerWindowNames.windowGroupID) {
            ViewerWindowUnit.makeWindowView(windows: services.windows, documentView: services.documentView,
                                            toolbarItems: services.toolbarItems)
                .frame(minWidth: 640, minHeight: 400)
        }
        .defaultSize(width: 1100, height: 760)
        // The folders and files Finder hands the app go to the app delegate, and the window set opens their windows.
        // Left to itself, SwiftUI would open windows of its own for them, or show them in a Help window.
        .handlesExternalEvents(matching: [])
        // Each launch starts with one window, for whatever the app is asked to open.
        .restorationBehavior(.disabled)
        .commands {
            ViewerCommands(services: services)
            HelpCommands(services: services)
        }

        Window(HelpWindows.guideWindowTitle, id: HelpWindows.guideWindowID) {
            HelpUnit.makeGuideView(navigation: services.guideNavigation, render: services.renderReadOnly)
        }
        .defaultSize(width: HelpWindows.guideDefaultWidth, height: HelpWindows.guideDefaultHeight)
        // As the viewer windows: none comes back after a crash or a force quit (9.12).
        .restorationBehavior(.disabled)
        .handlesExternalEvents(matching: [])

        Window(HelpWindows.versionHistoryWindowTitle, id: HelpWindows.versionHistoryWindowID) {
            HelpUnit.makeVersionHistoryView(markdown: services.versionHistoryMarkdown, render: services.renderReadOnly)
        }
        .defaultSize(width: HelpWindows.versionHistoryDefaultWidth, height: HelpWindows.versionHistoryDefaultHeight)
        .restorationBehavior(.disabled)
        .handlesExternalEvents(matching: [])

        Window(HelpWindows.clearCommandWindowTitle, id: HelpWindows.clearCommandWindowID) {
            HelpUnit.makeClearCommandView(listing: { [services] in services.clearCommandListing },
                                          check: { [services] in services.windows.frontModel?.checkClearCapabilities() },
                                          render: services.renderReadOnly)
        }
        .defaultSize(width: HelpWindows.clearCommandDefaultWidth, height: HelpWindows.clearCommandDefaultHeight)
        .restorationBehavior(.disabled)
        .handlesExternalEvents(matching: [])
    }
}

/// The File, Edit ▸ Find, View and Window menus' items, each acting on the window in front.
struct ViewerCommands: Commands {
    let services: AppServices

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            ViewerWindowUnit.makeFileMenuItems(windows: services.windows)
        }
        // Close Tab and Close Window, above, take the place of the standard Close.
        CommandGroup(replacing: .saveItem) {}
        CommandGroup(replacing: .textEditing) {
            ViewerWindowUnit.makeFindMenuItems(windows: services.windows)
        }
        CommandGroup(before: .toolbar) {
            ViewOptionsUnit.makeZoomMenuItems(zoom: services.zoom)
            Divider()
            ViewOptionsUnit.makeDarkModeMenuItems(appearance: services.appearance)
            Divider()
        }
        CommandGroup(after: .windowSize) {
            Divider()
            ViewerWindowUnit.makeTabMenuItems(windows: services.windows)
        }
    }
}

/// Replaces the standard Help menu with the guide's sections, CLEAR Command Help in a CLEAR project, and Version
/// History.
struct HelpCommands: Commands {
    let services: AppServices
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .help) {
            HelpUnit.makeHelpMenuItems(navigation: services.guideNavigation,
                                       showsClearCommand: { [services] in services.showsClearCommand },
                                       openWindow: { [openWindow] id in openWindow(id: id) })
        }
    }
}

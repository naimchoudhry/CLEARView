// clear-implements: view-options#3.1
// clear-implements: view-options#4.3
// clear-implements: viewer-window#1.1
// clear-implements: viewer-window#1.2
// clear-implements: viewer-window#7.3
// clear-implements: viewer-window#9.1
// clear-implements: viewer-window#9.3
// clear-implements: viewer-window#9.7
// clear-implements: viewer-window#9.8
// clear-implements: viewer-window#9.12
import AppKit

/// Owns the app-wide objects; passes the app's launch, and the folders and files Finder hands it, to the window set.
final class CLEARViewAppDelegate: NSObject, NSApplicationDelegate {
    let services = AppServices()
    private var hasFinishedLaunching = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        // The app's own tabs take the place of macOS's window tabs.
        NSWindow.allowsAutomaticWindowTabbing = false
        // Before any window, or the open panel, appears.
        services.appearance.applyStoredAppearance()
        services.pinch.start()
    }

    /// At launch this comes before `applicationDidFinishLaunching`, so the items wait for windows of their own.
    func application(_ application: NSApplication, open urls: [URL]) {
        let aViewerWindowIsOpen = !services.windows.models.isEmpty
        services.windows.open(urls)
        // With no viewer window open, as when only a Help window is, there's none to open the items' windows.
        if hasFinishedLaunching, !aViewerWindowIsOpen {
            openViewerWindow()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        hasFinishedLaunching = true
        services.windows.appDidFinishLaunching()
        // Launched to open items, SwiftUI opens no window, as no scene takes them (`handlesExternalEvents`), so the
        // app opens the window the first item waits for. Nor does it open one on the launch after a crash or a force
        // quit (9.12).
        if !NSApp.windows.contains(where: \.isVisible) {
            openViewerWindow()
        }
    }

    /// Opens a viewer window from outside any window, where SwiftUI's `openWindow` isn't to hand: AppKit's request
    /// for an untitled window, which SwiftUI answers with a window of the app's window group.
    private func openViewerWindow() {
        _ = NSApp.delegate?.applicationOpenUntitledFile?(NSApp)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

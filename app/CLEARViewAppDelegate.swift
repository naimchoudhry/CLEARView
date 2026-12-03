// clear-implements: viewer-window#1.1
// clear-implements: viewer-window#1.2
// clear-implements: viewer-window#5.8
// clear-implements: viewer-window#7.1
// clear-implements: viewer-window#7.3
// clear-implements: viewer-window#8.2
import AppKit
import ProjectFiles
import ViewerWindow
import ViewerWindowContract

/// Passes the app's launch and the folders and files Finder hands it to the viewer model, which watches the shown
/// file and can open it in Markdown Studio.
final class CLEARViewAppDelegate: NSObject, NSApplicationDelegate {
    let model = ViewerWindowUnit.makeModel(scanner: ProjectFilesUnit.makeScanner(), reader: ProjectFilesUnit.makeReader(),
                                           watcher: ProjectFilesUnit.makeWatcher(),
                                           editor: ViewerWindowUnit.makeMarkdownStudioEditor())

    /// At launch this comes before `applicationDidFinishLaunching`, so the model knows not to show the open panel.
    func application(_ application: NSApplication, open urls: [URL]) {
        model.open(urls)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        model.appDidFinishLaunching()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

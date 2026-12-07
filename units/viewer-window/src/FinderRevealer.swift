// clear-implements: viewer-window#5.13
import AppKit
import ViewerWindowContract

/// Finder, which comes to the front showing the folder that holds a file or folder, with it selected.
final class FinderRevealer: ViewerFileRevealing {
    /// macOS lets a sandboxed app show Finder the files it can read, as the opened folder's are.
    func reveal(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}

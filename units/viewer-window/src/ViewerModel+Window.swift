// clear-implements: viewer-window#1.3
// clear-implements: viewer-window#3.3
// clear-implements: viewer-window#3.4
// clear-implements: viewer-window#3.6
// clear-implements: viewer-window#5.12
// clear-implements: viewer-window#6.1
// clear-implements: viewer-window#6.3
// clear-implements: viewer-window#10.2
import Foundation
import ProjectFilesContract
import ViewerWindowContract

/// What the window shows: the current tab's file or folder, the detail pane, and the window's title and subtitle.
extension ViewerModel {
    var selection: String? {
        currentTab?.shown?.relativePath
    }

    var detail: ViewerDetail {
        currentTab?.detail ?? .message(windowMessage)
    }

    var windowTitle: String {
        switch state {
        case .nothingOpen, .failed:
            "CLEARView"
        case .loading(let url):
            url.lastPathComponent
        case .open(let tree):
            tree.kind == .folder ? tree.name : tree.firstFile?.name ?? tree.name
        }
    }

    var windowSubtitle: String {
        guard case .open(let tree) = state, tree.kind == .folder else { return "" }
        return selection ?? ""
    }

    /// What the detail pane says while there are no tabs: nothing open, loading, or opening failed.
    private var windowMessage: ViewerMessage {
        switch state {
        case .nothingOpen: ViewerMessages.nothingOpen
        case .loading(let url): ViewerMessages.opening(url)
        case .failed(let url, let error): ViewerMessages.cantOpen(url, error)
        case .open(let tree): noFileMessage(tree)
        }
    }

    /// What a tab showing neither a file nor a folder says.
    func noFileMessage(_ tree: ProjectTree) -> ViewerMessage {
        tree.items.isEmpty ? ViewerMessages.noMarkdownFiles(openedURL ?? tree.root) : ViewerMessages.noFileSelected
    }
}

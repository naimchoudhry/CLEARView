// clear-implements: viewer-window#1.3
// clear-implements: viewer-window#3.3
// clear-implements: viewer-window#3.4
// clear-implements: viewer-window#3.6
// clear-implements: viewer-window#5.12
// clear-implements: viewer-window#6.4
// clear-implements: viewer-window#6.5
// clear-implements: viewer-window#10.2
import EvidenceContract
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
            tree.kind == .folder ? folderTitle(tree) : tree.firstFile?.name ?? tree.name
        }
    }

    /// An opened folder's title, the first that applies (6.5): in a linked worktree where it or its main checkout is a
    /// CLEAR project, the main checkout's folder's name, so that every window of one project has one title; in a CLEAR
    /// project, its folder's own name, not its README's heading; else the project's name, as the scanner gives it.
    private func folderTitle(_ tree: ProjectTree) -> String {
        let isCLEARTree = ViewerFolderSymbol.isCLEARProject(tree)
        if let asked = worktrees.first(where: \.isAskedAbout), !asked.isMain,
           let main = worktrees.first(where: \.isMain), isCLEARTree || main.isCLEARProject {
            return main.folder.lastPathComponent
        }
        return isCLEARTree ? tree.root.lastPathComponent : tree.name
    }

    var windowSubtitle: String {
        guard case .open(let tree) = state, tree.kind == .folder else { return "" }
        // What the opened folder has checked out, then the current tab's path (6.4).
        let label = worktrees.first(where: \.isAskedAbout).map { ViewerWorktreeLabels.label($0.head) } ?? ""
        let path = selection ?? ""
        return label.isEmpty || path.isEmpty ? label + path : "\(label) — \(path)"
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

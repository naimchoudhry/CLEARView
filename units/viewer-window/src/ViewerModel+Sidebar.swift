// clear-implements: viewer-window#12.15
// clear-implements: viewer-window#14.5
// clear-implements: viewer-window#15.11
// clear-implements: viewer-window#16.16
// clear-implements: viewer-window#18.1
// clear-implements: viewer-window#18.6
import EvidenceContract
import Foundation
import ViewerWindowContract

/// The sidebar's sections: Files and Search, and Evidence and Tasks in a CLEAR project or in a worktree that shows its
/// main checkout's; and the chosen one, read again when the window becomes key.
extension ViewerModel {
    /// Evidence and Tasks are offered only while the opened tree lists `clear/rules.md`, or the window shows its main
    /// checkout's (12.15, 18.6).
    var sidebarModes: [ViewerSidebarMode] {
        sectionsFolder != nil ? [.files, .evidence, .tasks, .search] : [.files, .search]
    }

    /// The main checkout whose Evidence and Tasks the window shows, for reading: while the opened folder is a linked
    /// worktree that isn't a CLEAR project, and its main checkout is one (18.6).
    var sectionsCheckout: EvidenceWorktree? {
        guard case .open(let tree) = state, !ViewerFolderSymbol.isCLEARProject(tree),
              let asked = worktrees.first(where: \.isAskedAbout), !asked.isMain,
              let main = worktrees.first(where: \.isMain), main.isCLEARProject else { return nil }
        return main
    }

    /// The folder whose evidence index and tasks list the two sections show: the opened one when it is a CLEAR
    /// project, else its main checkout's (18.6); nil when the sidebar has no such sections.
    var sectionsFolder: URL? {
        guard case .open(let tree) = state else { return nil }
        return ViewerFolderSymbol.isCLEARProject(tree) ? tree.root : sectionsCheckout?.folder
    }

    /// Choosing a section the sidebar doesn't offer changes nothing; choosing Evidence reads the index again, and
    /// choosing Tasks reads the list again, refreshing it when it needs it, and watches its file while Tasks shows
    /// (12.15, 15.11, 16.16).
    var sidebarMode: ViewerSidebarMode {
        get {
            sidebarModes.contains(chosenSidebarMode) ? chosenSidebarMode : .files
        }
        set {
            guard sidebarModes.contains(newValue) else { return }
            chosenSidebarMode = newValue
            switch newValue {
            case .evidence: readEvidence()
            case .tasks: readTasksAndRefreshIfNeeded()
            case .files, .search: break
            }
            watchTasksWhileShown()
        }
    }

    /// Whether the opened tree is a CLEAR project's: its folders' pages say what they are for (14.5).
    var isCLEARProject: Bool {
        if case .open(let tree) = state { ViewerFolderSymbol.isCLEARProject(tree) } else { false }
    }

    @discardableResult func windowDidBecomeKey() -> Task<Void, Never> {
        guard !hasClosed else { return Task {} }
        // The worktrees are read again whatever the sidebar shows (18.1).
        let worktreesRead = readWorktrees()
        let sectionRead: Task<Void, Never> = switch sidebarMode {
        case .evidence: readEvidence()
        case .tasks: readTasksAndRefreshIfNeeded()
        case .files, .search: Task {}
        }
        return Task {
            await sectionRead.value
            await worktreesRead.value
        }
    }

    /// Back to Files when Evidence or Tasks was chosen and the tree now open has no such section (12.15).
    func leaveSectionsIfNotOffered() {
        if !sidebarModes.contains(chosenSidebarMode) {
            chosenSidebarMode = .files
        }
    }
}

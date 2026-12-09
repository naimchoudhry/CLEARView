// clear-implements: viewer-window#12.12
// clear-implements: viewer-window#14.5
// clear-implements: viewer-window#15.11
// clear-implements: viewer-window#16.16
import ViewerWindowContract

/// The sidebar's sections: Files and Search, and Evidence and Tasks in a CLEAR project; and the chosen one, read again
/// when the window becomes key.
extension ViewerModel {
    /// Evidence and Tasks are offered only while the opened tree lists `clear/rules.md` (12.12).
    var sidebarModes: [ViewerSidebarMode] {
        isCLEARProject ? [.files, .evidence, .tasks, .search] : [.files, .search]
    }

    /// Choosing a section the sidebar doesn't offer changes nothing; choosing Evidence reads the index again, and
    /// choosing Tasks reads the list again, refreshing it when it needs it, and watches its file while Tasks shows
    /// (12.12, 15.11, 16.16).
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
        switch sidebarMode {
        case .evidence: return readEvidence()
        case .tasks: return readTasksAndRefreshIfNeeded()
        case .files, .search: return Task {}
        }
    }

    /// Back to Files when Evidence or Tasks was chosen and the tree now open has no such section (12.12).
    func leaveSectionsIfNotOffered() {
        if !sidebarModes.contains(chosenSidebarMode) {
            chosenSidebarMode = .files
        }
    }
}

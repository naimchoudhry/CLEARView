// clear-implements: viewer-window#5.8
// clear-implements: viewer-window#5.10
// clear-implements: viewer-window#5.11
// clear-implements: viewer-window#5.12
// clear-implements: viewer-window#10.2
// clear-implements: viewer-window#10.4
// clear-implements: viewer-window#10.15
// clear-implements: viewer-window#15.8
// clear-implements: viewer-window#15.10
// clear-implements: viewer-window#15.16
import ProjectFilesContract

/// What the current tab shows: a listed file, a listed folder's page or an evidence file's page, chosen in the sidebar
/// or by a link.
extension ViewerModel {
    @discardableResult func select(_ relativePath: String?) -> Task<Void, Never> {
        guard case .open(let tree) = state, let current = currentIndex else { return Task {} }
        var item: ShownItem?
        if let relativePath {
            guard let listed = listedItem(relativePath) else { return Task {} }
            item = listed
        }
        let before = TabContent(tab: openTabs[current])
        let showing = showInCurrentTab(item, tree: tree)
        beforeLastSelect = before
        return showing
    }

    @discardableResult func openLinkedFile(_ relativePath: String) -> Task<Void, Never> {
        guard case .open(let tree) = state, let current = currentIndex else { return Task {} }
        if case .evidenceFile(let file) = openTabs[current].detail {
            // An evidence file's page leads only to the files it uses, from the top, with the find bar hidden (15.10).
            guard file.uses.contains(relativePath) else { return Task {} }
            beforeLastSelect = nil
            let hiding = hideFindBar()
            let showing = showInCurrentTab(.evidence(relativePath), tree: tree)
            return Task {
                await hiding.value
                await showing.value
            }
        }
        guard let item = listedItem(relativePath) else { return Task {} }
        expandedFolders.formUnion(Self.folders(holding: relativePath))
        beforeLastSelect = nil
        return showInCurrentTab(item, tree: tree)
    }

    /// Shows a listed file or folder, an evidence file's page, or none of them, in the current tab: a file is read now
    /// and watched, a folder's page is made now, and an evidence file is read now.
    func showInCurrentTab(_ item: ShownItem?, tree: ProjectTree) -> Task<Void, Never> {
        guard let current = currentIndex else { return Task {} }
        let id = openTabs[current].id
        openTabs[current].shown = item
        pendingResults[id] = nil
        watch(item)
        guard let item else {
            cancelRead()
            openTabs[current].detail = .message(noFileMessage(tree))
            return Task {}
        }
        return load(item, intoTab: id)
    }
}

/// What a tab shows: a listed file, a listed folder's page, or an evidence file's page, by its path (15.8).
enum ShownItem: Equatable {
    case file(ProjectFile)
    case folder(ProjectFolder)
    case evidence(String)

    var relativePath: String {
        switch self {
        case .file(let file): file.relativePath
        case .folder(let folder): folder.relativePath
        case .evidence(let path): path
        }
    }

    var isEvidence: Bool {
        if case .evidence = self { true } else { false }
    }
}

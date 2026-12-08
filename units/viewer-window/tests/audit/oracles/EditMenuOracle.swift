import Foundation
import ViewerWindowContract
import ProjectFilesContract

/// A slow, obviously correct reading of viewer-window 8.5 to 8.7 over a tree, from the clauses alone.
nonisolated enum EditMenuOracle {
    /// The listed files directly in the folder at `path`, in the sidebar's order; nil when no folder is listed there.
    static func directFiles(ofFolder path: String, in tree: ProjectTree) -> [ProjectFile]? {
        guard let items = folderItems(path, in: tree.items) else { return nil }
        return items.compactMap { item in
            if case .file(let file) = item { return file }
            return nil
        }
    }

    private static func folderItems(_ path: String, in items: [ProjectItem]) -> [ProjectItem]? {
        for item in items {
            if case .folder(let folder) = item {
                if folder.relativePath == path { return folder.items }
                if let found = folderItems(path, in: folder.items) { return found }
            }
        }
        return nil
    }

    static func isListedFile(_ path: String, in tree: ProjectTree) -> Bool {
        TreeOracle.allFiles(tree.items).contains { $0.relativePath == path }
    }

    /// The menu item 8.5 describes for a tree that is open (not loading, not failed) when Markdown Studio is or isn't
    /// installed.
    static func item(for path: String, in tree: ProjectTree, installed: Bool) -> ViewerEditMenuItem {
        guard installed else { return .hidden }
        if isListedFile(path, in: tree) { return .editFile }
        if let files = directFiles(ofFolder: path, in: tree), !files.isEmpty { return .editAllFiles }
        return .hidden
    }

    /// Every path worth asking about: listed files and folders, and paths that aren't listed.
    static func probes(for tree: ProjectTree) -> [String] {
        TreeOracle.allFiles(tree.items).map(\.relativePath) + TreeOracle.allFolders(tree.items)
            + ["", "/", "nope.md", "nope", "README.md/", "../README.md", "/tmp/P/README.md", "a.md.md"]
    }
}

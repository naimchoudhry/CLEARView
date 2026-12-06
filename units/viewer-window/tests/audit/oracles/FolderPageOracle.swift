import Foundation
import ViewerWindowContract
import ProjectFilesContract

/// A folder's page, written from viewer-window#14.1 and #14.4 for a tree that is not a CLEAR project's, where every
/// file reads as the harness's default text (`text of <path>`), which `fileSummary` gives back whole: it holds one
/// sentence with no end mark.
nonisolated enum FolderPageOracle {
    static func items(ofFolder path: String, in items: [ProjectItem]) -> [ProjectItem]? {
        for item in items {
            if case .folder(let folder) = item {
                if folder.relativePath == path { return folder.items }
                if path.hasPrefix(folder.relativePath + "/"), let found = Self.items(ofFolder: path, in: folder.items) { return found }
            }
        }
        return nil
    }

    static func defaultText(_ path: String) -> String { "text of /tmp/P/\(path)" }

    /// The entries of the page of `folder`, in the sidebar's order, with the harness's default file text.
    static func entries(ofFolder folder: String, in tree: ProjectTree) -> [ViewerFolderEntry] {
        (items(ofFolder: folder, in: tree.items) ?? []).map { item in
            switch item {
            case .file(let file):
                return ViewerFolderEntry(name: file.name, relativePath: file.relativePath, isFolder: false, summary: defaultText(file.relativePath))
            case .folder(let sub):
                return ViewerFolderEntry(name: sub.name, relativePath: sub.relativePath, isFolder: true, summary: line(of: sub))
            }
        }
    }

    /// 14.4 outside a CLEAR project: the summary of its README, in any letter case, else what it holds, counted.
    static func line(of folder: ProjectFolder) -> String {
        for item in folder.items {
            if case .file(let file) = item {
                let lower = file.name.lowercased()
                if lower == "readme.md" || lower == "readme.markdown" { return defaultText(file.relativePath) }
            }
        }
        return counted(folder.items)
    }

    static func counted(_ items: [ProjectItem]) -> String {
        var files = 0, folders = 0
        for item in items { if case .file = item { files += 1 } else { folders += 1 } }
        var parts: [String] = []
        if files > 0 { parts.append("\(files) file\(files == 1 ? "" : "s")") }
        if folders > 0 { parts.append("\(folders) folder\(folders == 1 ? "" : "s")") }
        return parts.joined(separator: " and ")
    }

    /// A folder's and a file's path are listed.
    static func listedFolders(_ tree: ProjectTree) -> [String] { TreeOracle.allFolders(tree.items) }
}

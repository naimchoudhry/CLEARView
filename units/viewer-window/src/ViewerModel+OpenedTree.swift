// clear-implements: viewer-window#3.2
// clear-implements: viewer-window#5.2
// clear-implements: viewer-window#5.10
// clear-implements: viewer-window#5.11
// clear-implements: viewer-window#8.7
// clear-implements: viewer-window#10.5
// clear-implements: viewer-window#12.4
// clear-implements: viewer-window#12.6
// clear-implements: viewer-window#15.6
// clear-implements: viewer-window#15.8
// clear-implements: viewer-window#15.9
// clear-implements: viewer-window#16.5
import ProjectFilesContract

/// The opened tree: the files and folders it lists, and which of its folders are open in the sidebar.
extension ViewerModel {
    func setFolder(_ relativePath: String, expanded: Bool) {
        guard listedFolders[relativePath] != nil else { return }
        if expanded {
            expandedFolders.insert(relativePath)
        } else {
            expandedFolders.remove(relativePath)
        }
    }

    func list(_ items: [ProjectItem]) {
        for item in items {
            switch item {
            case .file(let file):
                listedFiles[file.relativePath] = file
                filesInListOrder.append(file)
            case .folder(let folder):
                listedFolders[folder.relativePath] = folder
                list(folder.items)
            }
        }
    }

    /// The listed file or folder at a path, or nil.
    func listedItem(_ relativePath: String) -> ShownItem? {
        if let file = listedFiles[relativePath] { return .file(file) }
        return listedFolders[relativePath].map(ShownItem.folder)
    }

    /// The files listed directly in a folder, in the sidebar's order, leaving out those in its sub-folders (8.7).
    static func files(listedDirectlyIn folder: ProjectFolder) -> [ProjectFile] {
        folder.items.compactMap { item in
            if case .file(let file) = item { file } else { nil }
        }
    }

    /// A path's last name: `units/u/tests/audit/a/ATests.swift` → `ATests.swift`.
    static func name(of relativePath: String) -> String {
        relativePath.split(separator: "/").last.map(String.init) ?? relativePath
    }

    /// The folders that hold a path: `specs/a/x.md` → `specs`, `specs/a`.
    static func folders(holding relativePath: String) -> Set<String> {
        let names = relativePath.split(separator: "/").dropLast()
        return Set(names.indices.map { names[...$0].joined(separator: "/") })
    }
}

import Foundation
import ProjectFilesContract

/// Slow, obviously correct helpers over trees, written from project-files#2.15, #2.7 and #2.16 and viewer-window#3.2.
nonisolated enum TreeOracle {
    /// A folder tree for the given file paths (names with `/` between), listed as project-files#2.15:
    /// within each folder, files first, then folders, each group in `localizedStandardCompare` order.
    static func folderTree(root: URL, name: String, files: [String]) -> ProjectTree {
        let items = items(under: "", files: files, root: root)
        return ProjectTree(kind: .folder, root: root, name: name, items: items, firstFile: first(in: items))
    }

    static func singleFileTree(folder: URL, fileName: String) -> ProjectTree {
        let file = ProjectFile(name: fileName, relativePath: fileName, url: folder.appendingPathComponent(fileName))
        return ProjectTree(kind: .singleFile, root: folder, name: fileName, items: [.file(file)], firstFile: file)
    }

    private static func items(under prefix: String, files: [String], root: URL) -> [ProjectItem] {
        var fileNames: [String] = []
        var folderNames: [String] = []
        for path in files where path.hasPrefix(prefix) {
            let rest = String(path.dropFirst(prefix.count))
            let parts = rest.split(separator: "/").map(String.init)
            if parts.count == 1 {
                if !fileNames.contains(parts[0]) { fileNames.append(parts[0]) }
            } else if let head = parts.first, !folderNames.contains(head) {
                folderNames.append(head)
            }
        }
        let order: (String, String) -> Bool = { $0.localizedStandardCompare($1) == .orderedAscending }
        var result: [ProjectItem] = []
        for name in fileNames.sorted(by: order) {
            let path = prefix + name
            result.append(.file(ProjectFile(name: name, relativePath: path, url: root.appendingPathComponent(path))))
        }
        for name in folderNames.sorted(by: order) {
            let path = prefix + name
            let inner = items(under: path + "/", files: files, root: root)
            result.append(.folder(ProjectFolder(name: name, relativePath: path, items: inner)))
        }
        return result
    }

    static func first(in items: [ProjectItem]) -> ProjectFile? {
        for item in items {
            switch item {
            case .file(let file):
                let name = file.name.lowercased()
                if name.hasSuffix(".md") || name.hasSuffix(".markdown") { return file }  // project-files#2.16
            case .folder(let folder): if let found = first(in: folder.items) { return found }
            }
        }
        return nil
    }

    static func allFiles(_ items: [ProjectItem]) -> [ProjectFile] {
        items.flatMap { item -> [ProjectFile] in
            switch item {
            case .file(let file): [file]
            case .folder(let folder): allFiles(folder.items)
            }
        }
    }

    static func allFolders(_ items: [ProjectItem]) -> [String] {
        items.flatMap { item -> [String] in
            switch item {
            case .file: []
            case .folder(let folder): [folder.relativePath] + allFolders(folder.items)
            }
        }
    }

    /// `specs/a/x.md` → {`specs`, `specs/a`}.
    static func ancestorFolders(of path: String) -> Set<String> {
        let parts = path.split(separator: "/").map(String.init)
        var result: Set<String> = []
        guard parts.count > 1 else { return result }
        for count in 1..<parts.count { result.insert(parts.prefix(count).joined(separator: "/")) }
        return result
    }
}

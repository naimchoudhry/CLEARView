// clear-implements: project-files#2.4
// clear-implements: project-files#2.5
// clear-implements: project-files#2.7
// clear-implements: project-files#2.10
// clear-implements: project-files#2.11
// clear-implements: project-files#2.12
// clear-implements: project-files#2.13
// clear-implements: project-files#2.14
// clear-implements: project-files#2.15
// clear-implements: project-files#2.16
// clear-implements: project-files#2.17
// clear-implements: project-files#3.1
// clear-implements: project-files#3.2
// clear-implements: project-files#3.3
// clear-implements: project-files#3.4
// clear-implements: project-files#3.5
// clear-implements: project-files#4.3
// clear-implements: project-files#7.1
import Foundation
import ProjectFilesContract

/// Scans a folder into the tree of Markdown files the sidebar lists, or one Markdown file into a single-file tree.
nonisolated struct ProjectScanner: ProjectScanning {
    func scan(_ url: URL) async throws(ProjectFilesError) -> ProjectTree {
        try await Self.scanOffTheMainActor(url)
    }

    /// Scanning reads the disk, so it runs on the concurrent executor rather than the caller's actor.
    @concurrent private static func scanOffTheMainActor(_ url: URL) async throws(ProjectFilesError) -> ProjectTree {
        try stopIfCancelled()
        // The chosen item is taken as the user chose it: `fileExists` follows a link, and a folder is a folder
        // whatever its name (3.5).
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false), isDirectory: &isFolder) else {
            throw .notFound
        }
        if isFolder.boolValue {
            return try scanFolder(url)
        }
        let name = url.lastPathComponent
        guard MarkdownFileName.matches(name) else {
            throw .notMarkdown
        }
        let file = ProjectFile(name: name, relativePath: name, url: url)
        return ProjectTree(kind: .singleFile, root: url.deletingLastPathComponent(), name: name, items: [.file(file)],
                           firstFile: file)
    }

    private static func scanFolder(_ root: URL) throws(ProjectFilesError) -> ProjectTree {
        guard let entries = ScanEntry.entries(in: root) else {
            throw .unreadable
        }
        let items = try listedItems(of: entries, at: "", inClearFolder: false)
        return ProjectTree(kind: .folder, root: root, name: ProjectNameFinder.name(of: root, entries: entries),
                           items: items, firstFile: firstFile(in: items))
    }

    /// A folder's listed files, then its folders that hold any, each group in Finder's order: Markdown files, and,
    /// inside the CLEAR folder (`clear`, directly inside the scanned folder), every file that isn't hidden, nor in a
    /// hidden folder there (2.13).
    private static func listedItems(of entries: [ScanEntry], at folderPath: String, inClearFolder: Bool)
        throws(ProjectFilesError) -> [ProjectItem]
    {
        try stopIfCancelled()
        var files: [ProjectItem] = []
        var folders: [ProjectItem] = []
        // Hidden files and folders are listed like any others (tools such as Kiro keep Markdown in `.kiro`), except
        // Git's own folder.
        for entry in entries.sorted(by: ScanEntry.finderOrder) where !entry.isGitFolder && !entry.isSymbolicLink {
            let path = folderPath.isEmpty ? entry.name : "\(folderPath)/\(entry.name)"
            if entry.isFolder {
                // Packages show as one item in Finder, so their insides aren't the project's; a folder that can't
                // be read is left out, and so is one with no listed file in it.
                guard !entry.isPackage, let inner = ScanEntry.entries(in: entry.url) else { continue }
                let items = try listedItems(of: inner, at: path,
                                            inClearFolder: (inClearFolder && !entry.name.hasPrefix("."))
                                                || (folderPath.isEmpty && entry.name == "clear"))
                if !items.isEmpty {
                    folders.append(.folder(ProjectFolder(name: entry.name, relativePath: path, items: items)))
                }
            } else if entry.isRegularFile
                        && (MarkdownFileName.matches(entry.name) || (inClearFolder && !entry.name.hasPrefix("."))) {
                files.append(.file(ProjectFile(name: entry.name, relativePath: path, url: entry.url)))
            }
        }
        return files + folders
    }

    /// Files come before folders at every level, so the first Markdown file found depth first is the first in list
    /// order (2.16); the CLEAR folder's other files never are.
    private static func firstFile(in items: [ProjectItem]) -> ProjectFile? {
        for item in items {
            switch item {
            case .file(let file):
                if MarkdownFileName.matches(file.name) { return file }
            case .folder(let folder):
                if let file = firstFile(in: folder.items) { return file }
            }
        }
        return nil
    }

    private static func stopIfCancelled() throws(ProjectFilesError) {
        if Task.isCancelled { throw .cancelled }
    }
}

/// One item in a folder, as the file system describes it. Its URL is the folder's URL with its name appended, so
/// every listed URL starts with the root URL as it was given (2.7).
nonisolated struct ScanEntry {
    let name: String
    let url: URL
    let isFolder: Bool
    let isRegularFile: Bool
    let isSymbolicLink: Bool
    let isPackage: Bool

    var isGitFolder: Bool { isFolder && name == ".git" }

    /// The folder's items, or nil when it can't be read.
    static func entries(in folder: URL) -> [ScanEntry]? {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)) else {
            return nil
        }
        return names.map { name in
            let probe = folder.appending(path: name, directoryHint: .notDirectory)
            let values = try? probe.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey,
                                                             .isPackageKey])
            let isFolder = values?.isDirectory ?? false
            return ScanEntry(name: name, url: folder.appending(path: name, directoryHint: isFolder ? .isDirectory : .notDirectory),
                             isFolder: isFolder, isRegularFile: values?.isRegularFile ?? false,
                             isSymbolicLink: values?.isSymbolicLink ?? false, isPackage: values?.isPackage ?? false)
        }
    }

    /// Finder's name order: letter case ignored, numbers compared by value.
    static func finderOrder(_ a: ScanEntry, _ b: ScanEntry) -> Bool {
        a.name.localizedStandardCompare(b.name) == .orderedAscending
    }
}

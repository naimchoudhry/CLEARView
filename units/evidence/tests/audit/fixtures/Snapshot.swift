import Foundation

/// Every file and folder under a root, hidden ones included, with size, modification date and bytes.
nonisolated struct FolderSnapshot: Equatable {
    struct Entry: Equatable { let isFolder: Bool; let size: Int; let modified: Date?; let bytes: Data? }
    var entries: [String: Entry]

    static func take(_ root: URL) -> FolderSnapshot {
        var entries: [String: Entry] = [:]
        let fm = FileManager.default
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .contentModificationDateKey, .fileSizeKey]
        func add(_ url: URL, _ name: String) {
            let values = try? url.resourceValues(forKeys: keys)
            let isFolder = values?.isDirectory ?? false
            entries[name] = Entry(isFolder: isFolder, size: values?.fileSize ?? 0, modified: values?.contentModificationDate,
                                  bytes: isFolder ? nil : try? Data(contentsOf: url))
        }
        add(root, ".")
        for relative in fm.subpaths(atPath: root.path) ?? [] { add(root.appendingPathComponent(relative), relative) }
        return FolderSnapshot(entries: entries)
    }

    /// The names that differ from `other`, sorted.
    func differences(from other: FolderSnapshot) -> [String] {
        Set(entries.keys).union(other.entries.keys).filter { entries[$0] != other.entries[$0] }.sorted()
    }
}

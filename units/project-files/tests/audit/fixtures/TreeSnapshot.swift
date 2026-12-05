import Foundation

/// A record of every item under a folder, for the "leaves everything as it was" evidence (project-files#7.1): relative
/// path, kind, size, contents, modification date and POSIX permissions. Access dates and extended attributes are left
/// out on purpose: macOS can change them whoever reads a file. Symbolic links are recorded, never followed.
nonisolated struct TreeSnapshot: Equatable {
    struct Entry: Equatable, CustomStringConvertible {
        var kind: String
        var size: Int
        /// File contents; nil when the file can't be read (it is then compared by the other fields only).
        var contents: Data?
        var modified: Double
        var permissions: Int
        var linkTarget: String?
        /// For a folder: whether its names could be listed.
        var listed: Bool

        var description: String {
            let content = contents.map { "\($0.count) bytes #\($0.hashValue)" } ?? "unreadable"
            let mode = String(permissions, radix: 8)
            return "\(kind) size \(size) mode \(mode) modified \(modified) contents \(content)"
                + (linkTarget.map { " -> \($0)" } ?? "") + (listed ? "" : " (not listable)")
        }
    }

    private(set) var entries: [String: Entry] = [:]

    /// Walks `root` (the root itself is recorded as ".").
    init(of root: URL) {
        record(path: root.path, relative: ".")
    }

    private mutating func record(path: String, relative: String) {
        let fm = FileManager.default
        guard let attrs = try? fm.attributesOfItem(atPath: path) else {
            entries[relative] = Entry(kind: "unstatable", size: 0, contents: nil, modified: 0, permissions: 0, linkTarget: nil, listed: false)
            return
        }
        let type = attrs[.type] as? FileAttributeType
        let size = (attrs[.size] as? NSNumber)?.intValue ?? -1
        let modified = (attrs[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let permissions = (attrs[.posixPermissions] as? NSNumber)?.intValue ?? -1
        var entry = Entry(kind: type?.rawValue ?? "unknown", size: size, contents: nil, modified: modified,
                          permissions: permissions, linkTarget: nil, listed: true)
        var children: [String] = []
        switch type {
        case .typeSymbolicLink:
            entry.linkTarget = try? fm.destinationOfSymbolicLink(atPath: path)
        case .typeDirectory:
            if let names = try? fm.contentsOfDirectory(atPath: path) { children = names.sorted() } else { entry.listed = false }
        case .typeRegular:
            entry.contents = try? Data(contentsOf: URL(fileURLWithPath: path))
        default:
            break
        }
        entries[relative] = entry
        for name in children {
            record(path: path + "/" + name, relative: relative == "." ? name : relative + "/" + name)
        }
    }

    /// What differs from `before`, one line each; empty when nothing does.
    func differences(from before: TreeSnapshot) -> [String] {
        var out: [String] = []
        for (path, was) in before.entries.sorted(by: { $0.key < $1.key }) {
            if let now = entries[path] {
                if now != was { out.append("changed \(path): was [\(was)], now [\(now)]") }
            } else {
                out.append("removed \(path): was [\(was)]")
            }
        }
        for (path, now) in entries.sorted(by: { $0.key < $1.key }) where before.entries[path] == nil {
            out.append("created \(path): [\(now)]")
        }
        return out
    }

    var count: Int { entries.count }
}

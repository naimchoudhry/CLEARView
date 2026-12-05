import Foundation

/// A folder itself (as ".") and everything under it, by relative path: kind, size, contents, modification date and POSIX permissions.
/// Access dates and extended attributes are left out on purpose: macOS can change them whoever reads a file.
nonisolated struct FolderSnapshot: Equatable {
    struct Item: Equatable, CustomStringConvertible {
        var kind: String
        var size: Int
        var contents: Data?
        var modified: Date?
        var permissions: Int

        var description: String {
            "\(kind) size \(size) bytes \(contents?.count ?? 0) modified \(modified.map { String($0.timeIntervalSinceReferenceDate) } ?? "nil") mode \(String(permissions, radix: 8))"
        }
    }

    var items: [String: Item]

    init(of root: URL) {
        var found: [String: Item] = [:]
        let fm = FileManager.default
        func record(_ relative: String, _ full: String) -> FileAttributeType? {
            guard let attrs = try? fm.attributesOfItem(atPath: full) else { return nil }
            let type = attrs[.type] as? FileAttributeType
            var item = Item(kind: type?.rawValue ?? "unknown", size: (attrs[.size] as? NSNumber)?.intValue ?? -1,
                            contents: nil, modified: attrs[.modificationDate] as? Date,
                            permissions: (attrs[.posixPermissions] as? NSNumber)?.intValue ?? -1)
            if type == .typeRegular { item.contents = fm.contents(atPath: full) }
            if type == .typeSymbolicLink { item.contents = Data(((try? fm.destinationOfSymbolicLink(atPath: full)) ?? "").utf8) }
            found[relative] = item
            return type
        }
        func walk(_ folder: String) {
            let path = folder.isEmpty ? root.path : root.path + "/" + folder
            let names = (try? fm.contentsOfDirectory(atPath: path)) ?? []
            for name in names {
                let relative = folder.isEmpty ? name : folder + "/" + name
                if record(relative, root.path + "/" + relative) == .typeDirectory { walk(relative) }
            }
        }
        _ = record(".", root.path)  // the folder itself, as "."
        walk("")
        items = found
    }

    /// Lines naming each difference from `before` to `self`, empty when the two are the same.
    func differences(from before: FolderSnapshot) -> [String] {
        var out: [String] = []
        for (path, item) in before.items.sorted(by: { $0.key < $1.key }) {
            if let now = items[path] {
                if now != item { out.append("changed \(path): was [\(item)], now [\(now)]") }
            } else {
                out.append("missing \(path): was [\(item)]")
            }
        }
        for (path, item) in items.sorted(by: { $0.key < $1.key }) where before.items[path] == nil {
            out.append("new \(path): [\(item)]")
        }
        return out
    }
}

extension TempFolder {
    /// Sets an old modification date and the given permissions, so a later touch or chmod shows.
    func stamp(_ path: String, mode: Int, daysAgo: Double = 400) {
        let full = url.appendingPathComponent(path).path
        try? FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -daysAgo * 86400), .posixPermissions: mode], ofItemAtPath: full)
    }
}

import Foundation

/// A real temporary folder tree on disk. `parent/<name>` is the folder under test; `parent/outside` holds files that
/// no scan of the folder may ever list. The URLs keep the `/var/folders/...` form the file system gives
/// (`/var` is a symbolic link to `/private/var`); tests compare paths without resolving either form.
final class Sandbox {
    let parent: URL
    let root: URL
    let outside: URL
    private var locked: [String] = []
    private let fm = FileManager.default

    init(name: String = "P") throws {
        let base = FileManager.default.temporaryDirectory
        parent = base.appendingPathComponent("clear-audit-\(UUID().uuidString)", isDirectory: true)
        root = parent.appendingPathComponent(name, isDirectory: true)
        outside = parent.appendingPathComponent("outside", isDirectory: true)
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
    }

    func path(_ rel: String) -> String { rel.isEmpty ? root.path : root.path + "/" + rel }

    func url(_ rel: String) -> URL { URL(fileURLWithPath: path(rel)) }

    /// Entries: `a/b.md` is a file, `dir/` an empty folder, `name → target` a symbolic link (the target is resolved
    /// against the folder under test unless it is absolute; `.` is the folder itself).
    func make(_ entries: [String], contents: [String: String] = [:]) throws {
        for entry in entries {
            if let arrow = entry.range(of: " → ") {
                let name = String(entry[..<arrow.lowerBound])
                var target = String(entry[arrow.upperBound...])
                if target == "." { target = root.path } else if !target.hasPrefix("/") { target = root.path + "/" + target }
                try link(name, to: target)
            } else if entry.hasSuffix("/") {
                try fm.createDirectory(atPath: path(String(entry.dropLast())), withIntermediateDirectories: true)
            } else {
                try writeFile(entry, contents[entry] ?? "# \(entry)\n")
            }
        }
    }

    func writeFile(_ rel: String, _ text: String) throws { try writeBytes(rel, Array(text.utf8)) }

    func writeBytes(_ rel: String, _ bytes: [UInt8]) throws {
        let full = path(rel)
        try fm.createDirectory(atPath: (full as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        guard fm.createFile(atPath: full, contents: Data(bytes)) else {
            throw CocoaError(.fileWriteUnknown)
        }
    }

    func link(_ rel: String, to target: String) throws {
        let full = path(rel)
        try fm.createDirectory(atPath: (full as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try fm.createSymbolicLink(atPath: full, withDestinationPath: target)
    }

    func remove(_ rel: String) throws { try fm.removeItem(atPath: path(rel)) }

    func makeOutside() throws {
        try fm.createDirectory(at: outside.appendingPathComponent("sub"), withIntermediateDirectories: true)
        try "# out\n".write(to: outside.appendingPathComponent("out.md"), atomically: true, encoding: .utf8)
        try "# deep\n".write(to: outside.appendingPathComponent("sub/deep.md"), atomically: true, encoding: .utf8)
    }

    /// Sets permissions 000. Returns whether the lock really stops reading (false when run as root).
    @discardableResult
    func lock(_ rel: String) throws -> Bool {
        let full = path(rel)
        try fm.setAttributes([.posixPermissions: 0], ofItemAtPath: full)
        locked.append(full)
        var isDir: ObjCBool = false
        _ = fm.fileExists(atPath: full, isDirectory: &isDir)
        if isDir.boolValue { return (try? fm.contentsOfDirectory(atPath: full)) == nil }
        return (try? Data(contentsOf: URL(fileURLWithPath: full))) == nil
    }

    /// Restores permissions, then deletes everything.
    func cleanup() {
        for full in locked.reversed() { try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: full) }
        try? fm.removeItem(at: parent)
    }

    func build(_ nodes: [ModelNode], in rel: String = "") throws {
        try makeOutside()
        try buildNodes(nodes, in: rel)
    }

    private func buildNodes(_ nodes: [ModelNode], in rel: String) throws {
        for node in nodes {
            let p = rel.isEmpty ? node.name : rel + "/" + node.name
            switch node {
            case .markdown: try writeFile(p, "# \(node.name)\n")
            case .other: try writeFile(p, "text\n")
            case .folder(_, let children), .package(_, let children):
                try fm.createDirectory(atPath: path(p), withIntermediateDirectories: true)
                try buildNodes(children, in: p)
            case .fileLink: try link(p, to: outside.path + "/out.md")
            case .folderLink: try link(p, to: outside.path)
            case .loopLink: try link(p, to: root.path)
            }
        }
    }
}

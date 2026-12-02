import Foundation

/// What a scan must list, written from clauses 1.1 and 2.1 to 2.8 and nothing else.
enum Expected: Equatable {
    case file(name: String, path: String)
    case folder(name: String, path: String, items: [Expected])
}

enum ListingOracle {
    /// 1.1, the slow way.
    static func isMarkdownName(_ name: String) -> Bool {
        let lower = name.lowercased()
        for ext in [".md", ".markdown"] where lower.hasSuffix(ext) && lower.count > ext.count { return true }
        return false
    }

    static func expected(_ nodes: [ModelNode], prefix: String = "") -> [Expected] {
        let visible = nodes.filter { !$0.name.hasPrefix(".") }                 // 2.3
        var files: [String] = []
        var folders: [(String, [Expected])] = []
        for node in visible {
            switch node {
            case .markdown(let n) where isMarkdownName(n): files.append(n)    // 2.1
            case .folder(let n, let children):                                // not packages (2.4), not links (2.5)
                let sub = expected(children, prefix: prefix + n + "/")
                if !sub.isEmpty { folders.append((n, sub)) }                  // 2.2
            default: break
            }
        }
        files.sort(by: finderLess)                                            // 2.6
        folders.sort { finderLess($0.0, $1.0) }
        return files.map { .file(name: $0, path: prefix + $0) }
            + folders.map { .folder(name: $0.0, path: prefix + $0.0, items: $0.1) }
    }

    static func flatten(_ items: [Expected]) -> [String] {
        var out: [String] = []
        for item in items {
            switch item {
            case .file(_, let p): out.append(p)
            case .folder(_, let p, let sub): out.append(p); out += flatten(sub)
            }
        }
        return out
    }

    /// 2.8: the first Markdown file in list order.
    static func firstFile(_ items: [Expected]) -> String? {
        filePaths(items).first
    }

    static func filePaths(_ items: [Expected]) -> [String] {
        var out: [String] = []
        for item in items {
            switch item {
            case .file(_, let p): out.append(p)
            case .folder(_, _, let sub): out += filePaths(sub)
            }
        }
        return out
    }

    /// All file paths in list order of the *listing* (the list is depth first, so a folder's files follow it).
    static func listOrderFiles(_ items: [Expected]) -> [String] { filePaths(items) }

    /// Paths that must never appear: anything under a hidden name, a package, or a link.
    static func forbiddenPrefixes(_ nodes: [ModelNode], prefix: String = "") -> [String] {
        var out: [String] = []
        for node in nodes {
            let p = prefix + node.name
            switch node {
            case .package, .fileLink, .folderLink, .loopLink: out.append(p)
            case .folder(let n, let children):
                if n.hasPrefix(".") { out.append(p) } else { out += forbiddenPrefixes(children, prefix: p + "/") }
            case .markdown(let n), .other(let n):
                if n.hasPrefix(".") { out.append(p) }
            }
        }
        return out
    }
}

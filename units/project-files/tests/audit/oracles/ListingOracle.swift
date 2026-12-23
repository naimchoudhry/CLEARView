import Foundation

/// What a scan must list, written from clauses 1.1, 2.4, 2.5, 2.7 and 2.12 to 2.16 and nothing else.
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

    /// `inClear` is true inside the CLEAR folder, the folder `clear` directly inside the scanned folder (2.13);
    /// `hidden` is true below a hidden folder inside it, where other files than Markdown ones are not listed (2.13).
    static func expected(_ nodes: [ModelNode], prefix: String = "", inClear: Bool = false, hidden: Bool = false) -> [Expected] {
        let visible = nodes                                                   // 2.12: hidden entries count like any others
        var files: [String] = []
        var folders: [(String, [Expected])] = []
        for node in visible {
            switch node {
            case .markdown(let n) where isMarkdownName(n): files.append(n)    // 2.13
            case .other(let n) where inClear && !hidden && !n.hasPrefix("."): files.append(n)  // 2.13
            case .folder(".git", _): break                                    // 2.12: a `.git` folder, with all inside it
            case .folder(let n, let children):                                // not packages (2.4), not links (2.5)
                let sub = expected(children, prefix: prefix + n + "/", inClear: inClear || (prefix.isEmpty && n == "clear"),
                                   hidden: hidden || (inClear && n.hasPrefix(".")))
                if !sub.isEmpty { folders.append((n, sub)) }                  // 2.14
            default: break
            }
        }
        files.sort(by: finderLess)                                            // 2.15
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

    /// 2.16: the first Markdown file in list order.
    static func firstFile(_ items: [Expected]) -> String? {
        filePaths(items).first { isMarkdownName(String($0.split(separator: "/").last ?? "")) }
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

    /// Paths that must never appear: anything under a `.git` folder (2.12), a package (2.4), or a link (2.5).
    static func forbiddenPrefixes(_ nodes: [ModelNode], prefix: String = "") -> [String] {
        var out: [String] = []
        for node in nodes {
            let p = prefix + node.name
            switch node {
            case .package, .fileLink, .folderLink, .loopLink: out.append(p)
            case .folder(".git", _): out.append(p)
            case .folder(_, let children): out += forbiddenPrefixes(children, prefix: p + "/")
            case .markdown, .other: break
            }
        }
        return out
    }

    /// Paths of `.git` folders in the model, at any depth (inside packages and links nothing is listed anyway).
    static func gitFolders(_ nodes: [ModelNode], prefix: String = "") -> [String] {
        var out: [String] = []
        for node in nodes {
            let p = prefix + node.name
            if case .folder(let n, let children) = node {
                if n == ".git" { out.append(p) } else { out += gitFolders(children, prefix: p + "/") }
            }
        }
        return out
    }

    /// Listed paths with a hidden name (a name starting with `.`) in them, from the expected listing.
    static func hiddenPaths(_ items: [Expected]) -> [String] {
        flatten(items).filter { $0.split(separator: "/").contains { $0.hasPrefix(".") } }
    }
}

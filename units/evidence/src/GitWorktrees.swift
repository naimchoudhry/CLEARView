// clear-implements: evidence#5.1
// clear-implements: evidence#9.1
// clear-implements: evidence#9.2
// clear-implements: evidence#9.3
import EvidenceContract
import Foundation

/// The checkouts of the repository whose `.git` is in a folder: its main checkout and its linked worktrees, read
/// only from the files git keeps (evidence, Requirement 9, #5.1).
nonisolated enum GitWorktrees {
    /// The main checkout first, then the linked worktrees by their folders' paths; none when `folder` holds no `.git`
    /// (evidence#9.1).
    static func read(in folder: URL) -> [EvidenceWorktree] {
        let files = FileManager.default
        let asked = path(folder.path(percentEncoded: false), from: "/")
        let dotGit = asked + "/.git"
        var isFolder: ObjCBool = false
        guard files.fileExists(atPath: dotGit, isDirectory: &isFolder) else { return [] }
        // The folder's own git directory: its `.git` folder, or the one its `.git` file names.
        var gitDirectory = dotGit
        if !isFolder.boolValue {
            guard let line = firstLine(of: dotGit), line.hasPrefix("gitdir:") else { return [] }
            let named = line.dropFirst("gitdir:".count).trimmingCharacters(in: .whitespaces)
            // A `.git` file that names no folder, or one that isn't there, names no repository.
            guard !named.isEmpty else { return [] }
            gitDirectory = path(named, from: asked)
            var isGitFolder: ObjCBool = false
            guard files.fileExists(atPath: gitDirectory, isDirectory: &isGitFolder), isGitFolder.boolValue else {
                return []
            }
        }
        // A linked worktree's git directory names the repository's folder in `commondir`.
        var repository = gitDirectory
        var isLinked = false
        if let common = firstLine(of: gitDirectory + "/commondir"), !common.isEmpty {
            repository = path(common, from: gitDirectory)
            isLinked = true
        }

        var worktrees: [EvidenceWorktree] = []
        if !isLinked {
            worktrees.append(worktree(asked, isMain: true, head: head(in: repository), isAskedAbout: true,
                                      isMissing: false))
        } else if (repository as NSString).lastPathComponent == ".git" {
            worktrees.append(worktree((repository as NSString).deletingLastPathComponent, isMain: true,
                                      head: head(in: repository), isAskedAbout: false, isMissing: false))
        }

        var linked: [(folder: String, worktree: EvidenceWorktree)] = []
        let names = (try? files.contentsOfDirectory(atPath: repository + "/worktrees")) ?? []
        for name in names.sorted(by: Paths.byBytes) {
            let entry = repository + "/worktrees/" + name
            guard let named = firstLine(of: entry + "/gitdir"), !named.isEmpty else { continue }
            // `gitdir` names the worktree's `.git` file, so its folder is the one that holds it.
            let itsDotGit = path(named, from: entry)
            let itsFolder = (itsDotGit as NSString).deletingLastPathComponent
            // One folder is listed once, however its paths differ in links (`clear/environment.md`).
            guard !linked.contains(where: { isSameFolder($0.folder, itsFolder) }),
                  !worktrees.contains(where: { isSameFolder($0.folder.path(percentEncoded: false), itsFolder) }) else {
                continue
            }
            linked.append((itsFolder, worktree(itsFolder, isMain: false, head: head(in: entry),
                                               isAskedAbout: isLinked && isSameFolder(entry, gitDirectory),
                                               isMissing: !files.fileExists(atPath: itsDotGit))))
        }
        return worktrees + linked.sorted { Paths.byBytes($0.folder, $1.folder) }.map(\.worktree)
    }

    /// What a git directory's `HEAD` says is checked out: a branch, a commit when none is, or unknown (evidence#9.2).
    static func head(in gitDirectory: String) -> EvidenceWorktreeHead {
        guard let line = firstLine(of: gitDirectory + "/HEAD") else { return .unknown }
        if line.hasPrefix("ref:") {
            let ref = line.dropFirst("ref:".count).trimmingCharacters(in: .whitespaces)
            guard !ref.isEmpty else { return .unknown }
            return .branch(ref.hasPrefix("refs/heads/") ? String(ref.dropFirst("refs/heads/".count)) : ref)
        }
        let isCommit = (line.utf8.count == 40 || line.utf8.count == 64) && line.utf8.allSatisfy(isHexDigit)
        return isCommit ? .detached(String(line.prefix(7))) : .unknown
    }

    private static func worktree(_ folder: String, isMain: Bool, head: EvidenceWorktreeHead, isAskedAbout: Bool,
                                 isMissing: Bool) -> EvidenceWorktree {
        // A CLEAR project holds the file `clear/rules.md`; a missing checkout isn't one (evidence#9.3).
        var isFolder: ObjCBool = false
        let holdsRules = FileManager.default.fileExists(atPath: folder + "/clear/rules.md", isDirectory: &isFolder)
        return EvidenceWorktree(folder: fileURL(folder), isMain: isMain, head: head, isAskedAbout: isAskedAbout,
                                isMissing: isMissing, isCLEARProject: !isMissing && holdsRules && !isFolder.boolValue)
    }

    /// A folder's URL whose `path` is the text as git's files give it, byte for byte: `URL(filePath:)` would
    /// decompose its accented letters, and so change the order of their bytes (evidence#9.1).
    private static func fileURL(_ path: String) -> URL {
        var components = URLComponents()
        components.scheme = "file"
        components.host = ""
        components.percentEncodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        return components.url ?? URL(filePath: path, directoryHint: .notDirectory)
    }

    /// A file's first line, up to its first line feed, without the white space at its ends, a carriage return among
    /// it; nil when it can't be read.
    private static func firstLine(of file: String) -> String? {
        guard let data = files(file) else { return nil }
        let line = data.prefix { $0 != UInt8(ascii: "\n") }
        return String(decoding: line, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func files(_ file: String) -> Data? {
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: file, isDirectory: &isFolder), !isFolder.boolValue else {
            return nil
        }
        return try? Data(contentsOf: URL(filePath: file, directoryHint: .notDirectory))
    }

    /// A path one of git's files gives, read from the folder that holds the file when it doesn't start with `/`, with
    /// `.` and `..` worked out and no `/` at its end. Worked out from the text alone, so that a folder that is gone is
    /// named as one that is there.
    private static func path(_ text: String, from base: String) -> String {
        var parts: [Substring] = []
        for part in (text.hasPrefix("/") ? text : base + "/" + text).split(separator: "/") {
            switch part {
            case ".": continue
            case "..": _ = parts.popLast()
            default: parts.append(part)
            }
        }
        return "/" + parts.joined(separator: "/")
    }

    /// Whether two paths name one folder: the same text once their links are followed (`clear/environment.md`).
    /// Paths that differ in letter case are two, as the clause has only links make two paths one; `realpath` would
    /// give a case-insensitive volume's spelling of both.
    private static func isSameFolder(_ one: String, _ other: String) -> Bool {
        one == other || linksFollowed(one) == linksFollowed(other)
    }

    /// A path with each link in it replaced by what the link names, and `.` and `..` worked out, keeping the spelling
    /// of every name that isn't a link.
    private static func linksFollowed(_ path: String) -> String {
        var parts = path.split(separator: "/").map(String.init)
        var resolved: [String] = []
        var index = 0
        var hops = 0
        while index < parts.count {
            let part = parts[index]
            index += 1
            switch part {
            case ".": continue
            case "..": _ = resolved.popLast(); continue
            default: break
            }
            let candidate = "/" + (resolved + [part]).joined(separator: "/")
            // A loop of links stops being followed after 40, as the system stops.
            if hops < 40, let target = try? FileManager.default.destinationOfSymbolicLink(atPath: candidate) {
                hops += 1
                parts = target.split(separator: "/").map(String.init) + parts[index...]
                index = 0
                if target.hasPrefix("/") { resolved = [] }
                continue
            }
            resolved.append(part)
        }
        return "/" + resolved.joined(separator: "/")
    }

    private static func isHexDigit(_ unit: UInt8) -> Bool {
        switch unit {
        case UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "a")...UInt8(ascii: "f"),
             UInt8(ascii: "A")...UInt8(ascii: "F"): true
        default: false
        }
    }
}

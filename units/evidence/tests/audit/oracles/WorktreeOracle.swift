import Foundation
import EvidenceContract

/// A slow reference for evidence#9.1 to #9.3, written from the clauses alone: it reads the files git keeps and works the
/// list out as the clauses say, with no shortcut.
nonisolated enum WorktreeOracle {
    struct Entry: Equatable, CustomStringConvertible {
        var path: String
        var isMain: Bool
        var isAskedAbout: Bool
        var isMissing: Bool
        var isCLEARProject: Bool
        var head: EvidenceWorktreeHead
        var description: String {
            "\(path) [\(isMain ? "main " : "")\(isAskedAbout ? "asked " : "")\(isMissing ? "missing " : "")\(isCLEARProject ? "clear " : "")\(head)]"
        }
    }

    /// `path` with `.` and `..` worked out and no `/` at its end (every path here is absolute).
    static func normalize(_ path: String) -> String {
        var parts: [Substring] = []
        for part in path.split(separator: "/", omittingEmptySubsequences: true) {
            if part == "." { continue }
            if part == ".." { if !parts.isEmpty { parts.removeLast() }; continue }
            parts.append(part)
        }
        return "/" + parts.joined(separator: "/")
    }

    /// `text`, read from `directory` when it doesn't start with `/`.
    static func resolve(_ text: String, from directory: String) -> String {
        normalize(text.hasPrefix("/") ? text : directory + "/" + text)
    }

    static func parent(_ path: String) -> String { normalize(path + "/..") }

    /// The first line of the file at `path`, without the white space at its ends; nil when there is no such file.
    static func firstLine(_ path: String) -> String? {
        guard let data = FileManager.default.contents(atPath: path) else { return nil }
        let text = String(decoding: data, as: UTF8.self)
        let line = text.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
        return line.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func isFolder(_ path: String) -> Bool {
        var directory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &directory) && directory.boolValue
    }

    static func isFile(_ path: String) -> Bool {
        var directory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &directory) && !directory.boolValue
    }

    /// 9.2: what a `HEAD` file holding `text` (nil when there is no file) has checked out.
    static func head(ofHEADFile path: String) -> EvidenceWorktreeHead {
        guard let line = firstLine(path) else { return .unknown }
        return head(ofLine: line)
    }

    static func head(ofLine line: String) -> EvidenceWorktreeHead {
        if line.hasPrefix("ref:") {
            let ref = line.dropFirst(4).trimmingCharacters(in: CharacterSet(charactersIn: " \t"))
            if ref.isEmpty { return .unknown }
            if ref.hasPrefix("refs/heads/") { return .branch(String(ref.dropFirst("refs/heads/".count))) }
            return .branch(ref)
        }
        let hex = Set("0123456789abcdefABCDEF")
        if (line.count == 40 || line.count == 64) && line.allSatisfy({ hex.contains($0) }) { return .detached(String(line.prefix(7))) }
        return .unknown
    }

    /// 9.3
    static func isCLEARProject(_ folder: String) -> Bool { isFile(folder + "/clear/rules.md") }

    /// 9.1 to 9.3 for the folder asked about.
    static func list(asking folder: String) -> [Entry] {
        let asked = normalize(folder)
        let dotGit = asked + "/.git"
        var repository: String
        var askedIsMain: Bool
        var askedEntry: String?
        if isFolder(dotGit) {
            repository = dotGit
            askedIsMain = true
        } else if isFile(dotGit), let line = firstLine(dotGit), line.hasPrefix("gitdir:") {
            let named = resolve(line.dropFirst("gitdir:".count).trimmingCharacters(in: .whitespaces), from: asked)
            guard isFolder(named) else { return [] }
            if let common = firstLine(named + "/commondir") {
                repository = resolve(common, from: named)
                askedIsMain = false
                askedEntry = named
            } else {
                repository = named
                askedIsMain = true
            }
        } else {
            return []
        }
        var entries: [Entry] = []
        var seen: Set<String> = []
        var mainFolder: String?
        if repository.hasSuffix("/.git") { mainFolder = parent(repository) } else if askedIsMain { mainFolder = asked }
        if let mainFolder {
            seen.insert(canonicalPath(mainFolder))
            entries.append(Entry(path: mainFolder, isMain: true, isAskedAbout: askedIsMain, isMissing: false,
                                 isCLEARProject: isCLEARProject(mainFolder), head: head(ofHEADFile: repository + "/HEAD")))
        }
        var linked: [Entry] = []
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: repository + "/worktrees")) ?? [])
            .sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
        for name in names {
            let entryFolder = repository + "/worktrees/" + name
            guard isFolder(entryFolder), let line = firstLine(entryFolder + "/gitdir"), !line.isEmpty else { continue }
            let marker = resolve(line, from: entryFolder)
            let folder = parent(marker)
            guard seen.insert(canonicalPath(folder)).inserted else { continue }
            let missing = !FileManager.default.fileExists(atPath: marker)
            let isAsked = askedEntry.map { canonicalPath($0) == canonicalPath(entryFolder) } ?? false
            linked.append(Entry(path: folder, isMain: false, isAskedAbout: isAsked, isMissing: missing,
                                isCLEARProject: !missing && isCLEARProject(folder), head: head(ofHEADFile: entryFolder + "/HEAD")))
        }
        linked.sort { Array($0.path.utf8).lexicographicallyPrecedes(Array($1.path.utf8)) }
        return entries + linked
    }
}

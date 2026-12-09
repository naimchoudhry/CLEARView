// clear-implements: evidence#2.1
// clear-implements: evidence#2.2
// clear-implements: evidence#5.1
// clear-implements: evidence#6.2
import Foundation

/// Why the records couldn't be read, as the index says it (evidence#2.2).
nonisolated struct GitReadError: Error {
    let reason: String

    static let damaged = GitReadError(reason: "A git object on clear-records is damaged.")
    static let missing = GitReadError(reason: "A git object on clear-records is missing.")
    static let sha256 = GitReadError(reason: "The repository names its objects with SHA-256, which CLEARView can't read.")
}

/// An object's name: the 20 bytes of its SHA-1.
nonisolated struct ObjectID: Hashable {
    let bytes: [UInt8]

    init(bytes: [UInt8]) {
        self.bytes = bytes
    }

    init?(hex: some StringProtocol) {
        guard hex.utf8.count == 40 else { return nil }
        var bytes: [UInt8] = []
        var high: UInt8?
        for unit in hex.utf8 {
            guard let value = Self.value(of: unit) else { return nil }
            if let first = high {
                bytes.append(first << 4 | value)
                high = nil
            } else {
                high = value
            }
        }
        self.bytes = bytes
    }

    private static func value(of unit: UInt8) -> UInt8? {
        switch unit {
        case UInt8(ascii: "0")...UInt8(ascii: "9"): unit - UInt8(ascii: "0")
        case UInt8(ascii: "a")...UInt8(ascii: "f"): unit - UInt8(ascii: "a") + 10
        case UInt8(ascii: "A")...UInt8(ascii: "F"): unit - UInt8(ascii: "A") + 10
        default: nil
        }
    }

    var hex: String {
        EvidenceFingerprint.hex(bytes)
    }
}

nonisolated enum GitObjectKind: UInt8 {
    case commit = 1, tree = 2, blob = 3, tag = 4
}

nonisolated struct GitObject {
    let kind: GitObjectKind
    let data: Data
}

nonisolated struct GitTreeEntry {
    let mode: String
    let name: String
    let id: ObjectID

    var isTree: Bool { mode == "40000" }
    var isFile: Bool { mode.hasPrefix("100") }
}

/// The git repository whose `.git` is in the opened folder, read only through git's own files: it runs no program
/// and writes nothing (evidence#2.1, #2.2, #5.1).
nonisolated final class GitRepository {
    /// Where the repository keeps its branches and objects: its `.git` folder, or a linked worktree's `commondir`.
    let commonDirectory: URL
    private let objectDirectory: URL
    private var loadedPacks: [GitPack]?
    private var objects: [ObjectID: GitObject] = [:]

    private init(commonDirectory: URL) {
        self.commonDirectory = commonDirectory
        objectDirectory = commonDirectory.appending(path: "objects", directoryHint: .isDirectory)
    }

    /// The repository whose `.git`, a folder or a file reading `gitdir: <path>`, is in `folder`; nil when `folder`
    /// holds no `.git` (evidence#2.1).
    static func open(in folder: URL) throws -> GitRepository? {
        guard let commonDirectory = try commonDirectory(in: folder) else { return nil }
        if let config = try? String(contentsOf: commonDirectory.appending(path: "config"), encoding: .utf8),
           config.split(whereSeparator: \.isNewline).contains(where: isSHA256Line) {
            throw GitReadError.sha256
        }
        return GitRepository(commonDirectory: commonDirectory)
    }

    /// Where the repository whose `.git` is in `folder` keeps its branches and objects: its `.git` folder, or a linked
    /// worktree's `commondir`; nil when `folder` holds no `.git` (evidence#2.1).
    static func commonDirectory(in folder: URL) throws -> URL? {
        let dotGit = folder.appending(path: ".git")
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: dotGit.path(percentEncoded: false), isDirectory: &isFolder) else {
            return nil
        }
        var gitDirectory = dotGit
        if !isFolder.boolValue {
            let text = (try? String(contentsOf: dotGit, encoding: .utf8)) ?? ""
            guard let line = text.split(whereSeparator: \.isNewline).first, line.hasPrefix("gitdir:") else {
                throw GitReadError(reason: "The .git file in the folder doesn't name a repository.")
            }
            gitDirectory = location(line.dropFirst("gitdir:".count).trimmingCharacters(in: .whitespaces),
                                    from: folder)
        }
        var commonDirectory = gitDirectory
        if let common = try? String(contentsOf: gitDirectory.appending(path: "commondir"), encoding: .utf8) {
            let path = common.trimmingCharacters(in: .whitespacesAndNewlines)
            if !path.isEmpty {
                commonDirectory = location(path, from: gitDirectory)
            }
        }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(
            atPath: commonDirectory.appending(path: "objects").path(percentEncoded: false), isDirectory: &isDirectory),
            isDirectory.boolValue else {
            throw GitReadError(reason: "CLEARView can't open the repository that .git names, "
                + commonDirectory.path(percentEncoded: false) + ".")
        }
        return commonDirectory
    }

    /// The name of the commit that the branch `name` names, as git writes it in the branch's file in `refs/heads/`, or
    /// else in its line in `packed-refs`: the hex digits of a SHA-1 or a SHA-256 name, as only the name is compared.
    /// Nil when neither has the branch, when its file can't be read or doesn't hold a name, or when git wouldn't take
    /// `name` as a branch's name, so that a name such as `../../ORIG_HEAD` doesn't lead out of `refs/heads/`
    /// (evidence#6.2).
    static func commitName(ofBranch name: String, in commonDirectory: URL) -> String? {
        guard isBranchName(name) else { return nil }
        let reference = "refs/heads/" + name
        let file = commonDirectory.appending(path: reference)
        var isFolder: ObjCBool = false
        if FileManager.default.fileExists(atPath: file.path(percentEncoded: false), isDirectory: &isFolder),
           !isFolder.boolValue {
            guard let data = try? Data(contentsOf: file) else { return nil }
            let text = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            return isCommitName(text) ? text.lowercased() : nil
        }
        guard let text = try? String(contentsOf: commonDirectory.appending(path: "packed-refs"), encoding: .utf8) else {
            return nil
        }
        for line in text.split(whereSeparator: \.isNewline) where !line.hasPrefix("#") && !line.hasPrefix("^") {
            let parts = line.split(separator: " ", maxSplits: 1)
            if parts.count == 2, parts[1].trimmingCharacters(in: .whitespaces) == reference {
                return isCommitName(parts[0]) ? parts[0].lowercased() : nil
            }
        }
        return nil
    }

    /// Whether git would take `name` as a branch's name, by the rules of `git check-ref-format`.
    private static func isBranchName(_ name: String) -> Bool {
        guard !name.isEmpty, name != "@", !name.hasPrefix("/"), !name.hasSuffix("/"), !name.hasSuffix("."),
              !name.contains(".."), !name.contains("//"), !name.contains("@{") else { return false }
        let refused: Set<Unicode.Scalar> = [" ", "~", "^", ":", "?", "*", "[", "\\"]
        guard !name.unicodeScalars.contains(where: { $0.value < 0x20 || $0.value == 0x7F || refused.contains($0) }) else {
            return false
        }
        return name.split(separator: "/").allSatisfy { !$0.hasPrefix(".") && !$0.hasSuffix(".lock") }
    }

    /// Whether `text` is a commit's name: 40 hex digits for SHA-1, or 64 for SHA-256.
    private static func isCommitName(_ text: some StringProtocol) -> Bool {
        (text.utf8.count == 40 || text.utf8.count == 64) && text.utf8.allSatisfy { unit in
            switch unit {
            case UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "a")...UInt8(ascii: "f"),
                 UInt8(ascii: "A")...UInt8(ascii: "F"): true
            default: false
            }
        }
    }

    private static func location(_ path: String, from base: URL) -> URL {
        path.hasPrefix("/") ? URL(filePath: path, directoryHint: .isDirectory)
            : base.appending(path: path, directoryHint: .isDirectory).standardizedFileURL
    }

    /// Whether a `config` line sets `objectformat` to `sha256`.
    private static func isSHA256Line(_ line: Substring) -> Bool {
        let compact = line.lowercased().filter { !$0.isWhitespace && $0 != "\"" }
        return compact == "objectformat=sha256"
    }

    /// The commit a branch names: its file in `refs/heads/`, or its line in `packed-refs`; nil when neither has it.
    func reference(_ name: String) throws -> ObjectID? {
        if let data = try? Data(contentsOf: commonDirectory.appending(path: name)) {
            let text = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            guard let id = ObjectID(hex: text) else {
                if text.count == 64 {
                    throw GitReadError.sha256
                }
                throw GitReadError(reason: "\(name) doesn't hold a commit's name.")
            }
            return id
        }
        guard let text = try? String(contentsOf: commonDirectory.appending(path: "packed-refs"), encoding: .utf8) else {
            return nil
        }
        for line in text.split(whereSeparator: \.isNewline) where !line.hasPrefix("#") && !line.hasPrefix("^") {
            let parts = line.split(separator: " ", maxSplits: 1)
            if parts.count == 2, parts[1].trimmingCharacters(in: .whitespaces) == name {
                guard let id = ObjectID(hex: parts[0]) else {
                    throw GitReadError(reason: "packed-refs doesn't give \(name) a commit's name.")
                }
                return id
            }
        }
        return nil
    }

    /// An object, from a loose file or a pack, with any deltas applied (evidence#2.2).
    func object(_ id: ObjectID) throws -> GitObject {
        if let object = objects[id] {
            return object
        }
        let hex = id.hex
        let file = objectDirectory.appending(path: "\(hex.prefix(2))/\(hex.dropFirst(2))")
        if let data = try? Data(contentsOf: file, options: .mappedIfSafe) {
            let object = try Self.looseObject(data)
            objects[id] = object
            return object
        }
        for pack in packs() {
            if let offset = pack.offset(of: id) {
                let object = try pack.object(at: offset, in: self)
                objects[id] = object
                return object
            }
        }
        throw GitReadError.missing
    }

    /// The tree a commit records.
    func tree(ofCommit id: ObjectID) throws -> ObjectID {
        let commit = try object(id)
        guard commit.kind == .commit else {
            throw GitReadError(reason: "clear-records doesn't name a commit.")
        }
        let header = String(decoding: commit.data.prefix(64), as: UTF8.self)
        guard header.hasPrefix("tree "), let tree = ObjectID(hex: header.dropFirst(5).prefix(40)) else {
            throw GitReadError.damaged
        }
        return tree
    }

    /// A tree's entries, in the order git keeps them.
    func entries(ofTree id: ObjectID) throws -> [GitTreeEntry] {
        let tree = try object(id)
        guard tree.kind == .tree else { throw GitReadError.damaged }
        let data = tree.data
        var entries: [GitTreeEntry] = []
        var position = data.startIndex
        while position < data.endIndex {
            guard let space = data[position...].firstIndex(of: 0x20),
                  let nul = data[(space + 1)...].firstIndex(of: 0),
                  nul + 21 <= data.endIndex else { throw GitReadError.damaged }
            entries.append(GitTreeEntry(mode: String(decoding: data[position..<space], as: UTF8.self),
                                        name: String(decoding: data[(space + 1)..<nul], as: UTF8.self),
                                        id: ObjectID(bytes: Array(data[(nul + 1)..<(nul + 21)]))))
            position = nul + 21
        }
        return entries
    }

    private func packs() -> [GitPack] {
        if let loadedPacks {
            return loadedPacks
        }
        var packs: [GitPack] = []
        let folder = objectDirectory.appending(path: "pack", directoryHint: .isDirectory)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
        for name in names.sorted() where name.hasSuffix(".idx") {
            if let pack = GitPack(index: folder.appending(path: name)) {
                packs.append(pack)
            }
        }
        loadedPacks = packs
        return packs
    }

    /// A loose object's file: zlib-compressed `<kind> <size>`, a zero byte, then its bytes.
    private static func looseObject(_ file: Data) throws -> GitObject {
        let data = try Inflate.data(file, from: 0)
        guard let nul = data.firstIndex(of: 0) else { throw GitReadError.damaged }
        let header = String(decoding: data[data.startIndex..<nul], as: UTF8.self).split(separator: " ")
        let kinds: [Substring: GitObjectKind] = ["commit": .commit, "tree": .tree, "blob": .blob, "tag": .tag]
        guard header.count == 2, let kind = kinds[header[0]], let size = Int(header[1]),
              data.endIndex - (nul + 1) == size else { throw GitReadError.damaged }
        return GitObject(kind: kind, data: Data(data[(nul + 1)...]))
    }
}

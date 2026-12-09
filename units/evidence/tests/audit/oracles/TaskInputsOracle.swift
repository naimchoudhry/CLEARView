import Foundation
import CryptoKit

/// Evidence#6.2's fingerprint read from the clause alone: 3.1's algorithm over the files that are a path of
/// `inputs.paths` or under one that is a folder, each once. `files` maps project-relative paths to bytes.
nonisolated enum TaskInputsOracle {
    static func counted(_ path: String, paths: [String]) -> Bool {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        if parts.last == ".DS_Store" || parts.contains(".build") || parts.contains("xcuserdata") { return false }
        return paths.contains { path == $0 || path.hasPrefix($0 + "/") }
    }

    static func fingerprint(paths: [String], files: [String: Data]) -> String {
        let selected = files.keys.filter { counted($0, paths: paths) }
            .sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
        if selected.isEmpty { return "empty" }
        let lines = selected.map { "\(FingerprintOracle.blobHash(files[$0]!)) \($0)" }.joined(separator: "\n")
        return String(FingerprintOracle.hex(Insecure.SHA1.hash(data: Data(lines.utf8))).prefix(12))
    }
}

/// Evidence#6.2's whole answer read from the clause alone: whether a list's `inputs` leave it out of date, given the files of the
/// project (project-relative paths to bytes) and the commits that its branches name (a branch with no entry names none).
nonisolated extension TaskInputsOracle {
    /// The `inputs` shape 6.2 asks for: an object with a `paths` array of strings, a `fingerprint` string and a `refs` object whose
    /// values are strings or null.
    static func shapeIsValid(_ inputs: TaskListOracle.JSON?) -> Bool {
        guard case .object(let o)? = inputs, case .array(let paths)? = o["paths"], case .string? = o["fingerprint"], case .object(let refs)? = o["refs"] else { return false }
        for path in paths { guard case .string = path else { return false } }
        for value in refs.values {
            switch value {
            case .string, .null: continue
            default: return false
            }
        }
        return true
    }

    /// Whether the clause says the list is out of date. `commits` maps a branch name to the commit it names.
    static func isOutOfDate(_ inputs: TaskListOracle.JSON?, files: [String: Data], commits: [String: String]) -> Bool {
        guard shapeIsValid(inputs), case .object(let o)? = inputs, case .array(let rawPaths)? = o["paths"],
              case .string(let recorded)? = o["fingerprint"], case .object(let refs)? = o["refs"] else { return true }
        let paths = rawPaths.compactMap { value -> String? in if case .string(let s) = value { s } else { nil } }
        if fingerprint(paths: paths, files: files) != recorded { return true }
        for (name, value) in refs {
            switch value {
            case .string(let commit): if commits[name] != commit { return true }
            default: if commits[name] != nil { return true }
            }
        }
        return false
    }

    /// Whether the oracle can tell the answer: the shape is wrong (out of date whatever the rest), or its paths and branch names are
    /// plain, so that no reading of `..`, `.`, a trailing slash or a non-ASCII name could differ.
    static func canTell(_ inputs: TaskListOracle.JSON?) -> Bool {
        guard shapeIsValid(inputs) else { return true }
        guard case .object(let o)? = inputs, case .array(let paths)? = o["paths"], case .object(let refs)? = o["refs"] else { return false }
        func plain(_ name: String) -> Bool {
            guard !name.isEmpty, name.unicodeScalars.allSatisfy({ $0.isASCII && $0.value >= 0x20 && $0.value < 0x7F }) else { return false }
            let parts = name.split(separator: "/", omittingEmptySubsequences: false)
            return !parts.contains { $0.isEmpty || $0 == "." || $0 == ".." }
        }
        for path in paths { if case .string(let s) = path, !plain(s) { return false } }
        return refs.keys.allSatisfy(plain)
    }
}

import Foundation
import CryptoKit

/// Evidence#3.1 read from the clause alone. `files` maps project-relative paths to bytes.
nonisolated enum FingerprintOracle {
    static func hex(_ digest: Insecure.SHA1.Digest) -> String { digest.map { String(format: "%02x", $0) }.joined() }

    /// `git hash-object`'s name for `bytes`.
    static func blobHash(_ bytes: Data) -> String {
        var data = Data("blob \(bytes.count)".utf8)
        data.append(0)
        data.append(bytes)
        return hex(Insecure.SHA1.hash(data: data))
    }

    static func included(path: String, spec: String, units: [String]) -> Bool {
        for unit in units {
            let prefix = "units/\(unit)/tests/audit/"
            guard path.hasPrefix(prefix) else { continue }
            let parts = path.dropFirst(prefix.count).split(separator: "/", omittingEmptySubsequences: false).map(String.init)
            if parts.count >= 2, !["oracles", "fixtures", spec].contains(parts[0]) { return false }
            if parts.last == ".DS_Store" { return false }
            if parts.contains(".build") || parts.contains("xcuserdata") { return false }
            return true
        }
        return false
    }

    static func fingerprint(spec: String, units: [String], files: [String: Data]) -> String {
        let paths = files.keys.filter { included(path: $0, spec: spec, units: units) }
            .sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
        if paths.isEmpty { return "empty" }
        let lines = paths.map { "\(blobHash(files[$0]!)) \($0)" }.joined(separator: "\n")
        return String(hex(Insecure.SHA1.hash(data: Data(lines.utf8))).prefix(12))
    }
}

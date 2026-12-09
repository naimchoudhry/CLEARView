// clear-implements: evidence#3.1
// clear-implements: evidence#6.2
import CryptoKit
import EvidenceContract
import Foundation

/// A spec's evidence fingerprint, as `clear/bin/clear fingerprint <spec>` prints it under `evidence` (evidence#3.1).
nonisolated enum EvidenceFingerprint {
    static func of(spec: String, units: [String], in folder: ProjectFolder) throws(EvidenceError) -> String {
        var files: [String] = []
        for unit in units {
            let audit = "units/\(unit)/tests/audit"
            guard folder.isDirectory(audit) else { continue }
            let others = folder.folders(in: audit)
                .filter { $0 != spec && $0 != "oracles" && $0 != "fixtures" }
                .map { "\(audit)/\($0)/" }
            files += folder.files(under: audit, excluding: others)
        }
        return try of(files: files, in: folder)
    }

    /// The fingerprint of `files`, relative paths in `folder`, as `clear/bin/clear`'s `fingerprint_of` works one out:
    /// each file's blob name and path on a line, in the order of the paths' UTF-8 bytes, the lines' SHA-1 cut to 12
    /// digits, or "empty" with no file (evidence#3.1, #6.2).
    static func of(files: [String], in folder: ProjectFolder) throws(EvidenceError) -> String {
        guard !files.isEmpty else { return "empty" }
        var lines: [String] = []
        for path in files.sorted(by: Paths.byBytes) {
            let data: Data
            do {
                data = try folder.data(path)
            } catch {
                throw .unreadable("\(path) can't be read.")
            }
            lines.append("\(blobName(of: data)) \(path)")
        }
        return String(hex(Insecure.SHA1.hash(data: Data(lines.joined(separator: "\n").utf8))).prefix(12))
    }

    /// The name git gives the file's bytes as a blob, as `git hash-object` prints it.
    static func blobName(of data: Data) -> String {
        var hasher = Insecure.SHA1()
        hasher.update(data: Data("blob \(data.count)\0".utf8))
        hasher.update(data: data)
        return hex(hasher.finalize())
    }

    static func hex(_ bytes: some Sequence<UInt8>) -> String {
        let digits = Array("0123456789abcdef")
        var text = ""
        for byte in bytes {
            text.append(digits[Int(byte >> 4)])
            text.append(digits[Int(byte & 0x0f)])
        }
        return text
    }
}

// clear-implements: evidence#1.1
// clear-implements: evidence#1.2
// clear-implements: evidence#1.4
// clear-implements: evidence#3.1
// clear-implements: evidence#4.1
import Foundation

/// The opened folder, read only: its files listed as `clear/bin/clear`'s `files_under` lists them, and its specs
/// found as its `spec_dirs` finds them.
nonisolated struct ProjectFolder {
    let url: URL

    func url(of relativePath: String) -> URL {
        url.appending(path: relativePath, directoryHint: .inferFromPath)
    }

    func isFile(_ relativePath: String) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url(of: relativePath).path(percentEncoded: false),
                                              isDirectory: &isDirectory) && !isDirectory.boolValue
    }

    func isDirectory(_ relativePath: String) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url(of: relativePath).path(percentEncoded: false),
                                              isDirectory: &isDirectory) && isDirectory.boolValue
    }

    func data(_ relativePath: String) throws -> Data {
        try Data(contentsOf: url(of: relativePath))
    }

    /// The names of the folders directly in `relativePath`, following links, as `Path.glob("*")` with `is_dir()`.
    func folders(in relativePath: String) -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: url(of: relativePath).path(percentEncoded: false)))
            ?? []
        return names.filter { isDirectory("\(relativePath)/\($0)") }.sorted(by: Paths.byBytes)
    }

    /// Every file under `relativePath`, as `files_under` gives them: following links to files, leaving out
    /// `.DS_Store` files, anything in a `.build` or `xcuserdata` folder, and paths that start with one of `excluded`,
    /// in the order of their paths' UTF-8 bytes (evidence#3.1).
    func files(under relativePath: String, excluding excluded: [String] = []) -> [String] {
        var found: [String] = []
        walk(relativePath, into: &found)
        return found
            .filter { path in
                !path.hasSuffix("/.DS_Store") && !path.contains("/.build/") && !path.contains("/xcuserdata/")
                    && !excluded.contains { path.hasPrefix($0) }
            }
            .sorted(by: Paths.byBytes)
    }

    /// The folders under `specs` that hold a `requirements.md`, by spec name: the folder's name. Where two share a
    /// name, the later in path order is the spec, as in `spec_dirs` (evidence#1.1).
    func specFolders() -> [(name: String, path: String)] {
        var found: [String] = []
        walk("specs", into: &found)
        var folders: [String: String] = [:]
        for path in found.sorted(by: Paths.byComponents) where path.hasSuffix("/requirements.md") {
            let folder = String(path.dropLast("/requirements.md".count))
            folders[String(folder.split(separator: "/").last ?? "")] = folder
        }
        return folders.map { (name: $0.key, path: $0.value) }.sorted { Paths.byBytes($0.name, $1.name) }
    }

    /// Adds every file under `relativePath` to `found`. Links to files count as files; linked folders aren't entered.
    /// `.build` and `xcuserdata` folders aren't entered either, as nothing in them is ever listed.
    private func walk(_ relativePath: String, into found: inout [String]) {
        let keys: [URLResourceKey] = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]
        guard let entries = try? FileManager.default.contentsOfDirectory(at: url(of: relativePath),
                                                                         includingPropertiesForKeys: keys) else {
            return
        }
        for entry in entries {
            let name = entry.lastPathComponent
            let path = "\(relativePath)/\(name)"
            let values = try? entry.resourceValues(forKeys: Set(keys))
            if values?.isSymbolicLink == true {
                if isFile(path) {
                    found.append(path)
                }
            } else if values?.isDirectory == true {
                if name != ".build" && name != "xcuserdata" {
                    walk(path, into: &found)
                }
            } else if values?.isRegularFile == true {
                found.append(path)
            }
        }
    }
}

/// Orders of relative paths.
nonisolated enum Paths {
    /// By their UTF-8 bytes.
    static func byBytes(_ lhs: String, _ rhs: String) -> Bool {
        lhs.utf8.lexicographicallyPrecedes(rhs.utf8)
    }

    /// By their names, folder by folder, as Python orders `Path`s.
    static func byComponents(_ lhs: String, _ rhs: String) -> Bool {
        lhs.split(separator: "/", omittingEmptySubsequences: false)
            .lexicographicallyPrecedes(rhs.split(separator: "/", omittingEmptySubsequences: false)) {
                $0.utf8.lexicographicallyPrecedes($1.utf8)
            }
    }
}

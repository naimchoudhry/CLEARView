import Foundation

/// A synthetic CLEAR project in a temporary folder, removed when the value goes away.
final class Project {
    let root: URL

    /// A new empty project folder, or, with `adopting`, an existing folder (such as a fresh git worktree).
    init(rules: Bool = true, adopting existing: URL? = nil) {
        root = existing ?? FileManager.default.temporaryDirectory
            .appendingPathComponent("evidence-audit-\(UUID().uuidString)", isDirectory: true)
        try! FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        if rules { write("clear/rules.md", "# Rules\n") }
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    func url(_ path: String) -> URL { root.appendingPathComponent(path) }

    func write(_ path: String, _ text: String) { write(path, data: Data(text.utf8)) }

    func write(_ path: String, data: Data) {
        let file = url(path)
        try! FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! data.write(to: file)
    }

    func read(_ path: String) -> String { String(decoding: try! Data(contentsOf: url(path)), as: UTF8.self) }

    /// Every regular file under the project as stored on disk: relative path (names as the file system holds them, which
    /// can differ from the names written) to bytes.
    func filesOnDisk() -> [String: Data] {
        var out: [String: Data] = [:]
        for relative in FileManager.default.subpaths(atPath: root.path) ?? [] {
            let url = root.appendingPathComponent(relative)
            if (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true, let data = try? Data(contentsOf: url) { out[relative] = data }
        }
        return out
    }

    func remove(_ path: String) { try? FileManager.default.removeItem(at: url(path)) }

    /// Writes `<parent>/<name>/requirements.md` with the front matter CLEAR gives a spec.
    /// `tier` nil leaves the line out; `units` is written as given (`[u]`, `u`, `[u, v]`).
    @discardableResult
    func spec(_ name: String, under parent: String = "specs", tier: Int? = 2, units: String = "[u]",
              body: [String]) -> String {
        var front = ["---", "clear: 0.3", "spec: \(name)"]
        if let tier { front.append("tier: \(tier)") }
        front += ["owners:", "  spec: \"@someone\"", "  product: \"@someone\"", "units: \(units)",
                  "evidence: tests/audit/\(name)/", "run: \"swift test\"", "setup: none", "time_limit: 60", "---", "",
                  "# \(name)", "", "### Requirement 1: Things", ""]
        let path = "\(parent)/\(name)/requirements.md"
        write(path, (front + body).joined(separator: "\n") + "\n")
        return path
    }

    func writeLines(_ path: String, _ lines: [String]) { write(path, lines.joined(separator: "\n") + "\n") }
}

/// Spec `a` (units [u], Tier 2, clauses 1.1 and 2.1), the starting point of most record tests.
extension Project {
    func specA(tier: Int? = 2) {
        spec("a", tier: tier, body: ["- [1.1] THE A SHALL be.", "- [2.1] THE A SHALL stay."])
    }
}

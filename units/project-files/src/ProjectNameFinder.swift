// clear-implements: project-files#4.1
// clear-implements: project-files#4.2
// clear-implements: project-files#7.1
import Foundation

/// Names a scanned folder's project from what the folder itself holds, never its subfolders.
nonisolated enum ProjectNameFinder {
    static func name(of root: URL, entries: [ScanEntry]) -> String {
        let candidates = entries.filter { !$0.name.hasPrefix(".") && !$0.isSymbolicLink }.sorted(by: ScanEntry.finderOrder)
        // 1. Only the first README counts; if its heading gives no name, the next source does.
        if let readme = candidates.first(where: { $0.isRegularFile && isReadmeName($0.name) }) {
            if let data = try? Data(contentsOf: readme.url), let heading = firstHeading(in: FileText.decode(data)) {
                return heading
            }
        }
        // 2. An Xcode workspace, else an Xcode project: a folder with that extension, in any letter case.
        for ext in ["xcworkspace", "xcodeproj"] {
            if let project = candidates.first(where: { $0.isFolder && $0.url.pathExtension.lowercased() == ext }) {
                return project.url.deletingPathExtension().lastPathComponent
            }
        }
        // 3. Package.swift's `name:`, straight after `Package(` (not the end of a longer name, such as `MyPackage(`).
        if let manifest = candidates.first(where: { $0.isRegularFile && $0.name == "Package.swift" }),
           let data = try? Data(contentsOf: manifest.url), let name = packageSwiftName(in: FileText.decode(data)) {
            return name
        }
        // 4. package.json's top-level "name".
        if let manifest = candidates.first(where: { $0.isRegularFile && $0.name == "package.json" }),
           let data = try? Data(contentsOf: manifest.url),
           let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let name = object["name"] as? String, !isBlank(name) {
            return name
        }
        // 5. The folder's own name.
        return root.lastPathComponent
    }

    static func isReadmeName(_ name: String) -> Bool {
        ["readme.md", "readme.markdown"].contains(name.lowercased())
    }

    static func packageSwiftName(in text: String) -> String? {
        guard let match = text.firstMatch(of: /\bPackage\(\s*name:\s*"((?:[^"\\]|\\.)*)"/) else { return nil }
        let name = String(match.output.1).replacing(/\\(.)/) { String($0.output.1) }
        return isBlank(name) ? nil : name
    }

    /// The text of the README's first level-one heading, or nil if it has none or its text is empty (4.2).
    static func firstHeading(in text: String) -> String? {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map { line in
            line.hasSuffix("\r") ? line.dropLast() : line
        }
        var openFence: FenceRun?
        for (index, line) in lines.enumerated() {
            let indent = line.prefix(while: { $0 == " " }).count
            let rest = line.dropFirst(indent)
            if let fence = openFence {
                if indent <= 3, let run = FenceRun(at: rest), run.marker == fence.marker, run.length >= fence.length,
                   rest.dropFirst(run.length).allSatisfy({ $0 == " " || $0 == "\t" }) {
                    openFence = nil
                }
                continue
            }
            guard indent <= 3 else { continue }
            if let run = FenceRun(at: rest), run.length >= 3 {
                openFence = run
            } else if rest == "#" || rest.hasPrefix("# ") || rest.hasPrefix("#\t") {
                return cleaned(withoutClosingHashes(rest.dropFirst()))
            } else if rest.lowercased().hasPrefix("<h1>") || rest.lowercased().hasPrefix("<h1 ") {
                let element = ([String(rest)] + lines[(index + 1)...].map(String.init)).joined(separator: "\n")
                return cleaned(contentOfH1(element))
            }
        }
        return nil
    }

    /// A run of three or more backticks or tildes opens a fence; a longer or equal run of the same closes it.
    private struct FenceRun {
        let marker: Character
        let length: Int

        init?(at text: Substring) {
            guard let first = text.first, first == "`" || first == "~" else { return nil }
            marker = first
            length = text.prefix(while: { $0 == first }).count
        }
    }

    /// Removes a closing run of `#`s that is all of the text or follows a space or a tab: `# C#` keeps its `#`.
    private static func withoutClosingHashes(_ content: Substring) -> String {
        let text = content.trimmingCharacters(in: CharacterSet(charactersIn: " \t"))
        if text.allSatisfy({ $0 == "#" }) { return "" }
        let hashes = text.reversed().prefix(while: { $0 == "#" }).count
        let before = text.dropLast(hashes)
        if hashes > 0, let last = before.last, last == " " || last == "\t" {
            return String(before)
        }
        return text
    }

    /// What is between the `<h1 …>` start tag and `</h1>`, which may be on a later line.
    private static func contentOfH1(_ element: String) -> String {
        guard let startTagEnd = element.firstIndex(of: ">") else { return "" }
        let content = element[element.index(after: startTagEnd)...]
        if let end = content.range(of: "</h1>", options: .caseInsensitive) {
            return String(content[..<end.lowerBound])
        }
        return String(content)
    }

    private static func cleaned(_ heading: String) -> String? {
        let text = heading
            .replacing(/<[^>]*>/, with: "")
            .replacing(/!\[[^\]]*\]\([^)]*\)/, with: "")
            .replacing(/\[([^\]]*)\]\([^)]*\)/) { String($0.output.1) }
            .replacing(/[*`]/, with: "")
            .replacing(/\s+/, with: " ")
            .trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? nil : text
    }

    private static func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

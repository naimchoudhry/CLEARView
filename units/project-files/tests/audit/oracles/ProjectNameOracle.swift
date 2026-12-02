import Foundation

/// The project's name, written from clauses 4.1 and 4.2 alone (slow and plain).
enum ProjectNameOracle {
    /// What sits directly in the scanned folder.
    enum Entry {
        case file(String)          // a regular file and its text
        case unreadableFile        // a regular file with permissions 000
        case folder
        case link(String)          // a symbolic link, whatever it leads to
    }

    static func name(entries: [String: Entry], folderName: String) -> String {
        // Only visible entries of the right kind count (4.1, after the list).
        let visible = entries.filter { !$0.key.hasPrefix(".") }
        func regularText(_ name: String) -> String? { if case .file(let t)? = visible[name] { return t } else { return nil } }
        func folders(withExtension ext: String) -> [String] {
            visible.filter { if case .folder = $0.value { return $0.key.lowercased().hasSuffix(ext) } else { return false } }.keys.sorted(by: finderLess)
        }
        // 1. only the first README counts, and only if it can be read
        let readmes = visible.filter { entry in
            guard ["readme.md", "readme.markdown"].contains(entry.key.lowercased()) else { return false }
            switch entry.value { case .file, .unreadableFile: return true; default: return false }
        }.keys.sorted(by: finderLess)
        if let first = readmes.first, let text = regularText(first), let heading = readmeHeading(text), !heading.isEmpty {
            return heading
        }
        // 2. Xcode workspace, then project
        for ext in [".xcworkspace", ".xcodeproj"] {
            if let first = folders(withExtension: ext).first {
                let stem = String(first.dropLast(ext.count))
                if !stem.isEmpty { return stem }
            }
        }
        // 3. Package.swift
        if let text = regularText("Package.swift"), let n = packageSwiftName(text), !n.isEmpty { return n }
        // 4. package.json
        if let text = regularText("package.json"), let n = packageJSONName(text), !n.isEmpty { return n }
        // 5. the folder
        return folderName
    }

    static func packageSwiftName(_ text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: #"(?<![A-Za-z0-9_])Package\(\s*name:\s*"((?:[^"\\]|\\.)*)""#) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range), let r = Range(match.range(at: 1), in: text) else { return nil }
        return unescape(String(text[r]))
    }

    static func unescape(_ s: String) -> String {
        var out = ""
        var escaped = false
        for ch in s {
            if escaped {
                switch ch { case "n": out.append("\n"); case "t": out.append("\t"); default: out.append(ch) }
                escaped = false
            } else if ch == "\\" { escaped = true } else { out.append(ch) }
        }
        return out
    }

    static func packageJSONName(_ text: String) -> String? {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return object["name"] as? String
    }

    /// 4.2: the cleaned text of the first level-one heading, or nil when there is none. An empty string means a
    /// heading was found but nothing is left of it.
    static func readmeHeading(_ text: String) -> String? {
        let lines = text.components(separatedBy: "\n")
        var fence: (char: Character, count: Int)?
        var i = 0
        while i < lines.count {
            let line = lines[i]
            let lead = line.prefix(while: { $0 == " " }).count
            let rest = line.dropFirst(lead)
            if let open = fence {
                if lead <= 3, let c = rest.first, c == open.char {
                    let run = rest.prefix(while: { $0 == c })
                    let tail = rest.dropFirst(run.count)
                    if run.count >= open.count, tail.allSatisfy({ $0 == " " || $0 == "\t" }) { fence = nil }
                }
                i += 1
                continue
            }
            if lead <= 3, let c = rest.first, c == "`" || c == "~" {
                let n = rest.prefix(while: { $0 == c }).count
                if n >= 3 { fence = (c, n); i += 1; continue }
            }
            if lead <= 3, rest.first == "#" {
                let after = rest.dropFirst()
                if after.isEmpty || after.first == " " || after.first == "\t" {
                    return clean(String(after), closingHashes: true)
                }
            }
            let lower = rest.lowercased()
            if lead <= 3, lower.hasPrefix("<h1>") || lower.hasPrefix("<h1 ") {
                let joined = ([String(rest)] + lines[(i + 1)...]).joined(separator: "\n")
                var element = joined
                if let end = joined.range(of: "</h1>", options: .caseInsensitive) { element = String(joined[..<end.upperBound]) }
                return clean(element, closingHashes: false)
            }
            i += 1
        }
        return nil
    }

    static func clean(_ raw: String, closingHashes: Bool) -> String {
        var s = raw
        if closingHashes { s = s.replacingOccurrences(of: #"(^|[ \t])#+[ \t]*$"#, with: "", options: .regularExpression) }
        s = s.replacingOccurrences(of: #"!\[[^\]]*\]\([^)]*\)"#, with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\[([^\]]*)\]\([^)]*\)"#, with: "$1", options: .regularExpression)
        s = s.replacingOccurrences(of: #"<[^>]*>"#, with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "*", with: "").replacingOccurrences(of: "`", with: "")
        return s.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
}

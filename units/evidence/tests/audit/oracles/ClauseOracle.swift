import Foundation

/// Evidence#1.1 read from the clause alone: the live clauses of a `requirements.md`, slowly and plainly.
nonisolated enum ClauseOracle {
    struct Clause: Equatable { let id: String; let statement: String }

    /// Two or more numbers joined by dots, with an optional lowercase letter after the last.
    static func isID(_ text: String) -> Bool {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count >= 2 else { return false }
        for (i, part) in parts.enumerated() {
            var chars = Array(part)
            if i == parts.count - 1, let last = chars.last, last >= "a" && last <= "z" { chars.removeLast() }
            if chars.isEmpty || !chars.allSatisfy({ $0 >= "0" && $0 <= "9" }) { return false }
        }
        return true
    }

    static func indent(_ line: String) -> Int { line.prefix(while: { $0 == " " }).count }

    /// (id, text) when `line` is a clause line: indented by fewer than four spaces, `- [<id>] <text>`.
    static func clauseLine(_ line: String) -> (id: String, text: String)? {
        guard indent(line) < 4 else { return nil }
        let rest = line.drop(while: { $0 == " " })
        guard rest.hasPrefix("- [") else { return nil }
        let afterBracket = rest.dropFirst(3)
        guard let close = afterBracket.firstIndex(of: "]") else { return nil }
        let id = String(afterBracket[afterBracket.startIndex..<close])
        guard isID(id) else { return nil }
        let after = afterBracket[afterBracket.index(after: close)...]
        guard after.hasPrefix(" ") else { return nil }
        return (id, after.trimmingCharacters(in: .whitespaces))
    }

    static func isTombstone(_ text: String) -> Bool {
        ["SUPERSEDED", "RETIRED", "MOVED"].contains { text.hasPrefix($0) }
    }

    static func clauses(in text: String) -> [Clause] {
        let lines = text.components(separatedBy: "\n")
        var result: [Clause] = []
        for (i, line) in lines.enumerated() {
            guard let (id, first) = clauseLine(line), !isTombstone(first) else { continue }
            var pieces = [first]
            var j = i + 1
            while j < lines.count {
                let next = lines[j]
                let trimmed = next.trimmingCharacters(in: .whitespaces)
                if trimmed.isEmpty || indent(next) == 0 || trimmed.hasPrefix("- ") { break }
                pieces.append(trimmed)
                j += 1
            }
            result.append(Clause(id: id, statement: pieces.joined(separator: " ")))
        }
        return result
    }
}

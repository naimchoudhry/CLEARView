import Foundation

/// Evidence#1.5 read from the clause alone: the steps of a disabled test, from the literal that is the first argument
/// of its `.disabled(`.
nonisolated enum StepsOracle {
    /// The string a literal holds, with each backslash and the character after it read as that character, or nil when
    /// `text` doesn't start with an opening quote or the literal isn't closed.
    static func literal(_ text: Substring) -> String? {
        guard text.first == "\"" else { return nil }
        var out = ""
        var escaped = false
        for c in text.dropFirst() {
            if escaped { out.append(c); escaped = false }
            else if c == "\\" { escaped = true }
            else if c == "\"" { return out }
            else { out.append(c) }
        }
        return nil
    }

    /// The steps `value`, the string the literal holds, gives: after "NOT RUN: needs ", the needs end at the first ": "
    /// that no parenthesis left open holds; the steps are what follows it, or nil when there is no such ": " or nothing
    /// follows it.
    static func steps(ofString value: String) -> String? {
        let prefix = "NOT RUN: needs "
        guard value.hasPrefix(prefix) else { return nil }
        let rest = Array(value.dropFirst(prefix.count))
        var open = 0
        var i = 0
        while i < rest.count {
            let c = rest[i]
            if c == "(" { open += 1 }
            else if c == ")" { if open > 0 { open -= 1 } }
            else if c == ":", open == 0, i + 1 < rest.count, rest[i + 1] == " " {
                let steps = String(rest[(i + 2)...])
                return steps.isEmpty ? nil : steps
            }
            i += 1
        }
        return nil
    }

    /// The steps of the test whose lines are `lines`: its `.disabled(` argument, found after the `@Test` and before the
    /// first `func `, as a literal that is the first argument.
    static func steps(ofTestLines lines: [String]) -> String? {
        guard let testIndex = lines.firstIndex(where: { $0.contains(Tag.test) }) else { return nil }
        var scanned = ""
        for line in lines[testIndex...] {
            if let r = line.range(of: "func ") { scanned += line[..<r.lowerBound]; break }
            scanned += line + "\n"
        }
        guard let r = scanned.range(of: ".disabled(") else { return nil }
        var after = scanned[r.upperBound...]
        while let f = after.first, f == " " || f == "\n" || f == "\t" { after = after.dropFirst() }
        guard let value = literal(after) else { return nil }
        return steps(ofString: value)
    }
}

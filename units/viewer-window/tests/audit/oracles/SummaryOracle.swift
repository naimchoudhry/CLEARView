import Foundation

/// The length rule of viewer-window#14.6 for plain text: sentences of letters that each begin with a capital and end
/// with `.`, `!` or `?`, so each ends where it should and nowhere else.
nonisolated enum SummaryOracle {
    static let limit = 200

    /// "as many whole sentences as fit in 200 characters, and at least the first. A first sentence longer than that is
    /// cut at its last space within its first 200 characters, or, with no such space, after 199 characters; its
    /// trailing spaces, `,`, `;` and `:` are then dropped, and "…" added." (Plain text holds no code, so no cut splits
    /// a code span.)
    static func summary(ofSentences sentences: [String]) -> String {
        guard let first = sentences.first else { return "" }
        if first.count > limit {
            let chars = Array(first)
            var cut = limit - 1
            for index in 0..<min(limit, chars.count) where chars[index] == " " { cut = index }
            var prefix = String(chars[0..<cut])
            while let last = prefix.last, " ,;:".contains(last) { prefix.removeLast() }
            return prefix + "…"
        }
        var result = first
        for sentence in sentences.dropFirst() {
            let next = result + " " + sentence
            if next.count <= limit { result = next } else { break }
        }
        return result
    }
}

/// The front matter rule of viewer-window#14.6, written from the clause alone: front matter runs from a first line
/// `---` to the next line `---` or `...`, each with nothing after it but spaces or tabs; a first line `---` with no
/// such line after it, or with anything before its `---`, starts none.
nonisolated enum FrontMatterOracle {
    /// A line is `marker` and then only spaces or tabs.
    static func isMarker(_ line: Substring, _ marker: String) -> Bool {
        guard line.hasPrefix(marker) else { return false }
        return line.dropFirst(marker.count).allSatisfy { $0 == " " || $0 == "\t" }
    }

    /// The text after the front matter's closing line, or nil when `text` starts no front matter. Lines are split at
    /// `\n` only.
    static func rest(of text: String) -> String? {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        guard let first = lines.first, isMarker(first, "---") else { return nil }
        for index in 1..<max(lines.count, 1) where isMarker(lines[index], "---") || isMarker(lines[index], "...") {
            return lines[(index + 1)...].joined(separator: "\n")
        }
        return nil
    }
}

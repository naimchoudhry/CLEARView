import Foundation

/// Evidence#4.1 read from the clause alone.
nonisolated enum UsesOracle {
    static let keywords: Set<String> = ["struct", "class", "enum", "actor", "protocol", "typealias", "func", "let", "var"]

    static func isIdentifierChar(_ c: Character) -> Bool { c == "_" || c.isLetter || c.isNumber }

    /// The names a Swift file declares: on each line that isn't indented, after attributes and modifiers, a keyword
    /// then the name.
    static func declaredNames(in text: String, modifiers: Set<String> = ["public", "internal", "final", "nonisolated", "open", "indirect", "static"]) -> Set<String> {
        var names = Set<String>()
        for line in text.components(separatedBy: "\n") {
            guard let first = line.first, first != " ", first != "\t" else { continue }
            var words = line.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
            while let w = words.first, w.hasPrefix("@") || modifiers.contains(w) { words.removeFirst() }
            guard let keyword = words.first, keywords.contains(keyword), words.count >= 2 else { continue }
            let name = String(words[1].prefix(while: isIdentifierChar))
            if !name.isEmpty { names.insert(name) }
        }
        return names
    }

    /// Whether `name` occurs in `text` as a whole word.
    static func holds(_ text: String, word name: String) -> Bool {
        let chars = Array(text)
        let target = Array(name)
        guard !target.isEmpty, chars.count >= target.count else { return false }
        for start in 0...(chars.count - target.count) where Array(chars[start..<(start + target.count)]) == target {
            let before = start > 0 ? chars[start - 1] : " "
            let afterIndex = start + target.count
            let after = afterIndex < chars.count ? chars[afterIndex] : " "
            if !isIdentifierChar(before) && !isIdentifierChar(after) { return true }
        }
        return false
    }

    /// The paths among `candidates` (path → text) that declare a name `text` holds, in path order, `itself` left out.
    static func uses(text: String, itself: String, candidates: [String: String]) -> [String] {
        candidates.keys.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
            .filter { $0 != itself && $0.hasSuffix(".swift") && declaredNames(in: candidates[$0]!).contains { holds(text, word: $0) } }
    }
}

// clear-implements: evidence#1.4
// clear-implements: evidence#4.1
import Foundation

/// The oracle and fixture files an evidence file uses: those that declare a name its text holds as a whole word
/// (evidence#4.1).
nonisolated enum EvidenceUses {
    /// The `units/<unit>/tests/audit` folder that holds `relativePath`, or nil when it isn't an evidence file.
    static func auditFolder(of relativePath: String) -> String? {
        let parts = relativePath.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count >= 5, parts[0] == "units", parts[2] == "tests", parts[3] == "audit",
              !parts.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }) else { return nil }
        return parts[0...3].joined(separator: "/")
    }

    /// The files in `audit`'s `oracles` and `fixtures` folders, `relativePath` left out, that declare a name `text`
    /// holds as a whole word, in path order.
    static func uses(of relativePath: String, text: String, audit: String, in folder: ProjectFolder) -> [String] {
        let words = Self.words(in: text)
        let candidates = (folder.files(under: "\(audit)/oracles") + folder.files(under: "\(audit)/fixtures"))
            .filter { $0 != relativePath && $0.hasSuffix(".swift") }
        return candidates.filter { path in
            guard let data = try? folder.data(path) else { return false }
            return !declaredNames(in: String(decoding: data, as: UTF8.self)).isDisjoint(with: words)
        }
        .sorted(by: Paths.byBytes)
    }

    /// The whole words in a text: its longest runs of letters, digits and underscores.
    static func words(in text: String) -> Set<Substring> {
        Set(text.split(whereSeparator: { !Identifiers.isWordCharacter($0) }))
    }

    /// The names a Swift file declares on lines that aren't indented.
    static func declaredNames(in text: String) -> Set<Substring> {
        Set(text.split(whereSeparator: \.isNewline).compactMap(declaredName))
    }

    private static let keywords: Set<Substring> = ["struct", "class", "enum", "actor", "protocol", "typealias", "func",
                                                   "let", "var"]
    private static let modifiers: Set<Substring> = [
        "public", "private", "fileprivate", "internal", "package", "open", "final", "static", "nonisolated",
        "isolated", "dynamic", "lazy", "weak", "unowned", "mutating", "nonmutating", "override", "required",
        "convenience", "optional", "indirect", "prefix", "postfix", "infix", "distributed", "consuming", "borrowing",
    ]

    /// The name a line declares: after any attributes (words starting `@`, with their arguments) and modifiers,
    /// one of the keywords, then the name.
    static func declaredName(in line: Substring) -> Substring? {
        guard let first = line.first, !first.isWhitespace else { return nil }
        var rest = line
        while rest.first == "@" {
            rest = skippingArguments(rest.dropFirst().drop(while: Identifiers.isWordCharacter))
                .drop(while: \.isWhitespace)
        }
        while true {
            let word = rest.prefix(while: Identifiers.isWordCharacter)
            guard modifiers.contains(word) else { break }
            rest = skippingArguments(rest.dropFirst(word.count)).drop(while: \.isWhitespace)
        }
        let keyword = rest.prefix(while: Identifiers.isWordCharacter)
        guard keywords.contains(keyword) else { return nil }
        rest = rest.dropFirst(keyword.count)
        guard rest.first?.isWhitespace == true else { return nil }
        rest = rest.drop(while: \.isWhitespace)
        let name = rest.prefix(while: Identifiers.isWordCharacter)
        guard let start = name.first, !start.isNumber else { return nil }
        return name
    }

    /// `text` after the parenthesised arguments it starts with, if any, such as `(set)` or `(macOS 15, *)`.
    private static func skippingArguments(_ text: Substring) -> Substring {
        guard text.first == "(" else { return text }
        var depth = 0
        for index in text.indices {
            if text[index] == "(" {
                depth += 1
            } else if text[index] == ")" {
                depth -= 1
                if depth == 0 {
                    return text[text.index(after: index)...]
                }
            }
        }
        return text[text.endIndex...]
    }
}

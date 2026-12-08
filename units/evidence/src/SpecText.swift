// clear-implements: evidence#1.1
// clear-implements: evidence#1.4
import Foundation

/// What a spec's `requirements.md` says: its tier and units from its front matter, read as `clear/bin/clear` reads
/// it, and its clauses (evidence#1.1).
nonisolated struct SpecText {
    nonisolated struct Clause {
        let id: String
        /// The text after the ID, with the lines that wrap it, up to its first sub-item, joined by single spaces.
        var statement: String
        let isTombstone: Bool
    }

    let tier: Int
    let units: [String]
    /// Every clause, tombstones included, in the order the text first gives each ID.
    let clauses: [Clause]

    init(_ text: String) {
        let meta = Self.frontMatter(text)
        if case .text(let tier) = meta["tier"], let number = Int(tier) {
            self.tier = number
        } else {
            self.tier = 3
        }
        switch meta["units"] {
        case .list(let units): self.units = units
        case .text(let unit) where !unit.isEmpty: self.units = [unit]
        default: self.units = []
        }
        clauses = Self.clauses(text)
    }

    nonisolated enum Value {
        case text(String)
        case list([String])
    }

    /// The flat front matter `clear/bin/clear`'s `front_matter` reads: `key: value` lines between a first line
    /// `---` and the next, where a bracketed value is a list.
    static func frontMatter(_ text: String) -> [String: Value] {
        guard text.hasPrefix("---\n") else { return [:] }
        let body = text.dropFirst(4)
        guard let end = body.range(of: "\n---\n") else { return [:] }
        var data: [String: Value] = [:]
        for line in body[..<end.lowerBound].split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            guard !line.allSatisfy(\.isWhitespace), line.first != " ", line.first != "\t",
                  let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: colon)...])
            if let comment = value.range(of: " #") {
                value = String(value[..<comment.lowerBound])
            }
            value = value.trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("["), value.hasSuffix("]"), value.count >= 2 {
                data[key] = .list(value.dropFirst().dropLast().split(separator: ",", omittingEmptySubsequences: false)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                    .map { Self.unquoted($0) })
            } else {
                data[key] = .text(Self.unquoted(value))
            }
        }
        return data
    }

    /// `text` without the quotes, single or double, at either end.
    private static func unquoted(_ text: some StringProtocol) -> String {
        var text = Substring(text)
        while let first = text.first, first == "'" || first == "\"" {
            text = text.dropFirst()
        }
        while let last = text.last, last == "'" || last == "\"" {
            text = text.dropLast()
        }
        return String(text)
    }

    /// The clauses in `text`. An ID given twice keeps its first place and takes its last text, as in `clear/bin/clear`'s
    /// `clauses_in`.
    static func clauses(_ text: String) -> [Clause] {
        var clauses: [Clause] = []
        var places: [String: Int] = [:]
        var growing: Int?
        for line in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            if let found = clauseLine(line) {
                let clause = Clause(id: found.id, statement: found.text, isTombstone: isTombstone(found.text))
                if let place = places[found.id] {
                    clauses[place] = clause
                    growing = place
                } else {
                    places[found.id] = clauses.count
                    growing = clauses.count
                    clauses.append(clause)
                }
            } else if let place = growing, isWrap(line) {
                clauses[place].statement += " " + line.trimmingCharacters(in: .whitespaces)
            } else {
                growing = nil
            }
        }
        return clauses
    }

    /// Whether `line` wraps the clause above it: indented by spaces, and neither blank nor a sub-item (`- `).
    static func isWrap(_ line: Substring) -> Bool {
        let text = line.trimmingCharacters(in: .whitespaces)
        return line.first == " " && !text.isEmpty && !text.hasPrefix("- ")
    }

    /// `- [<id>] <text>` indented by fewer than four spaces, the ID being two or more numbers joined by dots with an
    /// optional lowercase letter after them; the text without the spaces and tabs around it.
    static func clauseLine(_ line: Substring) -> (id: String, text: String)? {
        var rest = line.drop(while: { $0 == " " })
        guard line.distance(from: line.startIndex, to: rest.startIndex) < 4, rest.hasPrefix("- [") else { return nil }
        rest = rest.dropFirst(3)
        let start = rest.startIndex
        var numbers = 0
        while true {
            let digits = rest.prefix(while: \.isASCIIDigit)
            guard !digits.isEmpty else { return nil }
            numbers += 1
            rest = rest[digits.endIndex...]
            guard rest.first == ".", rest.dropFirst().first?.isASCIIDigit == true else { break }
            rest = rest.dropFirst()
        }
        guard numbers >= 2 else { return nil }
        if let letter = rest.first, letter.isASCII, letter.isLowercase {
            rest = rest.dropFirst()
        }
        let id = String(line[start..<rest.startIndex])
        guard rest.hasPrefix("] ") else { return nil }
        return (id, rest.dropFirst(2).trimmingCharacters(in: .whitespaces))
    }

    /// Whether a clause's text starts SUPERSEDED, RETIRED or MOVED.
    static func isTombstone(_ text: String) -> Bool {
        ["SUPERSEDED", "RETIRED", "MOVED"].contains { text.hasPrefix($0) }
    }
}

/// The characters of names in Swift source and of regular-expression words.
nonisolated enum Identifiers {
    static func isWordCharacter(_ character: Character) -> Bool {
        character == "_" || character.isLetter || character.isNumber
    }
}

nonisolated extension Character {
    var isASCIIDigit: Bool {
        isASCII && isNumber
    }
}

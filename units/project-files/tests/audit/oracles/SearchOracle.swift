import Foundation
import ProjectFilesContract

// A slow, obviously correct reference for project-files Requirement 8, written from the clauses alone (8.1-8.6).
// Lines split at `\n`, `\r\n` and `\r` only (8.1 intro); offsets are UTF-16 (8.1); a word character is a letter or a
// number of any script, or `_` (Requirement 8 intro). The mode is part of the search (8.3): it holds around the whole
// query as a lookbehind and a lookahead would, and where the query's text fails it the search goes on, so a later,
// shorter or other match can still be found. Matches are found from the start of the line without overlapping, and
// empty ones are never returned (8.5). A regular expression must be valid on its own and with the mode around it (8.4).

/// One line of one file that holds matches, flattened for comparison.
nonisolated struct Hit: Equatable, CustomStringConvertible {
    var path: String
    var number: Int
    var text: String
    var matches: [Range<Int>]

    init(_ path: String, _ number: Int, _ text: String, _ matches: [Range<Int>]) {
        self.path = path; self.number = number; self.text = text; self.matches = matches
    }

    var description: String { "\(path):\(number) \(text.debugDescription) \(matches)" }
}

nonisolated func flattenResults(_ results: [ProjectSearchFileResult]) -> [Hit] {
    results.flatMap { r in r.lines.map { Hit(r.file.relativePath, $0.number, $0.text, $0.matches) } }
}

nonisolated enum SearchOracle {
    /// The lines of a text, without their breaks. A text with no break is one line; a trailing break ends an empty one.
    static func lines(_ text: String) -> [String] {
        let units = Array(text.utf16)
        var out: [String] = []
        var current: [UInt16] = []
        var i = 0
        while i < units.count {
            let u = units[i]
            if u == 10 {
                out.append(String(decoding: current, as: UTF16.self)); current = []
            } else if u == 13 {
                out.append(String(decoding: current, as: UTF16.self)); current = []
                if i + 1 < units.count && units[i + 1] == 10 { i += 1 }
            } else {
                current.append(u)
            }
            i += 1
        }
        out.append(String(decoding: current, as: UTF16.self))
        return out
    }

    static func isSurrogate(_ u: UInt16) -> Bool { (0xD800...0xDFFF).contains(u) }

    /// Case folding for the oracle's alphabets: one UTF-16 unit to one unit.
    static func fold(_ u: UInt16, matchCase: Bool) -> UInt16 {
        if matchCase || isSurrogate(u) { return u }
        guard let s = Unicode.Scalar(UInt32(u)) else { return u }
        let lowered = String(Character(s)).lowercased().utf16
        return lowered.count == 1 ? lowered.first! : u
    }

    static func isWordScalar(_ s: Unicode.Scalar) -> Bool {
        if s == "_" { return true }
        switch s.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
             .decimalNumber, .letterNumber, .otherNumber: return true
        default: return false
        }
    }

    /// Whether the character starting at unit `i` is a word character.
    static func wordStarts(_ units: [UInt16], at i: Int) -> Bool {
        guard i >= 0, i < units.count else { return false }
        let u = units[i]
        if (0xD800...0xDBFF).contains(u), i + 1 < units.count, (0xDC00...0xDFFF).contains(units[i + 1]) {
            let v = 0x10000 + ((UInt32(u) - 0xD800) << 10) + (UInt32(units[i + 1]) - 0xDC00)
            return Unicode.Scalar(v).map(isWordScalar) ?? false
        }
        if isSurrogate(u) { return false }
        return Unicode.Scalar(UInt32(u)).map(isWordScalar) ?? false
    }

    /// Whether the character ending just before unit `i` is a word character.
    static func wordEnds(_ units: [UInt16], before i: Int) -> Bool {
        guard i >= 1, i <= units.count else { return false }
        let u = units[i - 1]
        if (0xDC00...0xDFFF).contains(u), i >= 2, (0xD800...0xDBFF).contains(units[i - 2]) {
            return wordStarts(units, at: i - 2)
        }
        return wordStarts(units, at: i - 1)
    }

    /// Whether the mode holds around `range` of a line: no word character just before it (Starts With), just after it
    /// (Ends With), or on either side (Whole Word). Contains always holds (8.3).
    static func modeHolds(_ mode: ProjectSearchMode, _ units: [UInt16], _ range: Range<Int>) -> Bool {
        let before = wordEnds(units, before: range.lowerBound)
        let after = wordStarts(units, at: range.upperBound)
        switch mode {
        case .contains: return true
        case .startsWith: return !before
        case .endsWith: return !after
        case .wholeWord: return !before && !after
        }
    }

    /// Literal matches in one line. Each start is tried from the left: the query's text must be there and the mode must
    /// hold around it, or the search goes on from the next unit (8.3); after a match it goes on from the match's end,
    /// so matches don't overlap (8.5).
    static func literalMatches(_ line: String, query: String, matchCase: Bool, mode: ProjectSearchMode) -> [Range<Int>] {
        let units = Array(line.utf16)
        let q = query.utf16.map { fold($0, matchCase: matchCase) }
        guard !q.isEmpty else { return [] }
        let folded = units.map { fold($0, matchCase: matchCase) }
        var out: [Range<Int>] = []
        var i = 0
        while i + q.count <= folded.count {
            let r = i..<(i + q.count)
            if Array(folded[r]) == q, modeHolds(mode, units, r) {
                out.append(r)
                i = r.upperBound
            } else {
                i += 1
            }
        }
        return out
    }

    /// The pattern searched for: the query with the mode around the whole of it, as a lookbehind and a lookahead for
    /// `word`, a class of word characters (8.3). Contains adds nothing.
    static func pattern(_ query: String, mode: ProjectSearchMode, word: String) -> String {
        switch mode {
        case .contains: query
        case .startsWith: "(?<!\(word))(?:\(query))"
        case .endsWith: "(?:\(query))(?!\(word))"
        case .wholeWord: "(?<!\(word))(?:\(query))(?!\(word))"
        }
    }

    /// `_` and the line's own word characters (by `isWordScalar`), as a class Match Case doesn't touch. A lookbehind or a
    /// lookahead only ever looks at the line's characters, so on that line this is the class of word characters.
    static func wordClass(of line: String) -> String {
        var seen = Set<UInt32>()
        var out = "(?-i:[_"
        for s in line.unicodeScalars where isWordScalar(s) && seen.insert(s.value).inserted {
            out += "\\x{" + String(s.value, radix: 16) + "}"
        }
        return out + "])"
    }

    /// Regular-expression matches in one line: `NSRegularExpression` on the line alone, with the mode around the query,
    /// empty matches dropped (8.3, 8.4, 8.5). nil when the pattern doesn't compile.
    static func regexMatches(_ line: String, query: String, matchCase: Bool, mode: ProjectSearchMode) -> [Range<Int>]? {
        let options: NSRegularExpression.Options = matchCase ? [] : [.caseInsensitive]
        guard let regex = try? NSRegularExpression(pattern: pattern(query, mode: mode, word: wordClass(of: line)), options: options) else {
            return nil
        }
        let found = regex.matches(in: line, options: [], range: NSRange(location: 0, length: line.utf16.count))
        return found.compactMap { m in m.range.length > 0 ? m.range.location..<(m.range.location + m.range.length) : nil }
    }

    /// Whether `pattern` is a valid ICU regular expression.
    static func isValidPattern(_ pattern: String) -> Bool {
        (try? NSRegularExpression(pattern: pattern, options: [])) != nil
    }

    /// Whether a search for the query gives results rather than `.invalidPattern`: an empty query always does (8.6), and
    /// a regular expression must be valid on its own and with the mode around it (8.4).
    static func isValidQuery(_ q: ProjectSearchQuery) -> Bool {
        guard q.usesRegularExpression, !q.text.isEmpty else { return true }
        return isValidPattern(q.text) && isValidPattern(pattern(q.text, mode: q.mode, word: wordClass(of: "")))
    }

    /// The hits for files given as (path, text) in order; nil when the query is invalid (8.4).
    static func search(_ query: ProjectSearchQuery, files: [(path: String, text: String)]) -> [Hit]? {
        guard !query.text.isEmpty else { return [] }
        guard isValidQuery(query) else { return nil }
        var out: [Hit] = []
        for file in files {
            for (index, line) in lines(file.text).enumerated() {
                let matches: [Range<Int>]
                if query.usesRegularExpression {
                    guard let found = regexMatches(line, query: query.text, matchCase: query.matchCase, mode: query.mode) else { return nil }
                    matches = found
                } else {
                    matches = literalMatches(line, query: query.text, matchCase: query.matchCase, mode: query.mode)
                }
                if !matches.isEmpty { out.append(Hit(file.path, index + 1, line, matches)) }
            }
        }
        return out
    }
}

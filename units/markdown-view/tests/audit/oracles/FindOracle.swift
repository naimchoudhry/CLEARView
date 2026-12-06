import Foundation
import MarkdownViewContract

/// A slow reference for markdown-view#6.3–#6.5, written from the clauses alone. It works on the searched text (6.2)
/// as UTF-16 offsets, the way JavaScript counts. Matches are found from the start without overlapping, and the mode
/// is part of the search (6.4): it looks just before and just after each candidate, as a lookbehind and a lookahead
/// around the whole query do, so where a candidate fails the mode the search goes on and can still find a later or
/// shorter match. Case folding is simple per-unit folding, valid for the BMP letters the generators use. The
/// regular-expression reference is `NSRegularExpression`; generators only use syntax on which it and JavaScript's
/// `u`/`m` flags agree, with greedy quantifiers only, so that skipping empty matches can't hide a non-empty one.
nonisolated enum FindOracle {
    struct Match: Equatable { let start: Int; let end: Int }

    /// A word character: a letter or a number of any script, or `_` (markdown-view, Requirement 6).
    static func isWord(_ scalar: Unicode.Scalar) -> Bool {
        if scalar == "_" { return true }
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
             .decimalNumber, .letterNumber, .otherNumber: return true
        default: return false
        }
    }

    /// The character the UTF-16 units encode; a lone surrogate reads as U+FFFD, which isn't a word character.
    static func character(_ units: ArraySlice<UInt16>) -> Unicode.Scalar? {
        String(decoding: units, as: UTF16.self).unicodeScalars.first
    }

    /// Whether the character that ends just before UTF-16 offset `i` is a word character (a surrogate pair counts
    /// as the one character it encodes).
    static func wordBefore(_ t: [UInt16], _ i: Int) -> Bool {
        guard i > 0 else { return false }
        let pair = i > 1 && UTF16.isTrailSurrogate(t[i - 1]) && UTF16.isLeadSurrogate(t[i - 2])
        return character(t[(pair ? i - 2 : i - 1)..<i]).map(isWord) ?? false
    }

    /// Whether the character that starts at UTF-16 offset `i` is a word character.
    static func wordAt(_ t: [UInt16], _ i: Int) -> Bool {
        guard i < t.count else { return false }
        let pair = i + 1 < t.count && UTF16.isLeadSurrogate(t[i]) && UTF16.isTrailSurrogate(t[i + 1])
        return character(t[i..<(pair ? i + 2 : i + 1)]).map(isWord) ?? false
    }

    /// 6.4: whether `mode` allows a match from `start` to `end`.
    static func allows(_ t: [UInt16], start: Int, end: Int, mode: MarkdownFindMode) -> Bool {
        switch mode {
        case .contains: return true
        case .startsWith: return !wordBefore(t, start)
        case .endsWith: return !wordAt(t, end)
        case .wholeWord: return !wordBefore(t, start) && !wordAt(t, end)
        }
    }

    static func fold(_ unit: UInt16) -> UInt16 {
        guard let scalar = Unicode.Scalar(unit) else { return unit }
        let lower = String(Character(scalar)).lowercased().utf16
        return lower.count == 1 ? lower.first! : unit
    }

    /// Matches of a literal query (6.3) in `mode` (6.4): at each offset from the start, the query must be there and
    /// the mode must allow it; a match moves the search past its end, a miss to the next offset.
    static func literal(_ text: String, query: String, matchCase: Bool, mode: MarkdownFindMode) -> [Match] {
        let t = Array(text.utf16), q = Array(query.utf16)
        guard !q.isEmpty else { return [] }
        let same: (UInt16, UInt16) -> Bool = matchCase ? { $0 == $1 } : { fold($0) == fold($1) }
        var found: [Match] = []
        var i = 0
        while i + q.count <= t.count {
            if (0..<q.count).allSatisfy({ same(t[i + $0], q[$0]) }) && allows(t, start: i, end: i + q.count, mode: mode) {
                found.append(Match(start: i, end: i + q.count))
                i += q.count
            } else {
                i += 1
            }
        }
        return found
    }

    /// The pattern of `mode` around a whole regular expression (6.4): a lookbehind and a lookahead for a word
    /// character, which ICU reads as JavaScript's `u` flag reads `[\p{L}\p{N}_]`.
    static func wrapped(_ pattern: String, mode: MarkdownFindMode) -> String {
        let before = "(?<![\\p{L}\\p{N}_])", after = "(?![\\p{L}\\p{N}_])"
        switch mode {
        case .contains: return "(?:\(pattern))"
        case .startsWith: return before + "(?:\(pattern))"
        case .endsWith: return "(?:\(pattern))" + after
        case .wholeWord: return before + "(?:\(pattern))" + after
        }
    }

    /// Matches of a regular expression with multi-line anchors (6.5) in `mode` (6.4), never empty; nil when the
    /// reference engine rejects the pattern on its own.
    static func regex(_ text: String, pattern: String, matchCase: Bool, mode: MarkdownFindMode) -> [Match]? {
        var options: NSRegularExpression.Options = [.anchorsMatchLines]
        if !matchCase { options.insert(.caseInsensitive) }
        guard (try? NSRegularExpression(pattern: pattern, options: options)) != nil,
              let expression = try? NSRegularExpression(pattern: wrapped(pattern, mode: mode), options: options) else { return nil }
        let length = (text as NSString).length
        return expression.matches(in: text, range: NSRange(location: 0, length: length))
            .filter { $0.range.length > 0 }
            .map { Match(start: $0.range.location, end: $0.range.location + $0.range.length) }
    }

    /// 6.1: the first match starting at or after the start of the selection; the first match when there is no
    /// selection or no match after it; nil when there is no match.
    static func currentIndex(_ matches: [Match], selectionStart: Int?) -> Int? {
        guard !matches.isEmpty else { return nil }
        guard let offset = selectionStart else { return 0 }
        return matches.firstIndex { $0.start >= offset } ?? 0
    }
}

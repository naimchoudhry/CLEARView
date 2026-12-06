import Foundation
import HelpContract

/// help#3.2, written from the clause alone: trim the tab and every Unicode space separator (general category Zs, not
/// line breaks) at both ends; an empty result lists everything; otherwise keep the sections whose title or Markdown
/// contains the trimmed text, in order, dropping chapters left without sections. The clause defines "contains,
/// ignoring case" as Foundation's `.caseInsensitive` search, `String.range(of:options:)` with no locale, so the oracle
/// calls exactly that: full case folding ("ss" finds "ß"), accents count, the same in every locale.
enum GuideSearchOracle {
    static func isTrimmable(_ scalar: Unicode.Scalar) -> Bool {
        scalar == "\t" || scalar.properties.generalCategory == .spaceSeparator
    }

    static func trimmed(_ text: String) -> String {
        var scalars = Array(text.unicodeScalars)
        while let last = scalars.last, isTrimmable(last) { scalars.removeLast() }
        var start = 0
        while start < scalars.count, isTrimmable(scalars[start]) { start += 1 }
        return String(String.UnicodeScalarView(scalars[start...]))
    }

    static func contains(_ haystack: String, _ needle: String) -> Bool {
        haystack.range(of: needle, options: .caseInsensitive) != nil
    }

    static func filter(_ chapters: [GuideChapter], query: String) -> [GuideChapter] {
        let needle = trimmed(query)
        if needle.isEmpty { return chapters }
        var result: [GuideChapter] = []
        for chapter in chapters {
            let kept = chapter.sections.filter { contains($0.title, needle) || contains($0.markdown, needle) }
            if !kept.isEmpty { result.append(GuideChapter(id: chapter.id, title: chapter.title, sections: kept)) }
        }
        return result
    }
}

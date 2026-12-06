// clear-implements: project-files#8.1
// clear-implements: project-files#8.2
// clear-implements: project-files#8.3
// clear-implements: project-files#8.4
// clear-implements: project-files#8.5
// clear-implements: project-files#8.6
// clear-implements: project-files#8.7
// clear-implements: project-files#8.8
// clear-implements: project-files#8.9
import Foundation
import ProjectFilesContract

/// Searches files' text line by line, reading each file as the reader does. Searching runs off the main actor.
nonisolated struct ProjectSearcher: ProjectSearching {
    func search(_ query: ProjectSearchQuery, in files: [ProjectFile]) async throws(ProjectSearchError)
        -> [ProjectSearchFileResult]
    {
        try await Self.searchOffTheMainActor(query, in: files)
    }

    @concurrent private static func searchOffTheMainActor(_ query: ProjectSearchQuery, in files: [ProjectFile])
        async throws(ProjectSearchError) -> [ProjectSearchFileResult]
    {
        guard !query.text.isEmpty else { return [] }
        guard !Task.isCancelled else { throw .cancelled }
        let pattern = try SearchPattern(query)
        var results: [ProjectSearchFileResult] = []
        for file in files {
            guard !Task.isCancelled else { throw .cancelled }
            // A file that can't be read is left out; the others are still searched.
            guard let data = try? Data(contentsOf: file.url) else { continue }
            let lines = try pattern.matchingLines(in: FileText.decode(data))
            if !lines.isEmpty {
                results.append(ProjectSearchFileResult(file: file, lines: lines))
            }
        }
        return results
    }
}

/// A query made into one regular expression: the text as written, or as an ICU regular expression, with the mode's
/// word-boundary checks around the whole of it.
nonisolated struct SearchPattern {
    /// A letter or a number, of any script, or `_`. Matched with case, as ignoring it would let in marks that fold to
    /// letters, such as U+0345, which folds to "ι".
    private static let wordCharacter = #"(?-i:[\p{L}\p{N}_])"#

    private let expression: NSRegularExpression

    init(_ query: ProjectSearchQuery) throws(ProjectSearchError) {
        let options: NSRegularExpression.Options = query.matchCase ? [] : [.caseInsensitive]
        var pattern = query.usesRegularExpression ? query.text : NSRegularExpression.escapedPattern(for: query.text)
        // The query has to be valid on its own: the mode's brackets could otherwise close a stray one, as in ")(".
        guard (try? NSRegularExpression(pattern: pattern, options: options)) != nil else { throw .invalidPattern }
        if query.mode == .startsWith || query.mode == .wholeWord {
            pattern = "(?<!\(Self.wordCharacter))(?:\(pattern))"
        }
        if query.mode == .endsWith || query.mode == .wholeWord {
            pattern = "(?:\(pattern))(?!\(Self.wordCharacter))"
        }
        do {
            expression = try NSRegularExpression(pattern: pattern, options: options)
        } catch {
            throw .invalidPattern
        }
    }

    /// The lines holding a match, numbered from 1. Lines end at `\n`, `\r\n` or `\r`, which aren't part of them.
    func matchingLines(in text: String) throws(ProjectSearchError) -> [ProjectSearchLine] {
        var lines: [ProjectSearchLine] = []
        let split = text.split(omittingEmptySubsequences: false) { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }
        for (index, line) in split.enumerated() {
            if index.isMultiple(of: 256), Task.isCancelled { throw .cancelled }
            let lineText = String(line)
            let matches = self.matches(in: lineText)
            if !matches.isEmpty {
                lines.append(ProjectSearchLine(number: index + 1, text: lineText, matches: matches))
            }
        }
        return lines
    }

    /// Each non-empty match, in order and without overlap, as UTF-16 offsets into `line`.
    func matches(in line: String) -> [Range<Int>] {
        let whole = NSRange(location: 0, length: line.utf16.count)
        return expression.matches(in: line, range: whole).compactMap { match in
            match.range.length > 0 ? match.range.location ..< match.range.location + match.range.length : nil
        }
    }
}

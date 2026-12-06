import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

// Helpers for the evidence of project-files Requirement 8 (searching files). Only this spec needs them.

func searchResult(_ query: ProjectSearchQuery, _ files: [ProjectFile]) async -> Result<[ProjectSearchFileResult], ProjectSearchError> {
    let searcher = ProjectFilesUnit.makeSearcher()
    do throws(ProjectSearchError) {
        return .success(try await searcher.search(query, in: files))
    } catch {
        return .failure(error)
    }
}

/// Searches in a task of its own; nil when it gave no answer within `seconds`.
func searchBounded(_ query: ProjectSearchQuery, _ files: [ProjectFile], seconds: Double = 10) async -> Result<[ProjectSearchFileResult], ProjectSearchError>? {
    let box = Handoff<Result<[ProjectSearchFileResult], ProjectSearchError>>()
    let task = Task.detached { box.put(await searchResult(query, files)) }
    await waitFor(seconds) { box.value != nil }
    if box.value == nil { task.cancel() }
    return box.value
}

/// Polls every 1 ms until the condition holds or `seconds` pass.
func waitFor(_ seconds: Double, until condition: () -> Bool) async {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: .milliseconds(Int(seconds * 1000)))
    while clock.now < deadline, !condition() { try? await Task.sleep(for: .milliseconds(1)) }
}

/// Writes the files (name, text) into the sandbox and lists them as the scanner would.
func writeFiles(_ sandbox: Sandbox, _ items: [(String, String)]) throws -> [ProjectFile] {
    try items.map { name, text in
        try sandbox.writeFile(name, text)
        return ProjectFile(name: (name as NSString).lastPathComponent, relativePath: name, url: sandbox.url(name))
    }
}

func projectFile(_ sandbox: Sandbox, _ name: String) -> ProjectFile {
    ProjectFile(name: (name as NSString).lastPathComponent, relativePath: name, url: sandbox.url(name))
}

func query(_ text: String, matchCase: Bool = false, regex: Bool = false, mode: ProjectSearchMode = .contains) -> ProjectSearchQuery {
    ProjectSearchQuery(text: text, matchCase: matchCase, usesRegularExpression: regex, mode: mode)
}

/// Writes `files`, searches with `q` and compares the flattened results with `expected`.
func expectHits(_ clause: String, _ q: ProjectSearchQuery, files: [(String, String)], expected: [Hit],
                sourceLocation: SourceLocation = #_sourceLocation) async throws {
    let sandbox = try Sandbox()
    defer { sandbox.cleanup() }
    let listed = try writeFiles(sandbox, files)
    let answer = try #require(await searchBounded(q, listed), "clause \(clause): the search gave no answer within 10 s", sourceLocation: sourceLocation)
    let value = try #require(answer.success, "clause \(clause): expected results, got \(answer)", sourceLocation: sourceLocation)
    let actual = flattenResults(value)
    #expect(actual == expected, "clause \(clause): query \(q), expected \(expected), got \(actual)", sourceLocation: sourceLocation)
}

// MARK: generators

nonisolated enum SearchGen {
    /// Pieces of generated text: letters in both cases, digits, `_`, punctuation, regex metacharacters, accents, a
    /// non-Latin letter, an emoji (two UTF-16 units) and all three line breaks.
    static let textPieces = ["a", "b", "c", "t", "A", "B", "T", "cat", "Cat", "x", "1", "2", "_", " ", " ", "-", ".", "é", "É", "日",
                             "😀", "(", "*", "[", "$", "\\", "\n", "\r\n", "\r", "a", "b", "a", "t"]
    static let queryPieces = ["a", "b", "c", "t", "A", "T", "x", "1", "_", " ", "-", "é", "É", ".", "*", "(", "[", "$", "^", "+", "\\", "|", "?", "ca", "at"]
    /// Valid ICU patterns, used in every mode. None can match nothing where it could match something at the same place,
    /// so 8.5 leaves one answer. With `t.`, `\w\w`, `a\w?`, `x-?`, `ab|abc`, `a|ab`, `\w{2,3}` and `a.a`, the first match
    /// at a place often fails a mode where a later, shorter or other one doesn't, so the search has to go on (8.3);
    /// `(a)\1` keeps its own group inside the mode.
    static let patterns = ["a+", "[ab]\\d*", "x*", "\\w+", "é|a", "^a", "b$", "a|b", "(?i)a", "\\d", "a*b?", "(?=a)a", "[^ ]+", "\\bcat",
                           "\\s+", "(?=a)", "^", "[Aa]t", "cat", "t.", "ab*", "\\w\\w", "a\\w?", "x-?", "ab|abc", "a|ab", "\\w{2,3}",
                           "(a)\\1", "a.a"]

    /// Literals whose first and last characters are the same, so they can run on into themselves (`aba`, `ababa`).
    static let overlappingLiterals = ["aa", "aaa", "aba", "a a", "a-a", "a_a", "Aa", "aAa", "tat", "a1a"]
    /// Patterns whose first match at a place often fails a mode where a later, shorter or other one doesn't (8.3).
    static let backtrackingPatterns = ["aa", "a.", "\\w\\w", "a\\w?", "a-?", "ab|aba", "a|ab", "\\w{2,3}", "(a)\\1", "a.a", "[ab]{2}"]
    /// Dense text for `backtrackingPatterns`: short runs of word characters between non-word ones.
    static let densePieces = ["a", "a", "a", "a", "A", "b", " ", "-", "_"]

    /// Text made of the query, the query run on into itself, and word and non-word characters, so the first place the
    /// query is found often fails a mode and the search has to go on to a later one (8.3).
    static func runOnText(_ g: inout SplitMix64, _ query: String) -> String {
        let runOn = query + String(query.dropFirst())
        return text(&g, pieces: [query, runOn, runOn, String(query.prefix(1)), " ", "-", "b", "_", "\n"], maxPieces: 10)
    }

    static func text(_ g: inout SplitMix64, pieces: [String] = textPieces, maxPieces: Int = 14) -> String {
        (0..<g.int(0...maxPieces)).map { _ in g.pick(pieces) }.joined()
    }

    static func literal(_ g: inout SplitMix64) -> String {
        (0..<g.int(1...3)).map { _ in g.pick(queryPieces) }.joined()
    }
}

/// Runs `count` generated searches against the oracle; returns the mismatches (empty when all agree). A query's text is
/// picked from `queries` when given, else made from `SearchGen.queryPieces` (literal) or picked from `SearchGen.patterns`;
/// each file's text is made by `makeText` from the query's text when given, else from `SearchGen.textPieces`.
func propertyMismatches(seed: UInt64, count: Int = 150, regex: Bool, modes: [ProjectSearchMode], matchCases: [Bool],
                        queries: [String]? = nil, makeText: ((inout SplitMix64, String) -> String)? = nil) async throws -> [String] {
    var g = SplitMix64(seed: seed)
    let sandbox = try Sandbox()
    defer { sandbox.cleanup() }
    var failures: [String] = []
    for iteration in 0..<count {
        let mode = g.pick(modes)
        let matchCase = g.pick(matchCases)
        let text: String
        if let queries { text = g.pick(queries) } else if regex { text = g.pick(SearchGen.patterns) } else { text = SearchGen.literal(&g) }
        let q = ProjectSearchQuery(text: text, matchCase: matchCase, usesRegularExpression: regex, mode: mode)
        let texts = (0..<g.int(1...4)).map { i -> (name: String, text: String) in
            if let makeText { return (name: "f\(i).md", text: makeText(&g, text)) }
            return (name: "f\(i).md", text: SearchGen.text(&g))
        }
        let listed = try writeFiles(sandbox, texts.map { ($0.name, $0.text) })
        guard let expected = SearchOracle.search(q, files: texts.map { ($0.name, $0.text) }) else {
            failures.append("instrument fault: iteration \(iteration): the oracle finds the generated query \(q) invalid"); continue
        }
        guard let answer = await searchBounded(q, listed) else {
            failures.append("iteration \(iteration): no answer within 10 s for \(q)"); continue
        }
        guard let value = answer.success else {
            failures.append("iteration \(iteration): \(q) gave \(answer)"); continue
        }
        let actual = flattenResults(value)
        if actual != expected {
            failures.append("iteration \(iteration): query \(q), files \(texts.map { $0.text.debugDescription }), expected \(expected), got \(actual)")
        }
    }
    return failures
}

/// Checks what every result must satisfy whatever the input (8.1, 8.2, 8.3, 8.5), against the texts as the reader
/// gave them (nil: unreadable). Returns the violations.
func invariantViolations(_ results: [ProjectSearchFileResult], files: [ProjectFile], texts: [String?], query q: ProjectSearchQuery) -> [String] {
    var out: [String] = []
    var last = -1
    for result in results {
        guard let index = files.firstIndex(of: result.file) else { out.append("8.1: result for a file not given: \(result.file.relativePath)"); continue }
        if index <= last { out.append("8.1: file \(result.file.relativePath) out of order or repeated") }
        last = index
        guard let text = texts[index] else { out.append("8.7: unreadable file \(result.file.relativePath) in the results"); continue }
        if result.lines.isEmpty { out.append("8.1: file \(result.file.relativePath) listed without lines") }
        let lines = SearchOracle.lines(text)
        var lastNumber = 0
        for line in result.lines {
            if line.number <= lastNumber { out.append("8.1: line \(line.number) out of order") }
            lastNumber = line.number
            guard line.number >= 1, line.number <= lines.count else { out.append("8.1: line number \(line.number) out of range 1...\(lines.count)"); continue }
            if line.text != lines[line.number - 1] { out.append("8.1: line \(line.number) text \(line.text.debugDescription), expected \(lines[line.number - 1].debugDescription)") }
            if line.matches.isEmpty { out.append("8.1: line \(line.number) listed without matches") }
            let units = Array(line.text.utf16)
            var end = 0
            for m in line.matches {
                if m.isEmpty { out.append("8.5: empty match \(m) in line \(line.number)") }
                if m.lowerBound < end { out.append("8.5: match \(m) overlaps or is out of order in line \(line.number)") }
                end = max(end, m.upperBound)
                if m.lowerBound < 0 || m.upperBound > units.count { out.append("8.1: match \(m) outside 0..<\(units.count)"); continue }
                if !SearchOracle.modeHolds(q.mode, units, m) { out.append("8.3: match \(m) in \(line.text.debugDescription) breaks mode \(q.mode)") }
                if !q.usesRegularExpression {
                    let slice = units[m].map { SearchOracle.fold($0, matchCase: q.matchCase) }
                    let want = q.text.utf16.map { SearchOracle.fold($0, matchCase: q.matchCase) }
                    if slice != want { out.append("8.2: match \(m) in \(line.text.debugDescription) is not the query \(q.text.debugDescription)") }
                }
            }
        }
    }
    return out
}

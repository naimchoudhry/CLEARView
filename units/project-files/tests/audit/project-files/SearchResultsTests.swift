import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#8.1: what a search returns", .timeLimit(.minutes(1)))
struct SearchResultsTests {

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: example, a.md and b.md searched for cat")
    func example81a() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let listed = try writeFiles(sandbox, [("a.md", "one cat\ntwo\nthree cats"), ("b.md", "dog")])
        let answer = try #require(await searchBounded(query("cat"), listed), "clause 8.1: no answer within 10 s")
        let results = try #require(answer.success, "clause 8.1: expected results, got \(answer)")
        #expect(results.count == 1, "clause 8.1: expected one result, got \(results.count)")
        #expect(results.first?.file == listed[0], "clause 8.1: expected a.md as given, got \(String(describing: results.first?.file))")
        let expected = [Hit("a.md", 1, "one cat", [4..<7]), Hit("a.md", 3, "three cats", [6..<9])]
        #expect(flattenResults(results) == expected, "clause 8.1: expected \(expected), got \(flattenResults(results))")
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: example, CRLF and CR line breaks")
    func example81b() async throws {
        try await expectHits("8.1", query("cat"), files: [("x.md", "cat\r\ndog\rcat")],
                             expected: [Hit("x.md", 1, "cat", [0..<3]), Hit("x.md", 3, "cat", [0..<3])])
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: example, b.md then a.md keep the given order")
    func example81c() async throws {
        try await expectHits("8.1", query("cat"), files: [("b.md", "cat"), ("a.md", "cat")],
                             expected: [Hit("b.md", 1, "cat", [0..<3]), Hit("a.md", 1, "cat", [0..<3])])
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: example, cat cat cat")
    func example81d() async throws {
        try await expectHits("8.1", query("cat"), files: [("a.md", "cat cat cat")],
                             expected: [Hit("a.md", 1, "cat cat cat", [0..<3, 4..<7, 8..<11])])
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: example, an emoji counts as two UTF-16 units")
    func example81e() async throws {
        try await expectHits("8.1", query("cat"), files: [("a.md", "😀 cat")], expected: [Hit("a.md", 1, "😀 cat", [3..<6])])
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: Must not, a file or a line without a match is never returned, and the order is the given one")
    func mustNotReturnNonMatching() async throws {
        try await expectHits("8.1", query("cat"),
                             files: [("z.md", "cat"), ("m.md", "dog\nbird"), ("a.md", "x\ncat\ny"), ("k.md", ""), ("c.md", "Cat")],
                             expected: [Hit("z.md", 1, "cat", [0..<3]), Hit("a.md", 2, "cat", [0..<3]), Hit("c.md", 1, "Cat", [0..<3])])
        try await expectHits("8.1", query("cat"), files: [("a.md", "dog"), ("b.md", "")], expected: [])
        try await expectHits("8.1", query("cat"), files: [], expected: [])
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: line numbers count every line, a line break is not part of the text, and only \\n, \\r\\n and \\r break")
    func lineNumbersAndBreaks() async throws {
        // Each line that holds a match is named after its own number; the lines between are empty. `\n\n`, `\r\r`,
        // `\n\r` and `\r\r\n` are two breaks each, `\r\n` is one, and the trailing `\n` ends an empty line 13.
        try await expectHits("8.1", query("L"), files: [("a.md", "L1\n\nL3\r\n\r\nL5\r\rL7\n\rL9\r\r\nL11\nL12\n")],
                             expected: [1, 3, 5, 7, 9, 11, 12].map { Hit("a.md", $0, "L\($0)", [0..<1]) })
        // U+2028, U+0085 and form feed are not line breaks here: the line stays whole.
        try await expectHits("8.1", query("b"), files: [("a.md", "a\u{2028}b\u{85}b\u{0C}b")],
                             expected: [Hit("a.md", 1, "a\u{2028}b\u{85}b\u{0C}b", [2..<3, 4..<5, 6..<7])])
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: lines are those of the text the reader gives (no byte-order mark, invalid bytes replaced)")
    func linesAsReaderGives() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeBytes("bom.md", [0xEF, 0xBB, 0xBF] + Array("cat\nx".utf8))
        try sandbox.writeBytes("bad.md", [0x41, 0xFF, 0x42, 0x0A] + Array("cat".utf8))
        let listed = [projectFile(sandbox, "bom.md"), projectFile(sandbox, "bad.md")]
        let answer = try #require(await searchBounded(query("cat"), listed), "clause 8.1: no answer within 10 s")
        let actual = flattenResults(try #require(answer.success, "clause 8.1: expected results, got \(answer)"))
        let expected = [Hit("bom.md", 1, "cat", [0..<3]), Hit("bad.md", 2, "cat", [0..<3])]
        #expect(actual == expected, "clause 8.1: expected \(expected), got \(actual)")
        let replaced = try #require(await searchBounded(query("\u{FFFD}"), listed), "clause 8.1: no answer within 10 s")
        let hits = flattenResults(try #require(replaced.success, "clause 8.1: expected results, got \(replaced)"))
        #expect(hits == [Hit("bad.md", 1, "A\u{FFFD}B", [1..<2])], "clause 8.1: expected the replacement character found, got \(hits)")
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: property, results agree with the oracle on generated files (literal queries, all options)")
    func propertyAgainstOracle() async throws {
        let seed = AuditSeed.current()
        let failures = try await propertyMismatches(seed: seed, regex: false, modes: ProjectSearchMode.allCases, matchCases: [false, true])
        #expect(failures.isEmpty, "clause 8.1: CLEAR_SEED=\(seed), \(failures.count) mismatches, first: \(failures.prefix(3))")
    }

    // clear-clause: project-files#8.1
    @Test("project-files#8.1: property, results of regular-expression queries agree with the oracle")
    func propertyRegexAgainstOracle() async throws {
        let seed = AuditSeed.current()
        let failures = try await propertyMismatches(seed: seed, regex: true, modes: [.contains], matchCases: [false, true])
        #expect(failures.isEmpty, "clause 8.1: CLEAR_SEED=\(seed), \(failures.count) mismatches, first: \(failures.prefix(3))")
    }
}

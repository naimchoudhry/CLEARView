import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import EvidenceContract
import MarkdownViewContract

// Requirement 15: an evidence file's page (15.8), through the entry point's `evidenceFileDocument`.

private let testFile = EvidenceSample.testFile

// clear-clause: viewer-window#15.8
@Test("viewer-window#15.8: a test file's page holds its name as a heading, its path, a Uses line with a link, and its text as a Swift code block")
func evPageExample() {
    let file = EvidenceFile(path: testFile, text: "import Testing\n", uses: [EvidenceSample.oracleFile])
    let document = ViewerWindowUnit.evidenceFileDocument(file)
    #expect(document.relativePath == testFile, "clause 15.8: expected the document at \(testFile), got \(document.relativePath)")
    let expected = ["# ATests.swift", "", "`units/u/tests/audit/a/ATests.swift`", "", "Uses: [AOracle.swift](../oracles/AOracle.swift)", "",
                    "```swift", "import Testing", "```"]
    let actual = EvidenceFileDocumentOracle.lines(of: document)
    #expect(actual == expected, "clause 15.8: expected the lines \(expected), got \(actual)")
}

// clear-clause: viewer-window#15.8
@Test("viewer-window#15.8: fences are longer than any run of backticks in the text, a file using none has no Uses line, and a link's address writes spaces as %20")
func evPageFencesAndLinks() {
    let backticks = EvidenceFile(path: testFile, text: "let a = 1\n````\nlet b = 2\n", uses: [])
    let fenced = EvidenceFileDocumentOracle.lines(of: ViewerWindowUnit.evidenceFileDocument(backticks))
    let expectedFenced = ["# ATests.swift", "", "`\(testFile)`", "", "`````swift", "let a = 1", "````", "let b = 2", "`````"]
    #expect(fenced == expectedFenced, "clause 15.8: a text holding a line of four backticks: expected fences of five, \(expectedFenced), got \(fenced)")
    #expect(!fenced.contains { $0.hasPrefix("Uses:") }, "clause 15.8: a file using none: expected no Uses line, got \(fenced)")

    let spaced = EvidenceFile(path: testFile, text: "x\n", uses: ["units/u/tests/audit/oracles/A Oracle.swift"])
    let lines = EvidenceFileDocumentOracle.lines(of: ViewerWindowUnit.evidenceFileDocument(spaced))
    #expect(lines.contains("Uses: [A Oracle.swift](../oracles/A%20Oracle.swift)"), "clause 15.8: an oracle named A Oracle.swift: expected the line Uses: [A Oracle.swift](../oracles/A%20Oracle.swift), got \(lines)")
}

// clear-clause: viewer-window#15.8
@Test("viewer-window#15.8: property: any text shows whole, line for line, in fences one longer than its longest run of backticks, and each used file is linked once, in order")
func evPageProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 158)
    let pieces = ["let x = 1", "  indented", "\tTabbed", "trailing  ", "`", "``", "```", "````", "`````", "a`b``c", "#  heading", "- item", "~~~", "<b>&amp;</b>", "[l](u)", "é😀", "", "", "{ }"]
    for round in 0..<200 {
        let lineCount = Int.random(in: 1...8, using: &rng)
        var lines = (0..<lineCount).map { _ in pieces.randomElement(using: &rng)! }
        if lines.allSatisfy(\.isEmpty) { lines[0] = "x" }
        let text = lines.joined(separator: "\n") + (Bool.random(using: &rng) ? "\n" : "")
        let folders = ["oracles", "fixtures"]
        let uses = (0..<Int.random(in: 0...3, using: &rng)).map { k in
            "units/u/tests/audit/\(folders.randomElement(using: &rng)!)/\(EvidenceSample.randomWord(&rng))\(k).swift"
        }.sorted()
        let file = EvidenceFile(path: "units/u/tests/audit/\(EvidenceSample.randomWord(&rng))/\(EvidenceSample.randomWord(&rng)).swift", text: text, uses: uses)
        let document = ViewerWindowUnit.evidenceFileDocument(file)
        let actual = EvidenceFileDocumentOracle.lines(of: document)
        let note = "round \(round), text \(text.debugDescription), uses \(uses) \(seedNote(rng))"
        #expect(document.relativePath == file.path, "clause 15.8: \(note): expected the document at \(file.path), got \(document.relativePath)")
        // Heading, path, then (when it uses files) the Uses line, then the fenced text.
        let name = file.path.split(separator: "/").last!
        // 15.8 says "the file's name as a heading" and doesn't say how the page writes a name's Markdown-special characters
        // (14.2 does, for a folder's page): the heading is read as Markdown reads it, a backslash before a punctuation mark
        // dropped, and must show the name. The path's line is a code span, which escapes nothing.
        let head = Array(actual.prefix(4))
        #expect(head.count == 4 && head[0].hasPrefix("# ") && EvidenceFileDocumentOracle.shownText(String(head[0].dropFirst(2))) == String(name),
                "clause 15.8: \(note): expected a heading showing the name \(name), got \(head.first ?? "nothing")")
        #expect(Array(head.dropFirst()) == ["", "`\(file.path)`", ""], "clause 15.8: \(note): expected, after the heading, a blank line, the path in backticks and a blank line, got \(Array(head.dropFirst()))")
        let fenceLength = max(3, EvidenceFileDocumentOracle.longestBacktickRun(text) + 1)
        let fence = String(repeating: "`", count: fenceLength)
        let tail = Array(actual.dropFirst(4))
        if let usesLine = tail.first(where: { $0.hasPrefix("Uses:") }), !uses.isEmpty {
            var from = usesLine.startIndex
            for used in uses {
                let link = EvidenceFileDocumentOracle.link(to: used, from: file.path)
                if let found = usesLine.range(of: link, range: from..<usesLine.endIndex) { from = found.upperBound } else {
                    Issue.record("clause 15.8: \(note): expected the Uses line to hold \(link) in order after the earlier links, got \(usesLine)")
                }
            }
            #expect(tail.filter { $0.hasPrefix("Uses:") }.count == 1, "clause 15.8: \(note): expected one Uses line, got \(tail.filter { $0.hasPrefix("Uses:") })")
        } else {
            #expect(uses.isEmpty && !tail.contains { $0.hasPrefix("Uses:") }, "clause 15.8: \(note): expected a Uses line exactly when the file uses files, got \(tail.first ?? "nothing")")
        }
        guard let open = tail.firstIndex(of: fence + "swift") else {
            Issue.record("clause 15.8: \(note): expected an opening fence \(fence)swift, got \(actual)")
            continue
        }
        let body = Array(tail[(open + 1)...])
        let expectedBody = EvidenceFileDocumentOracle.textLines(text) + [fence]
        #expect(body == expectedBody, "clause 15.8: \(note): expected the text's lines then the closing fence, \(expectedBody), got \(body)")
    }
}

// clear-clause: viewer-window#15.8
// clear-needs: app
@Test("viewer-window#15.8: in the running app a test file's page shows the file in Swift's colours under its Uses links, read-only",
      .disabled("NOT RUN: needs app: with a test's file shown from the Evidence list, the page shows the file's name as a heading, its path, the Uses links to the oracles and fixtures it uses, then the whole file in Swift's colours as a Swift code block in a Markdown file is shown; the page can't be edited"))
func evPageInRunningApp() {}

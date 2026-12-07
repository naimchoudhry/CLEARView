import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract

// Clause 14.6, its front matter rule: `fileSummary` passes over front matter as Markdown Studio's converter reads it.

private func summary(_ text: String) -> String { ViewerWindowUnit.fileSummary(text) }

private func check(_ cases: [(String, String)], _ what: String = "") {
    for (text, expected) in cases {
        let actual = summary(text)
        #expect(actual == expected, "clause 14.6: \(what)\(text.debugDescription.prefix(120)): expected \(expected.debugDescription), got \(actual.debugDescription)")
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: spaces or tabs after the opening --- and a closing ... still make front matter, which is passed over")
func frontMatterTrailingWhiteSpace() {
    check([("--- \ntitle: X\n...\t\n\nText.", "Text.")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a space before the first --- means no front matter, so the first paragraph is the summary")
func frontMatterLeadingSpaceOpener() {
    check([(" ---\ntitle: X\n\nbody: y\n---\n\nText.", "title: X")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a line of ... with spaces before it closes nothing, so the front matter never ends")
func frontMatterIndentedDotsCloseNothing() {
    check([("---\ntitle: X\n  ...\n\nText.", "title: X ...")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: any number of spaces or tabs after a --- opener or closer, and after ..., are ignored")
func frontMatterTrailingRuns() {
    check([("---   \ntitle: X\n---   \n\nText.", "Text."), ("---\t\ntitle: X\n---\t\n\nText.", "Text."),
           ("--- \t \ntitle: X\n... \t \n\nText.", "Text.")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: front matter closed by ... is passed over, and so are blank and odd lines inside it")
func frontMatterDotsCloser() {
    check([("---\ntitle: X\n...\n\nText.", "Text."), ("---\ntitle: X\n\nauthor: Y\n# not a heading\n...\n\nText.", "Text."),
           ("---\n...\n\nText.", "Text."), ("---\n---\n\nText.", "Text.")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: front matter ends at the first closing line, and a later --- or ... line is an ordinary block")
func frontMatterEndsAtFirstCloser() {
    check([("---\na: 1\n...\n\nText one.\n\n---\n\nText two.", "Text one."), ("---\na: 1\n---\n\n---\nb: 2\n---\n\nText three.", "Text three.")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: lines inside front matter that merely look like closers (indented, or with text after them) do not close it")
func frontMatterLookalikeCloserInside() {
    check([("---\ntitle: X\n  ...\n--- x\n...x\n---\n\nText.", "Text."), ("---\ntitle: X\n\t...\n...\n\nText.", "Text.")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a closing ... or --- with text after it closes nothing, so there is no front matter")
func frontMatterNoCloser() {
    // No closer: the first --- is a thematic break (passed over) and the lines after it are the first paragraph.
    check([("---\ntitle: X\n...x\n\nText.", "title: X ...x"), ("---\ntitle: X\n... x\n\nText.", "title: X ... x"),
           ("---\ntitle: X\n--- x\n\nText.", "title: X --- x"), ("---\ntitle: X\n\nText.", "title: X")], "no closer: ")
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a first line --- with no closer after it starts no front matter, even with Text after")
func frontMatterNoCloserAtAll() {
    check([("---\ntitle: X", "title: X"), ("---\ntitle: X\n\nText.", "title: X"), ("---", ""), ("---\n", "")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: anything before the first ---, a blank line included, means no front matter")
func frontMatterNothingBefore() {
    check([("Intro.\n\n---\ntitle: X\n...\n\nText.", "Intro."), ("\n---\ntitle: X\n...\n\nText.", "title: X ..."),
           ("\n\n---\ntitle: X\n...\n\nText.", "title: X ..."), (" ---\ntitle: X\n...\n\nText.", "title: X ...")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: other white space after the --- or ... lines, such as a no-break space, form feed or em space, is not a space or tab, so no front matter")
func frontMatterOtherWhiteSpace() {
    let marks: [(String, String)] = [("no-break space", "\u{00A0}"), ("form feed", "\u{000C}"), ("vertical tab", "\u{000B}"), ("em space", "\u{2003}"), ("ideographic space", "\u{3000}")]
    for (name, mark) in marks {
        // The line with the other white space is text, which a run of white space turns into one space and the trim drops at the end.
        check([("---\(mark)\ntitle: X\n...\n\nText.", "--- title: X ..."),     // the opener is text, so it and the lines after it are the first paragraph
               ("---\ntitle: X\n...\(mark)\n\nText.", "title: X ..."),      // no closer: the --- is a thematic break
               ("---\ntitle: X\n---\(mark)\n\nText.", "title: X ---")], "\(name) after a marker line: ")
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a --- or ... closer with white space before it closes nothing")
func frontMatterLeadingWhiteSpaceCloser() {
    // "..." indented by spaces or a tab: no front matter, so the lines are the first paragraph.
    check([("---\ntitle: X\n \t...\n\nText.", "title: X ..."), ("---\ntitle: X\n\t...\n\nText.", "title: X ..."), ("---\ntitle: X\n   ...\n\nText.", "title: X ...")])
    // An indented --- after a text line underlines it as a heading (CommonMark), so it is passed over and there is no front matter.
    check([("---\ntitle: X\n  ---\n", "title: X")], "indented --- closer: ")
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: front matter with nothing after it summarizes to the first heading's text or nothing")
func frontMatterAlone() {
    check([("---\ntitle: X\n...\n", ""), ("---\ntitle: X\n---\n# Heading\n", "Heading"), ("--- \t\na: 1\n...\t", "")])
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: the oracle's front matter rule gives its own classification of a fixed set of texts")
func frontMatterOracleSelfCheck() {
    #expect(FrontMatterOracle.rest(of: "--- \ntitle: X\n...\t\n\nText.") == "\nText.", "instrument fault: oracle should find front matter in the first example")
    #expect(FrontMatterOracle.rest(of: " ---\ntitle: X\n---\n\nText.") == nil, "instrument fault: oracle should find no front matter with a space before the first ---")
    #expect(FrontMatterOracle.rest(of: "---\ntitle: X\n  ...\n\nText.") == nil, "instrument fault: oracle should find no closer in the third example")
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: property: over generated front matter variants fileSummary agrees with the 14.6 rule")
func frontMatterProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 146)
    let keys = ["title", "kind", "tier", "spec", "units", "ticket", "owner", "run"]
    let values = ["alpha", "beta 2", "gamma delta", "x-y-z", "0.3", "false", "plain words"]
    let ws = ["", " ", "\t", "  ", " \t", "\t \t"]
    let closers = ["---", "..."]
    for round in 0..<200 {
        let fields = (0..<Int.random(in: 1...5, using: &rng)).map { _ in "\(keys.randomElement(using: &rng)!): \(values.randomElement(using: &rng)!)" }
        var inside = fields
        // Blank, lookalike and odd lines inside front matter don't end it.
        for lookalike in ["", "# note", "  ...", "\t---", "...x", "--- x", "  ---"] where Bool.random(using: &rng) {
            inside.insert(lookalike, at: Int.random(in: 0...inside.count, using: &rng))
        }
        let opener = "---" + ws.randomElement(using: &rng)!
        let closer = closers.randomElement(using: &rng)! + ws.randomElement(using: &rng)!
        let body = ["Text.", "# Head\n\nText.", "\nText."].randomElement(using: &rng)!
        let withFrontMatter = ([opener] + inside + [closer]).joined(separator: "\n") + "\n\n" + body
        let kind = Int.random(in: 0..<5, using: &rng)
        let text: String, expected: String, label: String
        switch kind {
        case 0:
            text = withFrontMatter; expected = "Text."; label = "front matter"
            let rest = FrontMatterOracle.rest(of: text)
            #expect(rest != nil, "clause 14.6: round \(round): oracle found no front matter in \(text.debugDescription) \(seedNote(rng))")
        case 1:
            // No closer: the lines (no blanks) are the first paragraph under a thematic break, then a bad closer.
            let bad = ["  ...", "\t...", " ...", "   ..."].randomElement(using: &rng)!
            text = (["---" + ws.randomElement(using: &rng)!] + fields + [bad]).joined(separator: "\n") + "\n\nText."
            expected = fields.joined(separator: " ") + " ..."; label = "no closer, indented ..."
            #expect(FrontMatterOracle.rest(of: text) == nil, "clause 14.6: round \(round): oracle found front matter in \(text.debugDescription) \(seedNote(rng))")
        case 2:
            // Something before the first ---: a space, blank lines.
            let before = [" ", "  ", "   ", "\n", "\n\n", "\n \n"].randomElement(using: &rng)!
            text = before + (["---"] + fields + ["..."]).joined(separator: "\n") + "\n\nText."
            expected = fields.joined(separator: " ") + " ..."; label = "something before the first ---"
            #expect(FrontMatterOracle.rest(of: text) == nil, "clause 14.6: round \(round): oracle found front matter in \(text.debugDescription) \(seedNote(rng))")
        case 3:
            // Text after the closer's marker closes nothing.
            let bad = ["...x", "... x", "...,", "--- x"].randomElement(using: &rng)!
            text = (["---"] + fields + [bad]).joined(separator: "\n") + "\n\nText."
            expected = fields.joined(separator: " ") + " " + bad; label = "text after the closer"
            #expect(FrontMatterOracle.rest(of: text) == nil, "clause 14.6: round \(round): oracle found front matter in \(text.debugDescription) \(seedNote(rng))")
        default:
            // Front matter again after the first block: only the first is passed over.
            text = withFrontMatter.replacingOccurrences(of: "Text.", with: "Text one.") + "\n\n---\nb: 2\n---\n\nText two."
            expected = "Text one."; label = "a second block"
        }
        let actual = summary(text)
        #expect(actual == expected, "clause 14.6: round \(round), \(label), text \(text.debugDescription): expected \(expected.debugDescription), got \(actual.debugDescription) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: fuzz: random front matter lookalikes never crash the summary and give one trimmed line")
func frontMatterFuzz() {
    var rng = SplitMix64.fromEnvironment(offset: 1460)
    let pieces = ["---", "...", "--- ", "---\t", " ---", "\t...", "\u{00A0}", "\u{000C}", "\n", "\n", "\r\n", "title: X", ": ", "#", "a", "Text.", " ", "\t", "..", "-- -", "```", "<!--"]
    for round in 0..<300 {
        let text = (0..<Int.random(in: 0...40, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        let actual = summary(text)
        #expect(!actual.contains("\n"), "clause 14.6: round \(round), text \(text.debugDescription): expected one line, got \(actual.debugDescription) \(seedNote(rng))")
        #expect(actual == actual.trimmingCharacters(in: .whitespacesAndNewlines), "clause 14.6: round \(round), text \(text.debugDescription): expected a trimmed summary, got \(actual.debugDescription) \(seedNote(rng))")
    }
}

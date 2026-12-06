import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract

// Clause 14.3: `fileSummary` of a file's text.

private func summary(_ text: String) -> String { ViewerWindowUnit.fileSummary(text) }

private func check(_ cases: [(String, String)], _ what: String = "") {
    for (text, expected) in cases {
        let actual = summary(text)
        #expect(actual == expected, "clause 14.3: \(what)\(text.debugDescription.prefix(120)): expected \(expected.debugDescription), got \(actual.debugDescription)")
    }
}

private let tail = String(repeating: "z", count: 190)

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: front matter and the title are passed over, and the first paragraph's sentences are the summary")
func summaryFrontMatter() {
    check([("---\ntitle: X\n---\n\n# Title\n\nFirst sentence here. Second one.\n", "First sentence here. Second one.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a heading alone gives its text, code alone and an empty text give nothing")
func summaryHeadingOnly() {
    check([("# Only a heading\n", "Only a heading"), ("```\ncode only\n```\n", ""), ("", "")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: an HTML block gives its text without tags, a code element as a code span, and character references read")
func summaryHTML() {
    let text = "<p align=\"center\"><img src=\"logo.png\"></p>\n\n<h1 align=\"center\">Proj</h1>\n\n<p align=\"center\">A tool that does <code>x</code> &amp; y.</p>\n"
    check([(text, "A tool that does `x` & y.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a paragraph of badge images and links gives way to the text after it")
func summaryBadges() {
    check([("[![Build](b.svg)](https://x) [![L](l.svg)](https://y)\n\nReal text.", "Real text.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: links and emphasis become the text they show")
func summaryEmphasis() {
    check([("Emphasis *here* and **there** and [a link](x.md).", "Emphasis here and there and a link.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: an autolink in a paragraph keeps its address")
func summaryAutolink() {
    check([("See <https://example.com/x> now.", "See https://example.com/x now."),
           ("<https://example.com/x> first.", "https://example.com/x first.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: the last . of e.g. or i.e. ends no sentence, nor does a . before a lowercase word")
func summaryNoSentenceEnd() {
    check([("Read the guide, e.g. `docs/a.md` first. Then go.", "Read the guide, e.g. `docs/a.md` first. Then go."),
           ("Ends here. and continues.", "Ends here. and continues.")])
    // Where the limit makes a wrong sentence end show: the first sentence is longer than 200 and is cut.
    check([("Read e.g. Alpha \(tail)", "Read e.g. Alpha…"), ("Read i.e. Alpha \(tail)", "Read i.e. Alpha…"),
           ("Ends here. and \(tail)", "Ends here. and…")], "long: ")
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a block quote less a GitHub alert's marker line, and a list's first item")
func summaryQuoteAndList() {
    check([("> [!NOTE]\n> Useful information.", "Useful information."), ("- First item text\n- Second\n", "First item text"),
           ("> Quote text here.", "Quote text here."), ("> [!WARNING]\n> Be careful.", "Be careful."),
           ("* Star item\n* Second", "Star item"), ("1. One\n2. Two", "One")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: tables, code blocks and a setext heading are passed over")
func summaryTablesAndCode() {
    check([("| a | b |\n|---|---|\n| 1 | 2 |\n\nAfter the table.", "After the table."), ("```\ncode\n```\n\nText after code.", "Text after code."),
           ("Title\n=====\n\nBody text.", "Body text.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: front matter closed by ..., HTML comments, thematic breaks, reference definitions and indented or tilde code are passed over")
func summarySkippedBlocks() {
    check([("---\ntitle: X\n...\nBody here.", "Body here."), ("# H\n\n<!-- hidden -->\n\nText one.", "Text one."),
           ("# H\n\n***\n\nText two.", "Text two."), ("[ref]: https://x.com \"T\"\n\nText three.", "Text three."),
           ("    indented code\n\nText four.", "Text four."), ("~~~\nfenced\n~~~\n\nText five.", "Text five.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: an HTML block's text is read without its tags")
func summaryHTMLBlockPlain() {
    check([("<div>Hello <b>there</b>.</div>", "Hello there."), ("<p>Fish &lt;and&gt; &quot;chips&quot; &#39;n&#39; &apos;x&apos;</p>", "Fish <and> \"chips\" 'n' 'x'")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: images are left out; strikethrough, inline HTML, character references and escapes become the text they show")
func summaryInline() {
    check([("Text ![alt](a.png) more.", "Text more."), ("A ~~struck~~ word.", "A struck word."), ("A <b>bold</b> word.", "A bold word."),
           ("AT&amp;T said &quot;hi&quot;.", "AT&T said \"hi\"."), ("Star \\* and under \\_ here.", "Star * and under _ here."),
           ("[`code` link](x.md) text.", "`code` link text.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: each run of white space becomes one space, and the text is trimmed")
func summaryWhiteSpace() {
    check([("One   two\nthree\t\tfour.", "One two three four."), ("   Padded text.   \n", "Padded text."),
           ("A&nbsp;&nbsp;b and c&#160;d.", "A b and c d."), ("A\u{00A0}\u{00A0}b \u{00A0} c.", "A b c."), ("\u{00A0}Padded.\u{00A0}", "Padded.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a code span is written between backtick runs one longer than its longest, and a backtick outside gets a backslash")
func summaryCodeSpans() {
    check([("A `` code with ` backtick `` here.", "A ``code with ` backtick`` here."), ("Type `` ` `` to start code.", "Type `` ` `` to start code."),
           ("Escaped \\` backtick.", "Escaped \\` backtick."), ("Plain `x` span.", "Plain `x` span.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a sentence ends at . ! or ? with any closing quotes or brackets, before a capital, a digit, an opening quote or bracket, or a code span")
func summarySentenceEnds() {
    check([("Ends here. Next \(tail)", "Ends here."), ("Ends here! Next \(tail)", "Ends here!"), ("Ends here? Next \(tail)", "Ends here?"),
           ("Ends here. 2 \(tail)", "Ends here."), ("Ends here. \"Next \(tail)", "Ends here."), ("Ends here. \u{201C}Next \(tail)", "Ends here."),
           ("Ends here. (Next \(tail)", "Ends here."), ("Ends here. [Next \(tail)", "Ends here."), ("Ends here. `x` \(tail)", "Ends here."),
           ("He said \"go.\" Next \(tail)", "He said \"go.\""), ("(Go on.) Next \(tail)", "(Go on.)")], "long: ")
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: the summary is as many whole sentences as fit in 200 characters, at least the first, and a long first one is cut with …")
func summaryLength() {
    let a150 = String(repeating: "a", count: 150), b60 = String(repeating: "b", count: 60), b40 = String(repeating: "b", count: 40)
    check([("\(a150). B\(b60).", "\(a150)."), ("\(a150). \(b40).", "\(a150). \(b40)."),
           (String(repeating: "word ", count: 60) + "end.", Array(repeating: "word", count: 40).joined(separator: " ") + "…")])
    let cut = summary(String(repeating: "word ", count: 60) + "end.")
    #expect(cut.count == 200, "clause 14.3: expected 200 characters, got \(cut.count)")
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a cut sentence has its trailing comma, semicolon or colon dropped before the …")
func summaryCutPunctuation() {
    let x = String(repeating: "x", count: 190), y = String(repeating: "y", count: 40)
    check([("\(x), \(y)", "\(x)…"), ("\(x); \(y)", "\(x)…"), ("\(x): \(y)", "\(x)…")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a first line --- with neither --- nor ... after it is a thematic break, not front matter")
func summaryLoneRule() {
    check([("---\ntitle: X\n\nText.", "title: X"), ("---\n\nText two.", "Text two.")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a first sentence with no space in its first 200 characters is cut after 199")
func summaryCutWithoutSpace() {
    let a250 = String(repeating: "a", count: 250), a199 = String(repeating: "a", count: 199)
    check([("\(a250).", "\(a199)…")])
    // 200 characters whole fit, 201 don't.
    let a199dot = a199 + "."
    check([(a199dot, a199dot), (String(repeating: "a", count: 200) + ".", "\(a199)…")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a cut that would split a code span or an escaped backtick moves back to its start, unless the span starts the text")
func summaryCutSplitsCode() {
    let a190 = String(repeating: "a", count: 190), c40 = String(repeating: "c", count: 40), b30 = String(repeating: "b", count: 30)
    check([("\(a190)`\(c40)`\(b30).", "\(a190)…")])
    // An escaped backtick at the 199th and 200th characters: the cut would fall between the backslash and the backtick.
    let a198 = String(repeating: "a", count: 198)
    check([("\(a198)\\`\(b30).", "\(a198)…")], "escaped backtick: ")
    // A span that starts the text is not moved back from: its first 199 characters stay.
    let c250 = String(repeating: "c", count: 250)
    check([("`\(c250)`", "`" + String(repeating: "c", count: 198) + "…")], "span starts the text: ")
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a cut is made at the last space outside code, not at one inside a code span")
func summaryCutSpaceOutsideCode() {
    let inner = Array(repeating: "c", count: 100).joined(separator: " ")
    check([("Intro `\(inner)` end.", "Intro…")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: a text with no paragraph is summarized by its first heading's text, else by nothing")
func summaryHeadingFallback() {
    check([("## A\n\n# B\n", "A"), ("# Hello *world*\n", "Hello world"), ("# Title with `code`\n", "Title with `code`"),
           ("***\n", ""), ("---\ntitle: X\n---\n", ""), ("<!-- only -->\n", ""), ("\n\n  \n", "")])
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: property: the summary is as many whole sentences as fit in 200 characters, at least the first")
func summaryProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 143)
    let letters = Array("abcdefghijklmnopqrstuvwxyz")
    func word(_ rng: inout SplitMix64, capital: Bool) -> String {
        var w = String((0..<Int.random(in: 1...10, using: &rng)).map { _ in letters.randomElement(using: &rng)! })
        if capital { w = w.prefix(1).uppercased() + w.dropFirst() }
        return w
    }
    for round in 0..<200 {
        var sentences: [String] = []
        for _ in 0..<Int.random(in: 1...6, using: &rng) {
            let count = Int.random(in: 2...(sentences.isEmpty ? 40 : 14), using: &rng)
            var words = (0..<count).map { word(&rng, capital: $0 == 0) }
            // Now and then a first sentence of one long word, with no space to cut at.
            if sentences.isEmpty, Int.random(in: 0..<6, using: &rng) == 0 {
                words = ["X" + String((0..<Int.random(in: 190...260, using: &rng)).map { _ in letters.randomElement(using: &rng)! })]
            }
            sentences.append(words.joined(separator: " ") + ["." , "!", "?"].randomElement(using: &rng)!)
        }
        let text = sentences.joined(separator: " ")
        let expected = SummaryOracle.summary(ofSentences: sentences)
        let actual = summary(text)
        #expect(actual == expected, "clause 14.3: round \(round), text \(text): expected \(expected), got \(actual) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#14.3
@Test("viewer-window#14.3: fuzz: any text never crashes the summary and gives one trimmed line")
func summaryFuzz() {
    var rng = SplitMix64.fromEnvironment(offset: 1430)
    let pieces = ["a", "word", " ", "  ", "\n", "\n\n", "\t", "#", "# ", "---", "...", "```", "~~~", "`", "``", "<", ">", "<p>", "</p>", "<!--", "-->", "&amp;", "&", "[", "]", "(", ")",
                  "![", "*", "**", "_", "~~", "\\", "|", "- ", "1. ", "> ", "[!NOTE]", ".", "!", "?", "e.g.", "É", "😀", "\u{0}", "    ", "\u{00A0}", "&nbsp;", "&#160;"]
    for round in 0..<300 {
        let text = (0..<Int.random(in: 0...60, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        let actual = summary(text)
        #expect(!actual.contains("\n"), "clause 14.3: round \(round), text \(text.debugDescription): expected one line, got \(actual.debugDescription) \(seedNote(rng))")
        #expect(actual == actual.trimmingCharacters(in: .whitespacesAndNewlines), "clause 14.3: round \(round), text \(text.debugDescription): expected a trimmed summary, got \(actual.debugDescription) \(seedNote(rng))")
    }
}

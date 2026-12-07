import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract

// Clause 14.6, its white space rule: as in the converter, only spaces or tabs may stand after a setext heading's
// underline, or among and around a thematic break's marks; a line with other white space there is text.

private func summary(_ text: String) -> String { ViewerWindowUnit.fileSummary(text) }

private func check(_ cases: [(String, String)], _ what: String) {
    for (text, expected) in cases {
        let actual = summary(text)
        #expect(actual == expected, "clause 14.6: \(what): for \(text.debugDescription) expected \(expected.debugDescription), got \(actual.debugDescription)")
    }
}

private let otherWhiteSpace: [(String, String)] = [("no-break space", "\u{00A0}"), ("form feed", "\u{000C}"), ("vertical tab", "\u{000B}"),
                                                   ("em space", "\u{2003}"), ("ideographic space", "\u{3000}")]

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: the Example, a no-break space after a closing ---, after a setext underline ---, and after a thematic break ***, makes the line text")
func whiteSpaceExample() {
    check([("---\ntitle: X\n---\u{00A0}\n\nText.", "title: X ---"), ("Title\n---\u{00A0}\n\nBody.", "Title ---"), ("***\u{00A0}\n\nBody.", "***")], "the Example")
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a setext underline of = or - followed by other white space is text, not a heading")
func setextUnderlineOtherWhiteSpace() {
    for (name, mark) in otherWhiteSpace {
        for underline in ["=", "===", "-", "---", "------"] {
            check([("Title\n\(underline)\(mark)\n\nBody.", "Title \(underline)")], "\(name) after an underline of \(underline.debugDescription)")
        }
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a setext underline of = or - followed by spaces or tabs still makes a heading, which is passed over")
func setextUnderlineSpacesAndTabs() {
    for trailer in [" ", "  ", "\t", " \t ", "\t\t", "   \t"] {
        for underline in ["=", "===", "---", "------"] {
            check([("Title\n\(underline)\(trailer)\n\nBody.", "Body.")], "an underline of \(underline.debugDescription) then \(trailer.debugDescription)")
        }
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a thematic break of *, - or _ followed by other white space is text, and its marks stay as written")
func thematicBreakOtherWhiteSpaceAfter() {
    for (name, mark) in otherWhiteSpace {
        for marks in ["***", "---", "___", "*****", "_____"] {
            check([("\(marks)\(mark)\n\nBody.", marks)], "\(name) after \(marks)")
        }
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a thematic break with other white space before its marks or among them is text")
func thematicBreakOtherWhiteSpaceAround() {
    for (name, mark) in otherWhiteSpace {
        check([("\(mark)***\n\nBody.", "***"), ("\(mark)---\n\nBody.", "---"), ("\(mark)___\n\nBody.", "___"),
               ("*\(mark)*\(mark)*\n\nBody.", "* * *"), ("-\(mark)-\(mark)-\n\nBody.", "- - -"), ("_\(mark)_\(mark)_\n\nBody.", "_ _ _"),
               ("_ _\(mark)_\n\nBody.", "_ _ _")], "\(name) around or among marks")
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a thematic break of *, - or _ with spaces or tabs among and around its marks is still a break, which is passed over")
func thematicBreakSpacesAndTabs() {
    let lines = ["***  ", "***\t", "* * *", "*\t*\t*", "- - -", "-\t-\t-", "_ _ _", "_\t_ _", "  ***", "   ---", "  _ _ _ \t", " * * * ", "***   \t  ", "_____ ", "* * * * *"]
    for line in lines {
        check([("\(line)\n\nBody.", "Body."), ("Intro.\n\n\(line)\n\nBody.", "Intro.")], "the break \(line.debugDescription)")
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: a closing --- followed by other white space does not close front matter, so the opening --- is a break and the lines are text")
func closerWithOtherWhiteSpace() {
    for (name, mark) in otherWhiteSpace {
        check([("---\ntitle: X\n---\(mark)\n\nText.", "title: X ---")], "\(name) after the closing ---")
    }
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: the white space oracle gives its own summary for a fixed set of lines")
func whiteSpaceOracleSelfCheck() {
    let nbsp = "\u{00A0}"
    #expect(WhiteSpaceBlockOracle.summary(thematic: .init(marks: ["*", "*", "*"], leading: "", separators: ["", ""], trailing: nbsp)) == "***", "instrument fault: expected \"***\" for a break with a no-break space after it")
    #expect(WhiteSpaceBlockOracle.summary(thematic: .init(marks: ["*", "*", "*"], leading: " ", separators: [" ", "\t"], trailing: " ")) == "Body.", "instrument fault: expected a break with spaces and tabs to be passed over")
    #expect(WhiteSpaceBlockOracle.summary(setextUnderline: "---", trailing: nbsp) == "Title ---", "instrument fault: expected \"Title ---\"")
    #expect(WhiteSpaceBlockOracle.summary(setextUnderline: "===", trailing: " \t") == "Body.", "instrument fault: expected an underline then a space and a tab to be passed over")
}

// clear-clause: viewer-window#14.6
@Test("viewer-window#14.6: property: over generated underlines and thematic breaks fileSummary agrees with the white space rule")
func whiteSpaceProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1461)
    let spaceOrTab = [" ", "\t", "  ", " \t", "\t "]
    let other = otherWhiteSpace.map { $0.1 }
    for round in 0..<200 {
        let breakLike = Bool.random(using: &rng)
        if breakLike {
            let mark = ["*", "-", "_"].randomElement(using: &rng)!.first!
            let count = Int.random(in: 3...6, using: &rng)
            let plainOnly = Bool.random(using: &rng)
            // A "*" or "-" followed by a space or a tab would be a list marker when the line is text, so text cases use
            // other white space only for those marks (and "_" may mix, having no list reading).
            let mixes = plainOnly || mark == "_"
            func gap(_ allowPlain: Bool) -> String {
                if plainOnly { return Bool.random(using: &rng) ? "" : spaceOrTab.randomElement(using: &rng)! }
                if Bool.random(using: &rng) { return "" }
                return allowPlain && Bool.random(using: &rng) ? spaceOrTab.randomElement(using: &rng)! : other.randomElement(using: &rng)!
            }
            var separators = (0..<(count - 1)).map { _ in gap(mixes) }
            var leading = ["", " ", "  ", "   "].randomElement(using: &rng)!
            var trailing = gap(mixes) + gap(mixes)
            if !plainOnly {
                // Make sure one slot holds other white space.
                switch Int.random(in: 0..<3, using: &rng) {
                case 0: trailing += other.randomElement(using: &rng)!
                case 1: leading += other.randomElement(using: &rng)!
                default: separators[Int.random(in: 0..<separators.count, using: &rng)] += other.randomElement(using: &rng)!
                }
                if mark != "_" && (separators + [trailing]).contains(where: { $0.contains(" ") || $0.contains("\t") }) {
                    // A plain space after a list marker's lookalike could read as a list: use the marks with no plain gap.
                    separators = separators.map { $0.filter { !" \t".contains($0) } }
                    trailing = trailing.filter { !" \t".contains($0) }
                }
            }
            let line = WhiteSpaceBlockOracle.Line(marks: Array(repeating: mark, count: count), leading: leading, separators: separators, trailing: trailing)
            let text = line.text + "\n\nBody."
            let expected = WhiteSpaceBlockOracle.summary(thematic: line)
            let actual = summary(text)
            #expect(actual == expected, "clause 14.6: round \(round), thematic break: for \(text.debugDescription) expected \(expected.debugDescription), got \(actual.debugDescription) \(seedNote(rng))")
        } else {
            let underline = (["=", "-"].randomElement(using: &rng)!).first!
            let marks = String(repeating: underline, count: Int.random(in: 1...6, using: &rng))
            // A lone "-" under text is a heading underline (it has no list reading there), but keep to 2 or more as the examples do.
            let underlineText = marks.count == 1 && underline == "-" ? "--" : marks
            let trailing = Bool.random(using: &rng)
                ? spaceOrTab.randomElement(using: &rng)!
                : (Bool.random(using: &rng) ? "" : spaceOrTab.randomElement(using: &rng)!) + other.randomElement(using: &rng)! + (Bool.random(using: &rng) ? "" : spaceOrTab.randomElement(using: &rng)!)
            let text = "Title\n" + underlineText + trailing + "\n\nBody."
            let expected = WhiteSpaceBlockOracle.summary(setextUnderline: underlineText, trailing: trailing)
            let actual = summary(text)
            #expect(actual == expected, "clause 14.6: round \(round), setext underline: for \(text.debugDescription) expected \(expected.debugDescription), got \(actual.debugDescription) \(seedNote(rng))")
        }
    }
}

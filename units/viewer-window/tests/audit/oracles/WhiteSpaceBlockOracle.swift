import Foundation

/// The white space rule of viewer-window#14.6, written from the clause alone: "only spaces or tabs may stand after a
/// setext heading's underline, or among and around a thematic break's marks; a line with other white space there is
/// text." A line that stays a heading underline or a thematic break is passed over; a line that is text is part of
/// the first paragraph, whose white space runs become one space.
nonisolated enum WhiteSpaceBlockOracle {
    /// A line of marks with `separators` between them and `leading` and `trailing` around them.
    struct Line { let marks: [Character]; let leading: String; let separators: [String]; let trailing: String
        var text: String {
            var out = leading
            for (i, m) in marks.enumerated() { out.append(m); if i < separators.count { out += separators[i] } }
            return out + trailing
        }
        /// Only spaces or tabs stand among and around the marks.
        var staysBreak: Bool { (leading + separators.joined() + trailing).allSatisfy { $0 == " " || $0 == "\t" } }
    }

    static func collapse(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    /// The summary of `<line>\n\nBody.`
    static func summary(thematic line: Line) -> String { line.staysBreak ? "Body." : collapse(line.text) }

    /// The summary of `Title\n<underline><trailing>\n\nBody.`, `underline` being "=" or "-" repeated.
    static func summary(setextUnderline underline: String, trailing: String) -> String {
        trailing.allSatisfy { $0 == " " || $0 == "\t" } ? "Body." : collapse("Title " + underline + trailing)
    }
}

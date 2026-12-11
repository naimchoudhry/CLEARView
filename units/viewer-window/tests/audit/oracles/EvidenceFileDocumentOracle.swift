import Foundation
import EvidenceContract
import MarkdownViewContract

/// An evidence file's page written from viewer-window#15.8 alone: the file's name as a heading, its path between
/// backticks, "Uses:" and a link to each oracle or fixture the file uses, then its whole text as a Swift code block in
/// fences longer than any run of backticks in the text.
nonisolated enum EvidenceFileDocumentOracle {
    /// The page's lines. `uses` are linked in the order given, joined by ", " (the clause doesn't say how links join).
    static func lines(of file: EvidenceFile) -> [String] {
        let name = file.path.split(separator: "/").last.map(String.init) ?? file.path
        var lines = ["# \(name)", "", "`\(file.path)`", ""]
        if !file.uses.isEmpty {
            lines.append("Uses: " + file.uses.map { link(to: $0, from: file.path) }.joined(separator: ", "))
            lines.append("")
        }
        let fence = String(repeating: "`", count: max(3, longestBacktickRun(file.text) + 1))
        lines.append(fence + "swift")
        lines += textLines(file.text)
        lines.append(fence)
        return lines
    }

    /// The text a Markdown line shows, for a line of plain text: each backslash before an ASCII punctuation mark is dropped
    /// (CommonMark's backslash escapes); any other backslash stays.
    static func shownText(_ line: String) -> String {
        let chars = Array(line)
        var out = ""
        var i = 0
        while i < chars.count {
            if chars[i] == "\\", i + 1 < chars.count, chars[i + 1].isASCII, chars[i + 1].isPunctuation || chars[i + 1].isSymbol {
                out.append(chars[i + 1]); i += 2
            } else { out.append(chars[i]); i += 1 }
        }
        return out
    }

    /// `[AOracle.swift](../oracles/AOracle.swift)`: named by the file's name, led to by the path from the page's own
    /// folder, with a space written %20.
    static func link(to target: String, from page: String) -> String {
        let name = target.split(separator: "/").last.map(String.init) ?? target
        return "[\(name)](\(relativePath(from: page, to: target).replacingOccurrences(of: " ", with: "%20")))"
    }

    static func relativePath(from page: String, to target: String) -> String {
        let base = Array(page.split(separator: "/").dropLast())
        let goal = Array(target.split(separator: "/"))
        var shared = 0
        while shared < base.count, shared < goal.count - 1, base[shared] == goal[shared] { shared += 1 }
        let up = Array(repeating: "..", count: base.count - shared)
        return (up + goal[shared...].map(String.init)).joined(separator: "/")
    }

    static func longestBacktickRun(_ text: String) -> Int {
        var longest = 0, run = 0
        for character in text {
            if character == "`" { run += 1; longest = max(longest, run) } else { run = 0 }
        }
        return longest
    }

    /// The file's lines, as it has them: the last line break ends the last line and doesn't start another.
    static func textLines(_ text: String) -> [String] {
        var lines = text.components(separatedBy: "\n")
        if lines.last == "" { lines.removeLast() }
        return lines
    }

    /// A document's lines, taking one final line break as ending the last.
    static func lines(of document: MarkdownDocument) -> [String] { textLines(document.text) }
}

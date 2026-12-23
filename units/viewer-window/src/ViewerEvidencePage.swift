// clear-implements: viewer-window#5.17
// clear-implements: viewer-window#15.2
// clear-implements: viewer-window#15.3
// clear-implements: viewer-window#15.4
// clear-implements: viewer-window#15.5
// clear-implements: viewer-window#15.8
// clear-implements: viewer-window#15.15
// clear-implements: viewer-window#15.19
import EvidenceContract
import Foundation
import MarkdownViewContract
import ViewerWindowContract

/// An evidence file's page as Markdown (15.8): its name as a heading, its path, "Uses:" with a link to each oracle or
/// fixture file it uses, then its whole text as a Swift code block, which the page colours as Swift.
enum ViewerEvidencePageMarkdown {
    static func document(for file: EvidenceFile) -> MarkdownDocument {
        var text = "# " + ViewerMarkdownEscaping.plain(ViewerModel.name(of: file.path)) + "\n\n"
        text += codeSpan(file.path) + "\n\n"
        if !file.uses.isEmpty {
            text += "Uses: " + file.uses.map { link(to: $0, from: file.path) }.joined(separator: ", ") + "\n\n"
        }
        text += codeBlock(file.text, language: "swift")
        return MarkdownDocument(text: text, relativePath: file.path)
    }

    /// The page of a file that isn't a Markdown file (5.17): an evidence file's page without its "Uses:" line, its
    /// code block named for the file's language, or for none.
    static func textDocument(relativePath: String, text fileText: String) -> MarkdownDocument {
        let name = ViewerModel.name(of: relativePath)
        var text = "# " + ViewerMarkdownEscaping.plain(name) + "\n\n"
        text += codeSpan(relativePath) + "\n\n"
        text += codeBlock(fileText, language: language(name: name, text: fileText) ?? "")
        return MarkdownDocument(text: text, relativePath: relativePath)
    }

    /// Whether `name` is a Markdown file's name, as project-files#1.1 has it: `.md` or `.markdown`, in any letter case,
    /// after at least one other character.
    static func isMarkdown(_ name: String) -> Bool {
        let lower = name.lowercased()
        return [".md", ".markdown"].contains { lower.hasSuffix($0) && lower.count > $0.count }
    }

    /// The language a file's code block is named for, by its extension, or, with none, by a `#!` first line (5.17).
    static func language(name: String, text: String) -> String? {
        // An extension follows the last dot, when that dot is neither the name's first character nor its last.
        if let dot = name.lastIndex(of: "."), dot > name.startIndex, name.index(after: dot) < name.endIndex {
            switch name[name.index(after: dot)...].lowercased() {
            case "yaml", "yml": return "yaml"
            case "json": return "json"
            case "swift": return "swift"
            case "py": return "python"
            case "sh": return "bash"
            default: return nil
            }
        }
        // The first line ends at any line break, a carriage return included, so a CRLF file has one too.
        let firstLine = text.prefix { !$0.isNewline }
        guard firstLine.hasPrefix("#!") else { return nil }
        let words = firstLine.dropFirst(2).split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "/" })
        if words.contains(where: { $0.hasPrefix("python") }) { return "python" }
        if words.contains(where: { ["sh", "bash", "zsh"].contains(String($0)) }) { return "bash" }
        return nil
    }

    /// `text` as a code block named `language`, each line as it is, in fences longer than any run of backticks in it.
    private static func codeBlock(_ text: String, language: String) -> String {
        let fence = String(repeating: "`", count: max(3, longestBacktickRun(in: text) + 1))
        var block = fence + language + "\n"
        for line in lines(of: text) {
            block += line + "\n"
        }
        return block + fence + "\n"
    }

    /// The file's lines as it has them: split at each line feed, the last line break ending the last line rather than
    /// starting another.
    private static func lines(of text: String) -> [String] {
        var lines = text.components(separatedBy: "\n")
        if lines.last == "" {
            lines.removeLast()
        }
        return lines
    }

    /// A link named by the used file's name, to its path from the page's own folder, each name percent-encoded.
    private static func link(to target: String, from page: String) -> String {
        let folder = page.split(separator: "/").dropLast().map(String.init)
        let goal = target.split(separator: "/").map(String.init)
        var shared = 0
        while shared < folder.count, shared < goal.count - 1, folder[shared] == goal[shared] {
            shared += 1
        }
        let names = Array(repeating: "..", count: folder.count - shared) + goal[shared...].map(percentEncoded)
        return "[" + ViewerMarkdownEscaping.plain(ViewerModel.name(of: target)) + "](" + names.joined(separator: "/") + ")"
    }

    /// Every character but ASCII letters, digits, `-`, `.`, `_` and `~` percent-encoded, so that no name can end the
    /// address: a space is `%20`.
    private static func percentEncoded(_ name: String) -> String {
        let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return name.addingPercentEncoding(withAllowedCharacters: unreserved) ?? name
    }

    /// `text` as a code span, between runs of backticks longer than any in it.
    private static func codeSpan(_ text: String) -> String {
        let run = longestBacktickRun(in: text)
        guard run > 0 else { return "`" + text + "`" }
        let delimiter = String(repeating: "`", count: run + 1)
        return delimiter + " " + text + " " + delimiter
    }

    private static func longestBacktickRun(in text: String) -> Int {
        var longest = 0
        var run = 0
        for character in text.unicodeScalars {
            run = character == "`" ? run + 1 : 0
            longest = max(longest, run)
        }
        return longest
    }
}

/// How the Evidence list words and colours a state, on a row or above its specs (15.2 to 15.5, 15.15).
enum ViewerEvidenceLabels {
    /// A spec's Gate 2 state, or nil for a Tier 3 spec (15.2).
    static func gate2(_ gate2: EvidenceGate2) -> ViewerEvidenceLabel? {
        switch gate2 {
        case .notApplicable:
            nil
        case .none:
            ViewerEvidenceLabel(text: "No Gate 2 approval", help: "clear-records holds no Gate 2 approval for this spec",
                                tone: .quiet)
        case .current(let approval):
            ViewerEvidenceLabel(text: "Gate 2 current", help: approved(approval), tone: .good)
        case .lapsed(let approval):
            ViewerEvidenceLabel(text: "Gate 2 lapsed", help: approved(approval) + ". The evidence has changed since.",
                                tone: .warning)
        }
    }

    /// Whose approval it is, for which ticket, and on what day.
    private static func approved(_ approval: EvidenceApproval) -> String {
        "Approved as evidence for \(approval.ticket) by \(approval.by) on \(approval.at.prefix(10))"
    }

    /// A clause's result in its spec's report, with the result's notes as its help tag (15.3).
    static func result(_ clause: EvidenceClause) -> ViewerEvidenceLabel {
        guard let result = clause.result else {
            return ViewerEvidenceLabel(text: "No report", help: "No report on clear-records lists this clause", tone: .quiet)
        }
        let (text, tone): (String, ViewerEvidenceTone) = switch result.outcome {
        case .pass: ("PASS", .good)
        case .fail: ("FAIL", .bad)
        case .notRun: ("NOT RUN", .warning)
        case .backlog: ("BACKLOG", .quiet)
        case .other(let written): (written, .quiet)
        }
        return ViewerEvidenceLabel(text: text, help: result.notes, tone: tone)
    }

    /// The flag of a clause that no test is tagged with (15.4).
    static func flag(_ clause: EvidenceClause) -> ViewerEvidenceLabel? {
        guard clause.tests.isEmpty else { return nil }
        return ViewerEvidenceLabel(text: "No tests", help: "No audit test is tagged with this clause", tone: .warning)
    }

    /// Who checked a clause on the built product, or whom it waits for, from its report's row; nil when the row says
    /// neither, or has no product check (15.19).
    static func productCheck(_ clause: EvidenceClause) -> ViewerProductCheckLabel? {
        guard let check = clause.result?.productCheck else { return nil }
        switch check.checkedBy {
        case .person?:
            return ViewerProductCheckLabel(text: "By hand", help: "Checked by a person on the built product",
                                           symbol: "hand.point.up.left", observation: nil)
        case .auditor?:
            let help = check.observation.map {
                "Observed by the auditor on the built product, in \($0). Click to see the observation."
            } ?? "Observed by the auditor on the built product"
            return ViewerProductCheckLabel(text: "Observed", help: help, symbol: "eye", observation: check.observation)
        case .other(let word)?:
            return ViewerProductCheckLabel(text: "By \(word)", help: "Checked by \(word) on the built product",
                                           symbol: "circle", observation: nil)
        case nil:
            let whom: String
            switch check.waitsFor {
            case .person?: whom = "a person"
            case .auditor?: whom = "the auditor"
            case .other(let word)?: whom = word
            case nil: return nil
            }
            return ViewerProductCheckLabel(text: "Waits for \(whom)",
                                           help: "Not checked on the built product yet: it waits for \(whom)",
                                           symbol: "hourglass", observation: nil)
        }
    }

    /// What a disabled test needs, in name order, or "Not run" when it names nothing (15.5).
    static func testNote(_ test: EvidenceTest) -> String? {
        guard test.isDisabled else { return nil }
        return test.needs.isEmpty ? "Not run" : "Needs " + test.needs.sorted().joined(separator: ", ")
    }

    /// Why the index's records weren't read, for the line above the specs, or nil when they were (15.15): grey when
    /// the project has no records to read, orange when they can't be read.
    static func recordsNote(_ records: EvidenceRecords) -> ViewerEvidenceLabel? {
        let shown = "so the list shows no reports or approvals"
        return switch records {
        case .read:
            nil
        case .noRepository:
            ViewerEvidenceLabel(text: "No git repository", help: "The opened folder holds no .git, \(shown)",
                                tone: .quiet)
        case .noRecordsBranch:
            ViewerEvidenceLabel(text: "No clear-records branch",
                                help: "The repository has no clear-records branch, \(shown)", tone: .quiet)
        case .unreadable(let reason):
            ViewerEvidenceLabel(text: "Can't read clear-records", help: reason, tone: .warning)
        }
    }
}

import Foundation

/// Reads the CLEAR Command page's Markdown (help#5.4) as lines, outside fenced code blocks, for the evidence.
/// It knows only what the clause fixes: ATX headings, fenced code blocks, block quote lines, table rows, links.
struct ClearCommandPage {
    struct Heading: Equatable {
        let level: Int
        let text: String
        let line: Int
    }

    let markdown: String
    let lines: [String]
    /// The line numbers that lie inside a fenced code block, fences included.
    let inFence: Set<Int>
    let headings: [Heading]

    init(_ markdown: String) {
        self.markdown = markdown
        let all = markdown.components(separatedBy: "\n")
        lines = all
        var fence: Set<Int> = []
        var open = false
        var found: [Heading] = []
        for (number, line) in all.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                fence.insert(number)
                open.toggle()
                continue
            }
            if open { fence.insert(number); continue }
            var level = 0
            for character in line { if character == "#" { level += 1 } else { break } }
            if (1...6).contains(level), line.dropFirst(level).first == " " {
                found.append(Heading(level: level, text: String(line.dropFirst(level + 1)).trimmingCharacters(in: .whitespaces), line: number))
            }
        }
        inFence = fence
        headings = found
    }

    func headings(level: Int) -> [Heading] { headings.filter { $0.level == level } }

    /// The heading with this level and text, or nil.
    func heading(_ level: Int, _ text: String) -> Heading? { headings.first { $0.level == level && $0.text == text } }

    /// The lines after `heading`, up to the next heading of any level (code blocks never hold headings here).
    func body(of heading: Heading) -> [String] {
        let next = headings.first { $0.line > heading.line }?.line ?? lines.count
        return Array(lines[(heading.line + 1)..<next])
    }

    /// The lines after `heading`, up to the next heading of the same or a higher level.
    func section(of heading: Heading) -> [String] {
        let next = headings.first { $0.line > heading.line && $0.level <= heading.level }?.line ?? lines.count
        return Array(lines[(heading.line + 1)..<next])
    }

    /// The text of `section(of:)`.
    func sectionText(of heading: Heading) -> String { section(of: heading).joined(separator: "\n") }

    /// The fenced code blocks among `lines`, each as its inner lines (fences left out).
    static func codeBlocks(in lines: [String]) -> [[String]] {
        var blocks: [[String]] = []
        var current: [String]?
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                if let finished = current { blocks.append(finished); current = nil } else { current = [] }
            } else if current != nil {
                current?.append(line)
            }
        }
        return blocks
    }

    /// The last line that isn't blank, in `lines`.
    static func lastLine(of lines: [String]) -> String {
        (lines.last { !$0.trimmingCharacters(in: .whitespaces).isEmpty } ?? "").trimmingCharacters(in: .whitespaces)
    }

    /// Whether `name` occurs in `text` as a whole word: not next to a letter, digit or "-".
    static func names(_ name: String, in text: String) -> Bool {
        let pattern = "(?<![A-Za-z0-9-])" + NSRegularExpression.escapedPattern(for: name) + "(?![A-Za-z0-9-])"
        return text.range(of: pattern, options: .regularExpression) != nil
    }

    /// The Command cells of the table rows (lines starting "|", outside code), as (name, link target without "#").
    var tableRows: [(name: String, target: String)] {
        var rows: [(String, String)] = []
        for (number, line) in lines.enumerated() where !inFence.contains(number) && line.hasPrefix("|") {
            guard let match = line.range(of: "\\[`([^`]+)`\\]\\(#([^)]*)\\)", options: .regularExpression) else { continue }
            let text = String(line[match])
            let name = text.drop { $0 != "`" }.dropFirst().prefix { $0 != "`" }
            let target = text.drop { $0 != "#" }.dropFirst().dropLast()
            rows.append((String(name), String(target)))
        }
        return rows
    }

    /// The table header lines (they hold "Command", "What it does" and "Impact").
    var tableHeaders: [String] {
        lines.enumerated().compactMap { number, line in
            !inFence.contains(number) && line.hasPrefix("|") && line.contains("Command") && line.contains("What it does") && line.contains("Impact") ? line : nil
        }
    }

    /// The block quote lines (starting ">"), outside code.
    var quoteLines: [String] {
        lines.enumerated().compactMap { number, line in !inFence.contains(number) && line.hasPrefix(">") ? line : nil }
    }
}

/// The page's groups and their commands, in the order help#5.4 fixes.
enum ClearCommandCatalog {
    static let groups: [(title: String, commands: [String])] = [
        ("Where things stand", ["status", "todo", "ledger", "radius", "fingerprint", "capabilities"]),
        ("Checking a change", ["check-pr", "ids", "tags", "examples", "selftest"]),
        ("Evidence and reports", ["evidence", "report", "matrix", "worktree auditor", "qualify"]),
        ("Your records", ["approve", "handcheck", "renew", "sign"]),
    ]

    static var all: [String] { groups.flatMap(\.commands) }

    /// The id markdown-view#4.4 gives a heading made of one of these commands.
    static func anchor(_ command: String) -> String { command.replacingOccurrences(of: " ", with: "-") }

    static let backLink = "[↑ Back to top](#the-clear-command)"
}

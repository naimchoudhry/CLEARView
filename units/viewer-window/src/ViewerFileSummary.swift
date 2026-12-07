// clear-implements: viewer-window#14.4
// clear-implements: viewer-window#14.6
import Foundation

/// A file's summary on a folder's page: the opening sentences of its first paragraph, as plain text whose code spans
/// are written as in Markdown (14.6).
enum ViewerFileSummary {
    static let limit = 200

    static func of(_ text: String) -> String {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        var reader = BlockReader(lines: droppingFrontMatter(normalized.split(separator: "\n",
                                                                              omittingEmptySubsequences: false)
                .map(String.init)))
        var firstHeading: [SummarySegment]?
        while let block = reader.next() {
            switch block {
            case .heading(let segments):
                if firstHeading == nil, !segments.isEmpty { firstHeading = segments }
            case .text(let segments):
                let summary = sentences(segments)
                if !summary.isEmpty { return summary }
            }
        }
        return firstHeading.map(sentences) ?? ""
    }

    /// The first sentence of inline Markdown, such as what a folder is for (14.4).
    static func firstSentence(ofInline text: String) -> String {
        let written = WrittenSummary(SummarySegment.parsingInline(text))
        return written.prefix(written.sentenceEnds.first ?? written.count)
    }

    /// Front matter, as Markdown Studio's converter reads it: from a first line `---` to the next line `---` or `...`,
    /// each with nothing after it but spaces or tabs.
    private static func droppingFrontMatter(_ lines: [String]) -> [String] {
        guard let first = lines.first, isMarker(first, ["---"]),
              let end = lines.dropFirst().firstIndex(where: { isMarker($0, ["---", "..."]) })
        else { return lines }
        return Array(lines[(end + 1)...])
    }

    /// Whether `line` is one of `markers` with nothing after it but spaces or tabs.
    private static func isMarker(_ line: String, _ markers: [String]) -> Bool {
        var trimmed = Substring(line)
        while trimmed.last == " " || trimmed.last == "\t" { trimmed.removeLast() }
        return markers.contains(String(trimmed))
    }

    /// As many whole sentences as fit in the limit, at least the first; a first sentence longer than the limit is cut
    /// at its last space outside a code span, its trailing ",", ";" and ":" dropped, and "…" added.
    private static func sentences(_ segments: [SummarySegment]) -> String {
        let written = WrittenSummary(segments)
        guard written.count > 0 else { return "" }
        if let end = (written.sentenceEnds + [written.count]).last(where: { $0 <= limit }) {
            return written.prefix(end)
        }
        let cut = written.spaces.last { $0 > 0 && $0 < limit } ?? written.cut(before: limit - 1)
        var shortened = written.prefix(cut)
        while let last = shortened.last, last == " " || ",;:".contains(last) { shortened.removeLast() }
        return shortened + "…"
    }
}

/// A piece of a summary: plain text, or a code span's text.
private struct SummarySegment {
    var text: String
    var isCode: Bool

    /// Inline Markdown as plain text and code spans: images go; links, emphasis, strikethrough, inline HTML tags,
    /// character references and backslash escapes become the text they show. A vertical tab is white space to the
    /// page's converter but not to Foundation's parser, which would take `*`, a vertical tab and `*` as emphasis, so
    /// it's read as a space.
    static func parsingInline(_ markdown: String) -> [SummarySegment] {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        let markdown = withoutLinks(withoutImages(markdown)).replacingOccurrences(of: "\u{0B}", with: " ")
        guard let parsed = try? AttributedString(markdown: markdown, options: options) else {
            return normalized([SummarySegment(text: withoutTags(markdown), isCode: false)])
        }
        let segments = parsed.runs.filter { $0.imageURL == nil }.map { run in
            let text = String(parsed[run.range].characters)
            let isCode = run.inlinePresentationIntent?.contains(.code) ?? false
            return SummarySegment(text: isCode ? text : withoutTags(text), isCode: isCode)
        }
        return normalized(segments)
    }

    /// An HTML block's text: its tags go, `<code>` elements become code spans, and character references are read.
    static func parsingHTML(_ html: String) -> [SummarySegment] {
        var segments: [SummarySegment] = []
        var rest = Substring(html)
        while let open = rest.range(of: "<code>", options: .caseInsensitive) {
            segments.append(SummarySegment(text: decoded(withoutTags(String(rest[..<open.lowerBound]))), isCode: false))
            rest = rest[open.upperBound...]
            let close = rest.range(of: "</code>", options: .caseInsensitive)
            let code = close.map { rest[..<$0.lowerBound] } ?? rest
            segments.append(SummarySegment(text: decoded(withoutTags(String(code))), isCode: true))
            rest = close.map { rest[$0.upperBound...] } ?? ""
        }
        segments.append(SummarySegment(text: decoded(withoutTags(String(rest))), isCode: false))
        return normalized(segments)
    }

    /// Plain text's runs of white space become single spaces, neighbouring plain pieces join, and the text's ends are
    /// trimmed; a code span's line breaks become spaces. Empty pieces go.
    private static func normalized(_ segments: [SummarySegment]) -> [SummarySegment] {
        var result: [SummarySegment] = []
        for segment in segments {
            if segment.isCode {
                let code = segment.text.replacingOccurrences(of: "\n", with: " ")
                if !code.allSatisfy(\.isWhitespace) { result.append(SummarySegment(text: code, isCode: true)) }
            } else if let last = result.last, !last.isCode {
                result[result.count - 1].text = collapsed(last.text + segment.text)
            } else {
                result.append(SummarySegment(text: collapsed(segment.text), isCode: false))
            }
        }
        if let first = result.first, !first.isCode {
            result[0].text = String(first.text.drop { $0 == " " })
        }
        if let last = result.last, !last.isCode {
            result[result.count - 1].text = String(last.text.reversed().drop { $0 == " " }.reversed())
        }
        return result.filter { !$0.text.isEmpty }
    }

    private static func collapsed(_ text: String) -> String {
        text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }

    /// Images, `![alt](address)` and `![alt][label]`, outside code spans and escapes. Foundation keeps no mark of an
    /// image inside a link, such as a badge, so images go before the text is parsed.
    private static func withoutImages(_ markdown: String) -> String {
        markdown.replacingOccurrences(of: kept + "|!\\[[^\\]]*\\]" + target, with: "$1$3", options: .regularExpression)
    }

    /// Links, `[text](address)` and `[text][label]`, outside code spans and escapes, as their text. Foundation keeps
    /// no mark of a code span or emphasis inside a link, so links go before the text is parsed.
    private static func withoutLinks(_ markdown: String) -> String {
        markdown.replacingOccurrences(of: kept + "|\\[([^\\]]*)\\]" + target, with: "$1$3$4",
                                      options: .regularExpression)
    }

    /// Code spans (group 1) and backslash escapes (group 3), which the patterns keep as they are.
    private static let kept = "((`+)[\\s\\S]*?\\2)|(\\\\[\\s\\S])"

    /// A link's or an image's address, or its label.
    private static let target = "(?:\\([^)]*\\)|\\[[^\\]]*\\])"

    private static func withoutTags(_ text: String) -> String {
        text.replacingOccurrences(of: "<[A-Za-z/!?][^<>]*>", with: "", options: .regularExpression)
    }

    /// The character references an HTML block's text is likely to hold, `&amp;` last so that it can't make another.
    private static let references = [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'"),
                                     ("&nbsp;", " "), ("&amp;", "&")]

    private static func decoded(_ text: String) -> String {
        references.reduce(text) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
    }
}

/// Segments written out as a summary, with where its sentences end and where it may be cut. A code span is written
/// as in Markdown, and a backtick outside one with a backslash before it.
private struct WrittenSummary {
    private(set) var characters: [Character] = []
    private var isCode: [Bool] = []
    private var codeSpans: [Range<Int>] = []

    init(_ segments: [SummarySegment]) {
        for segment in segments {
            let start = characters.count
            if segment.isCode {
                characters += Self.codeSpan(segment.text)
                codeSpans.append(start..<characters.count)
            } else {
                characters += segment.text.replacingOccurrences(of: "`", with: "\\`")
            }
            isCode += Array(repeating: segment.isCode, count: characters.count - start)
        }
    }

    var count: Int { characters.count }

    func prefix(_ length: Int) -> String {
        String(characters.prefix(length))
    }

    /// Offsets just after each sentence's end: a `.`, `!` or `?` outside code, with any closing quotes and brackets
    /// after it, where the text ends or a space follows and then a capital letter, a digit, an opening quote or
    /// bracket, or a code span. The last `.` of "e.g." or "i.e." ends no sentence.
    var sentenceEnds: [Int] {
        var ends: [Int] = []
        for index in characters.indices where !isCode[index] && ".!?".contains(characters[index]) {
            if characters[index] == ".", endsAbbreviation(at: index) { continue }
            var end = index + 1
            while end < count, !isCode[end], "\"'”’)]".contains(characters[end]) { end += 1 }
            if end == count {
                ends.append(end)
                continue
            }
            guard characters[end] == " ", !isCode[end], end + 1 < count else { continue }
            let next = characters[end + 1]
            if isCode[end + 1] || next.isUppercase || next.isNumber || "\"'“‘([".contains(next) {
                ends.append(end)
            }
        }
        return ends
    }

    /// Offsets of the spaces outside code spans.
    var spaces: [Int] {
        characters.indices.filter { characters[$0] == " " && !isCode[$0] }
    }

    /// A cut at `offset`, moved back to the start of a code span it would fall in, or to before an escaped backtick
    /// it would split.
    func cut(before offset: Int) -> Int {
        if let span = codeSpans.first(where: { $0.contains(offset) && $0.lowerBound > 0 }) { return span.lowerBound }
        if offset > 0, offset < count, characters[offset - 1] == "\\", characters[offset] == "`" { return offset - 1 }
        return offset
    }

    private func endsAbbreviation(at index: Int) -> Bool {
        let start = characters[..<index].lastIndex(of: " ").map { $0 + 1 } ?? 0
        let word = String(characters[start..<index]).drop { !$0.isLetter }.lowercased()
        return word == "e.g" || word == "i.e"
    }

    /// A code span in Markdown: fenced by one more backtick than the longest run of them it holds, and padded with a
    /// space at each end where it starts or ends with a backtick, or starts and ends with a space.
    private static func codeSpan(_ code: String) -> String {
        var longest = 0
        var run = 0
        for character in code {
            run = character == "`" ? run + 1 : 0
            longest = max(longest, run)
        }
        let fence = String(repeating: "`", count: longest + 1)
        let isPadded = code.hasPrefix("`") || code.hasSuffix("`") || (code.hasPrefix(" ") && code.hasSuffix(" "))
        let padding = isPadded ? " " : ""
        return fence + padding + code + padding + fence
    }
}

/// The blocks of a Markdown text, in order: headings, and blocks that give text. Code blocks, tables, thematic
/// breaks, link reference definitions and HTML comments are passed over.
private struct BlockReader {
    enum Block {
        case heading([SummarySegment])
        case text([SummarySegment])
    }

    let lines: [String]
    var index = 0

    mutating func next() -> Block? {
        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                index += 1
            } else if Self.indent(of: line) >= 4 {
                // An indented code block, up to the next line that is neither indented as much nor blank.
                while index < lines.count, Self.indent(of: lines[index]) >= 4 || Self.isBlank(lines[index]) {
                    index += 1
                }
            } else if let fence = Self.fence(trimmed) {
                index += 1
                while index < lines.count, !Self.closes(lines[index], fence: fence) { index += 1 }
                index += 1
            } else if trimmed.hasPrefix("<!--") {
                while index < lines.count, !lines[index].contains("-->") { index += 1 }
                index += 1
            } else if let heading = Self.atxHeading(trimmed) {
                index += 1
                return .heading(SummarySegment.parsingInline(heading))
            } else if Self.isThematicBreak(line) || Self.isLinkReferenceDefinition(trimmed) {
                index += 1
            } else if Self.isHTMLBlockStart(trimmed) {
                let segments = SummarySegment.parsingHTML(collectBlock().joined(separator: "\n"))
                if Self.isHTMLHeading(trimmed) { return .heading(segments) }
                if !segments.isEmpty { return .text(segments) }
            } else if trimmed.hasPrefix(">") {
                var quote = collectBlock().map(Self.withoutQuoteMarkers)
                // A GitHub alert's marker, such as "[!NOTE]", isn't text.
                if quote.first?.range(of: "^\\[![A-Za-z]+\\]\\s*$", options: .regularExpression) != nil {
                    quote.removeFirst()
                }
                return .text(SummarySegment.parsingInline(quote.joined(separator: "\n")))
            } else if let item = Self.listItemText(line) {
                index += 1
                var itemLines = [item]
                while index < lines.count {
                    let next = lines[index].trimmingCharacters(in: .whitespaces)
                    if next.isEmpty || Self.listItemText(lines[index]) != nil || Self.interruptsParagraph(lines[index]) {
                        break
                    }
                    itemLines.append(next)
                    index += 1
                }
                return .text(SummarySegment.parsingInline(itemLines.joined(separator: "\n")))
            } else {
                return paragraph()
            }
        }
        return nil
    }

    /// A paragraph, or the heading a setext underline makes of it; a table is passed over.
    private mutating func paragraph() -> Block? {
        var collected = [lines[index].trimmingCharacters(in: .whitespaces)]
        index += 1
        while index < lines.count {
            let next = lines[index].trimmingCharacters(in: .whitespaces)
            if next.isEmpty { break }
            if Self.isSetextUnderline(lines[index]) {
                index += 1
                return .heading(SummarySegment.parsingInline(collected.joined(separator: "\n")))
            }
            if collected.count == 1, Self.isTableDelimiterRow(next) {
                while index < lines.count, !Self.isBlank(lines[index]) { index += 1 }
                return self.next()
            }
            if Self.interruptsParagraph(lines[index]) || Self.listItemText(lines[index]) != nil { break }
            collected.append(next)
            index += 1
        }
        return .text(SummarySegment.parsingInline(collected.joined(separator: "\n")))
    }

    /// The lines from here up to the next blank line.
    private mutating func collectBlock() -> [String] {
        var block: [String] = []
        while index < lines.count, !Self.isBlank(lines[index]) {
            block.append(lines[index])
            index += 1
        }
        return block
    }

    private static func isBlank(_ line: String) -> Bool {
        line.allSatisfy(\.isWhitespace)
    }

    private static func indent(of line: String) -> Int {
        var width = 0
        for character in line {
            if character == " " {
                width += 1
            } else if character == "\t" {
                width += 4
            } else {
                break
            }
        }
        return width
    }

    private static func fence(_ trimmed: String) -> (character: Character, length: Int)? {
        guard let first = trimmed.first, first == "`" || first == "~" else { return nil }
        let length = trimmed.prefix { $0 == first }.count
        guard length >= 3 else { return nil }
        if first == "`", trimmed.dropFirst(length).contains("`") { return nil }
        return (first, length)
    }

    private static func closes(_ line: String, fence: (character: Character, length: Int)) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        return trimmed.count >= fence.length && trimmed.allSatisfy { $0 == fence.character }
    }

    /// An ATX heading's text, without its `#` marks.
    private static func atxHeading(_ trimmed: String) -> String? {
        let marks = trimmed.prefix { $0 == "#" }.count
        guard (1...6).contains(marks) else { return nil }
        let rest = trimmed.dropFirst(marks)
        guard rest.isEmpty || rest.first == " " || rest.first == "\t" else { return nil }
        var text = rest.trimmingCharacters(in: .whitespaces)
        // A closing run of `#` marks, after a space, isn't part of the heading.
        if let closing = text.range(of: "(^|\\s)#+$", options: .regularExpression) {
            text = String(text[..<closing.lowerBound]).trimmingCharacters(in: .whitespaces)
        }
        return text
    }

    /// Only spaces or tabs may stand among and around the marks, as the page's converter reads a thematic break.
    private static func isThematicBreak(_ line: String) -> Bool {
        let marks = line.filter { $0 != " " && $0 != "\t" }
        guard let first = marks.first, "*-_".contains(first), marks.count >= 3 else { return false }
        return marks.allSatisfy { $0 == first }
    }

    private static func isLinkReferenceDefinition(_ trimmed: String) -> Bool {
        trimmed.range(of: "^\\[[^\\]]+\\]:\\s*\\S", options: .regularExpression) != nil
    }

    private static func isHTMLBlockStart(_ trimmed: String) -> Bool {
        trimmed.range(of: "^<(/?[A-Za-z][A-Za-z0-9-]*(\\s|/?>|$)|[!?])", options: .regularExpression) != nil
    }

    private static func isHTMLHeading(_ trimmed: String) -> Bool {
        trimmed.range(of: "^<h[1-6](\\s|>)", options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static func withoutQuoteMarkers(_ line: String) -> String {
        var rest = Substring(line.trimmingCharacters(in: .whitespaces))
        while rest.first == ">" {
            rest = rest.dropFirst()
            if rest.first == " " { rest = rest.dropFirst() }
        }
        return String(rest)
    }

    /// A list item's text on its first line, without its marker, or nil for a line that starts no item. Only a space
    /// or a tab may follow the marker, as the page's converter reads a list item.
    private static func listItemText(_ line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: CharacterSet(charactersIn: " \t"))
        guard let marker = trimmed.range(of: "^([-+*]|[0-9]{1,9}[.)])([ \\t]+|$)", options: .regularExpression) else {
            return nil
        }
        return String(trimmed[marker.upperBound...])
    }

    /// Only spaces or tabs may stand around the marks, as the page's converter reads a setext underline.
    private static func isSetextUnderline(_ line: String) -> Bool {
        let marks = line.trimmingCharacters(in: CharacterSet(charactersIn: " \t"))
        guard let first = marks.first, first == "=" || first == "-" else { return false }
        return marks.allSatisfy { $0 == first }
    }

    private static func isTableDelimiterRow(_ trimmed: String) -> Bool {
        trimmed.contains("|") && trimmed.contains("-") && trimmed.allSatisfy { "|:- \t".contains($0) }
    }

    /// A line that ends a paragraph: a heading, a code fence, a thematic break, a block quote or an HTML block.
    private static func interruptsParagraph(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        return atxHeading(trimmed) != nil || fence(trimmed) != nil || isThematicBreak(line) || trimmed.hasPrefix(">")
            || isHTMLBlockStart(trimmed)
    }
}

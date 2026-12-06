import Foundation
import ViewerWindowContract

/// A folder's page as a Markdown text, written from viewer-window#14.2's words alone.
nonisolated enum PageDocumentOracle {
    static let escaped: Set<Character> = ["\\", "`", "*", "_", "[", "]", "<", ">", "&", "~", "|", "#"]

    /// Whether the character at `i` is the `:` of an `http://` or `https://`, or the `.` of a `www.`, so that a bare
    /// address would start there (viewer-window#14.2).
    static func startsBareAddress(_ chars: [Character], at i: Int) -> Bool {
        func before(_ word: String) -> Bool {
            let w = Array(word)
            return i >= w.count && Array(chars[(i - w.count)..<i]) == w
        }
        if chars[i] == ":" { return i + 2 < chars.count && chars[i + 1] == "/" && chars[i + 2] == "/" && (before("http") || before("https")) }
        if chars[i] == "." { return before("www") }
        return false
    }

    /// A backslash before each of `\ ` * _ [ ] < > & ~ | #` of a name or a path, and before the `:` of each `http://`
    /// and `https://` and the `.` of each `www.`.
    static func escapeName(_ text: String) -> String {
        let chars = Array(text)
        var out = ""
        for (i, c) in chars.enumerated() {
            if escaped.contains(c) || startsBareAddress(chars, at: i) { out.append("\\") }
            out.append(c)
        }
        return out
    }

    /// A line, or what the folder is for: code spans and escaped backticks are kept; elsewhere as a name, and with a
    /// backslash before a `-`, `+` or `=` at the start, or before a `.` or `)` after digits there.
    static func escapeLine(_ text: String) -> String {
        let chars = Array(text)
        var out = ""
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c == "\\", i + 1 < chars.count, chars[i + 1] == "`" {
                out += "\\`"; i += 2
            } else if c == "`" {
                var n = 0
                while i + n < chars.count, chars[i + n] == "`" { n += 1 }
                // The closing run of the same length.
                var j = i + n
                var close: Int?
                while j < chars.count {
                    if chars[j] == "`" {
                        var m = 0
                        while j + m < chars.count, chars[j + m] == "`" { m += 1 }
                        if m == n { close = j + m; break }
                        j += m
                    } else { j += 1 }
                }
                if let close { out += String(chars[i..<close]); i = close }
                else { out += String(repeating: "\\`", count: n); i += n }
            } else {
                if escaped.contains(c) || startsBareAddress(chars, at: i) { out.append("\\") }
                out.append(c); i += 1
            }
        }
        return escapeStart(out)
    }

    private static func escapeStart(_ text: String) -> String {
        guard let first = text.first else { return text }
        if "-+=".contains(first) { return "\\" + text }
        var digits = 0
        for c in text { if c.isASCII, c.isNumber { digits += 1 } else { break } }
        if digits > 0 {
            let chars = Array(text)
            if digits < chars.count, chars[digits] == "." || chars[digits] == ")" {
                return String(chars[0..<digits]) + "\\" + String(chars[digits...])
            }
        }
        return text
    }

    /// Every character but ASCII letters, digits, `-`, `.`, `_` and `~` percent-encoded.
    static func address(_ name: String) -> String {
        var out = ""
        for byte in name.utf8 {
            let c = Character(UnicodeScalar(byte))
            if byte < 128, c.isASCII, (c.isLetter || c.isNumber || "-._~".contains(c)) { out.append(c) }
            else { out += String(format: "%%%02X", byte) }
        }
        return out
    }

    static func text(_ page: ViewerFolderPage) -> String {
        var blocks = ["# " + escapeName(page.relativePath)]
        if let purpose = page.purpose, !purpose.isEmpty { blocks.append(escapeLine(purpose)) }
        func item(_ e: ViewerFolderEntry) -> String {
            let link = e.isFolder
                ? "- [" + escapeName(e.name) + "/](./" + address(e.name) + "/)"
                : "- [" + escapeName(e.name) + "](./" + address(e.name) + ")"
            return e.summary.isEmpty ? link : link + "\\\n  " + escapeLine(e.summary)
        }
        let files = page.entries.filter { !$0.isFolder }, folders = page.entries.filter(\.isFolder)
        if !files.isEmpty { blocks.append("## Files"); blocks.append(files.map(item).joined(separator: "\n")) }
        if !folders.isEmpty { blocks.append("## Folders"); blocks.append(folders.map(item).joined(separator: "\n")) }
        return blocks.joined(separator: "\n\n") + "\n"
    }
}

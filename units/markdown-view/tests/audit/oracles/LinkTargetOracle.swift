import Foundation
import MarkdownViewContract

/// A slow reference for markdown-view#4.1, written from the clause alone. Percent-escapes are decoded before the
/// path is split at `/`.
nonisolated enum LinkTargetOracle {
    static func target(href: String, documentPath: String) -> MarkdownLinkTarget {
        let trimmed = href.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .ignored }
        if let scheme = scheme(of: trimmed) {
            if ["http", "https", "mailto"].contains(scheme.lowercased()), let url = URL(string: trimmed) { return .external(url) }
            return .ignored
        }
        if trimmed.hasPrefix("//") || trimmed.hasPrefix("#") { return .ignored }
        var path = trimmed
        if let cut = path.firstIndex(where: { $0 == "#" || $0 == "?" }) { path = String(path[..<cut]) }
        if path.isEmpty { return .ignored }
        guard let decoded = percentDecode(path) else { return .ignored }
        var stack: [String] = []
        if !decoded.hasPrefix("/") {
            stack = documentPath.split(separator: "/", omittingEmptySubsequences: true).dropLast().map(String.init)
        }
        for name in decoded.split(separator: "/", omittingEmptySubsequences: false) {
            switch name {
            case "", ".": continue
            case "..":
                if stack.isEmpty { return .ignored }
                stack.removeLast()
            default: stack.append(String(name))
            }
        }
        return stack.isEmpty ? .ignored : .localFile(stack.joined(separator: "/"))
    }

    private static func scheme(of s: String) -> String? {
        guard let colon = s.firstIndex(of: ":") else { return nil }
        let head = s[..<colon]
        guard let first = head.first, first.isASCII, first.isLetter else { return nil }
        for c in head where !(c.isASCII && (c.isLetter || c.isNumber || c == "+" || c == "-" || c == ".")) { return nil }
        return String(head)
    }

    private static func percentDecode(_ s: String) -> String? {
        var bytes: [UInt8] = []
        let input = Array(s.utf8)
        var i = 0
        while i < input.count {
            if input[i] == UInt8(ascii: "%") {
                guard i + 2 < input.count else { return nil }
                guard let h = hex(input[i + 1]), let l = hex(input[i + 2]) else { return nil }
                bytes.append(UInt8(h * 16 + l))
                i += 3
            } else {
                bytes.append(input[i])
                i += 1
            }
        }
        return String(bytes: bytes, encoding: .utf8)
    }

    private static func hex(_ b: UInt8) -> Int? {
        switch b {
        case 48...57: return Int(b) - 48
        case 65...70: return Int(b) - 55
        case 97...102: return Int(b) - 87
        default: return nil
        }
    }
}

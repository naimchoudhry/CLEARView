// clear-implements: markdown-view#4.1
// clear-implements: web-content-safety#2.3
import Foundation
import MarkdownViewContract

/// Where a link leads, worked out from its address as written, never from the page's resolved `href` (which stops
/// at the host's root instead of refusing to climb above it).
nonisolated enum MarkdownLinkTargets {
    static func target(forHref href: String, inDocumentAt documentPath: String) -> MarkdownLinkTarget {
        let address = href.trimmingCharacters(in: .whitespacesAndNewlines)
        if let scheme = scheme(of: address) {
            guard ["http", "https", "mailto"].contains(scheme.lowercased()), let url = URL(string: address) else {
                return .ignored
            }
            return .external(url)
        }
        guard !address.hasPrefix("//") else { return .ignored }
        let path = address.prefix(while: { $0 != "#" && $0 != "?" })
        guard !path.isEmpty, let decoded = path.removingPercentEncoding else { return .ignored }
        var names = decoded.hasPrefix("/") ? [] : documentPath.split(separator: "/").dropLast().map(String.init)
        for name in decoded.split(separator: "/", omittingEmptySubsequences: false) {
            switch name {
            case "", ".":
                continue
            case "..":
                guard !names.isEmpty else { return .ignored }  // climbs above the opened folder
                names.removeLast()
            default:
                names.append(String(name))
            }
        }
        return names.isEmpty ? .ignored : .localFile(names.joined(separator: "/"))
    }

    /// A letter, then letters, digits, `+`, `-` or `.`, then `:`.
    private static func scheme(of address: String) -> String? {
        guard let colon = address.firstIndex(of: ":") else { return nil }
        let name = address[..<colon]
        guard let first = name.first, first.isASCII, first.isLetter,
              name.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "+-.".contains($0)) })
        else { return nil }
        return String(name)
    }
}

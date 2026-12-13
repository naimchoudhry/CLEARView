import Foundation

/// The ids markdown-view#4.4 gives headings, worked out from the clause alone: its text, trimmed of white space at either
/// end, in lower case, less every character that isn't a letter, a digit, white space, "-" or "_", with each white
/// space character made "-"; and, when an earlier heading got the same one, "-1" added, then "-2", and so on.
nonisolated enum HeadingIDOracle {
    static func slug(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var out = ""
        for character in trimmed {
            if character.isWhitespace { out.append("-") }
            else if character.isLetter || character.isNumber || character == "-" || character == "_" { out.append(character) }
        }
        return out
    }

    /// The ids of headings with these texts, none of which was given an id in the document.
    static func ids(forHeadingTexts texts: [String]) -> [String] {
        var seen: [String: Int] = [:]
        return texts.map { text in
            let base = slug(text)
            let count = seen[base, default: 0]
            seen[base] = count + 1
            return count == 0 ? base : "\(base)-\(count)"
        }
    }
}

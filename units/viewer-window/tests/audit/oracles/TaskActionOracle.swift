import Foundation
import ViewerWindowContract
import EvidenceContract

/// Slow, obviously correct readings of 16.25 and 16.26, written from the clauses alone.
nonisolated enum TaskActionOracle {
    /// 16.25's button and menu titles.
    static func title(_ kind: EvidenceTaskActionKind) -> String? {
        switch kind {
        case .approve: "Approve…"
        case .pass: "Passed…"
        case .fail: "Failed…"
        case .renew: "Renew…"
        case .sign: "Sign…"
        case .run: "Run…"
        case .other: nil
        }
    }

    private static let plain = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@%+=:,./#_-")

    /// 16.26: an argument as it is when it isn't empty, holds only the ASCII letters and digits and `@%+=:,./#_-`, and
    /// doesn't start with `#` or `=`; otherwise between single quotes, with each `'` written `'\''`.
    static func word(_ argument: String) -> String {
        let isPlain = !argument.isEmpty && argument.unicodeScalars.allSatisfy { $0.isASCII && plain.contains(Character($0)) }
            && !argument.hasPrefix("#") && !argument.hasPrefix("=")
        if isPlain { return argument }
        var out = "'"
        for character in argument.unicodeScalars {
            out += character == "'" ? "'\\''" : String(character)
        }
        return out + "'"
    }

    static func commandLine(_ arguments: [String]) -> String {
        ([ "clear/bin/clear" ] + arguments.map(word)).joined(separator: " ")
    }

    /// The words a POSIX shell reads from `line`, for lines made of unquoted words, single-quoted pieces and a backslash
    /// before a single quote only: what `commandLine` should round-trip through. Returns nil when the line holds
    /// anything else a shell would treat specially (another backslash, a double quote, an unquoted special character, or
    /// an unterminated quote).
    static func shellWords(_ line: String) -> [String]? {
        var words: [String] = []
        var current: String?
        var inQuote = false
        let special = Set(" \t\n\"$`&|;<>()*?[]{}~!")
        let characters = Array(line)
        var i = 0
        while i < characters.count {
            let c = characters[i]
            if inQuote {
                if c == "'" { inQuote = false } else { current = (current ?? "") + String(c) }
            } else if c == "'" {
                inQuote = true
                current = current ?? ""
            } else if c == "\\" {
                guard i + 1 < characters.count, characters[i + 1] == "'" else { return nil }
                current = (current ?? "") + "'"
                i += 1
            } else if c == " " {
                if let word = current { words.append(word); current = nil }
            } else if special.contains(c) {
                return nil
            } else {
                current = (current ?? "") + String(c)
            }
            i += 1
        }
        if inQuote { return nil }
        if let word = current { words.append(word) }
        return words
    }

    /// 16.26's confirmation for an action of a known kind, of a task whose what is `what` and whose why is `why`, in the folder named `folder`.
    static func confirmation(_ action: EvidenceTaskAction, what: String, why: String = "", folder: String) -> ViewerTaskConfirmation? {
        let text: String
        let button: String
        var detail: String?
        switch action.kind {
        case .approve:
            text = "CLEARView will run this in \(folder). It records your approval."
            button = "Approve"
        case .pass:
            text = "CLEARView will run this in \(folder), with your note after it. It records that the hand check passed."
            button = "Record Pass"
        case .fail:
            text = "CLEARView will run this in \(folder), with your note after it. It records that the hand check failed: say what you saw."
            button = "Record Failure"
        case .renew:
            text = "CLEARView will run this in \(folder). It renews, with one record, the hand checks that the finding named in the command clears."
            button = "Renew"
        case .sign:
            text = "CLEARView will run this in \(folder). It records your approval of the delta, and of the files it names, as they are now, with your name, as git's user.name gives it."
            button = "Sign"
            detail = why
        case .run:
            text = "CLEARView will run this in \(folder). It runs the evidence and records the report, which can take a few minutes."
            button = "Run"
        case .other:
            return nil
        }
        return ViewerTaskConfirmation(title: what, text: action.times ? text + timesSentence : text, command: commandLine(action.arguments), confirmTitle: button,
                                      note: action.note, detail: detail)
    }

    /// 16.26: what the text of an action with times ends with.
    static let timesSentence = " It also records, in UTC, when this sheet appeared and when you confirm it."

    /// 16.9 and 16.27: the last 20 lines of `output`, one per line.
    static func lastLines(_ output: String, _ count: Int = 20) -> String {
        let lines = output.components(separatedBy: "\n")
        return lines.suffix(count).joined(separator: "\n")
    }
}

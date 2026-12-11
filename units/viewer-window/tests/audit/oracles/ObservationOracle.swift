import Foundation
import ViewerWindowContract
import EvidenceContract

/// Slow, obviously correct readings of viewer-window#15.19 and #15.20, written from the clauses alone.
nonisolated enum ObservationOracle {
    /// 15.20: the auditor's observation of `clause` in `text`: the heading of the first line that reads `## C pass` or
    /// `## C fail`, and the lines after it, up to the next line that starts `## ` or the end, without the blank lines, those that hold
    /// nothing but spaces and tabs, at either end.
    static func observation(_ clause: String, in text: String) -> ViewerClauseObservation? {
        let lines = text.components(separatedBy: "\n")
        func trimmed(_ line: String) -> String {
            var scalars = Substring(line)
            while let last = scalars.last, last == " " || last == "\t" { scalars.removeLast() }
            return String(scalars)
        }
        guard let at = lines.firstIndex(where: { trimmed($0) == "## \(clause) pass" || trimmed($0) == "## \(clause) fail" }) else { return nil }
        var body: [String] = []
        for line in lines[(at + 1)...] {
            if line.hasPrefix("## ") { break }
            body.append(line)
        }
        func blank(_ line: String) -> Bool { line.allSatisfy { $0 == " " || $0 == "\t" } }
        while let first = body.first, blank(first) { body.removeFirst() }
        while let last = body.last, blank(last) { body.removeLast() }
        return ViewerClauseObservation(heading: String(trimmed(lines[at]).dropFirst(3)), text: body.joined(separator: "\n"))
    }

    /// 15.19: what a clause's row shows of its check on the built product, or nil.
    static func label(_ clause: EvidenceClause) -> ViewerProductCheckLabel? {
        guard let check = clause.result?.productCheck else { return nil }
        if let by = check.checkedBy {
            switch by {
            case .person:
                return ViewerProductCheckLabel(text: "By hand", help: "Checked by a person on the built product", symbol: "hand.point.up.left", observation: nil)
            case .auditor:
                let file = check.observation
                let help = file.map { "Observed by the auditor on the built product, in \($0). Click to see the observation." }
                    ?? "Observed by the auditor on the built product"
                return ViewerProductCheckLabel(text: "Observed", help: help, symbol: "eye", observation: file)
            case .other(let word):
                return ViewerProductCheckLabel(text: "By \(word)", help: "Checked by \(word) on the built product", symbol: "circle", observation: nil)
            }
        }
        guard let waits = check.waitsFor else { return nil }
        let who: String
        switch waits {
        case .person: who = "a person"
        case .auditor: who = "the auditor"
        case .other(let word): who = word
        }
        return ViewerProductCheckLabel(text: "Waits for \(who)", help: "Not checked on the built product yet: it waits for \(who)", symbol: "hourglass", observation: nil)
    }
}

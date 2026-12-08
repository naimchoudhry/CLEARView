import Foundation
import Testing
import HelpContract
import Help

// help#2.8: the Keyboard Shortcuts section lists the sidebar's arrow keys.

/// The cells of each Markdown table row in `markdown`, header and separator rows left out, with the code and emphasis
/// marks (backticks, asterisks) taken out of each cell.
private func keyTableRows(_ markdown: String) -> [[String]] {
    var rows: [[String]] = []
    for line in markdown.components(separatedBy: "\n") {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("|") else { continue }
        var cells = trimmed.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        cells.removeFirst()
        if cells.last == "" { cells.removeLast() }
        let isSeparator = !cells.isEmpty && cells.allSatisfy { !$0.isEmpty && $0.allSatisfy { "-: ".contains($0) } }
        if !isSeparator {
            rows.append(cells.map { $0.replacingOccurrences(of: "`", with: "").replacingOccurrences(of: "*", with: "") })
        }
    }
    return rows
}

/// The words a row says besides its keys: the text of its cells other than the first holding `keys`, in lower case with
/// white space runs as single spaces.
private func description(_ row: [String], keys: String) -> String {
    guard let keyCell = row.firstIndex(where: { $0.contains(keys) }) else { return "" }
    let text = row.indices.filter { $0 != keyCell }.map { row[$0] }.joined(separator: " ").lowercased()
    return text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
}

/// Whether the row's description (see `description`) holds every one of `words`.
private func says(_ row: [String], keys: String, _ words: [String]) -> Bool {
    let text = description(row, keys: keys)
    return words.allSatisfy { text.contains($0) }
}

private let upDownKeys = [
    "↑ or ↓, after a click in the sidebar",
    "↑ or ↓, after a click in the results",
    "↑ or ↓, after a click in the Evidence list",
]

// clear-clause: help#2.8
@Test("help#2.8: a table row for each of the Up and Down keys of the sidebar, the results and the Evidence list, saying the row above or below")
func upDownRows() {
    let markdown = HelpUnit.guideSection(id: "shortcuts")?.markdown ?? ""
    let rows = keyTableRows(markdown)
    #expect(!rows.isEmpty, "clause 2.8: expected the Keyboard Shortcuts section to hold a Markdown table, got no table rows in \(markdown.count) characters")
    for keys in upDownKeys {
        let matching = rows.filter { $0.contains { $0.contains(keys) } }
        #expect(!matching.isEmpty, "clause 2.8: expected a table row holding \"\(keys)\", got none in \(rows)")
        #expect(matching.isEmpty || matching.contains { says($0, keys: keys, ["above or below"]) }, "clause 2.8: expected the row for \"\(keys)\" to say \"above or below\" in another cell, got \(matching)")
    }
}

// clear-clause: help#2.8
@Test("help#2.8: two table rows hold \"→ or ←\": one says open, close and folder, the other open, close and spec or clause")
func rightLeftRows() {
    let markdown = HelpUnit.guideSection(id: "shortcuts")?.markdown ?? ""
    let rows = keyTableRows(markdown)
    let keys = "→ or ←"
    let matching = rows.filter { $0.contains { $0.contains(keys) } }
    #expect(matching.count == 2, "clause 2.8: expected two table rows holding \"→ or ←\", got \(matching.count): \(matching)")
    guard matching.count == 2 else { return }
    let folder = ["open", "close", "folder"], specOrClause = ["open", "close", "spec or clause"]
    let ok = (says(matching[0], keys: keys, folder) && says(matching[1], keys: keys, specOrClause))
        || (says(matching[1], keys: keys, folder) && says(matching[0], keys: keys, specOrClause))
    #expect(ok, "clause 2.8: expected one row saying \(folder) and the other saying \(specOrClause), got \(matching.map { description($0, keys: keys) })")
}

// clear-clause: help#2.8
@Test("help#2.8: the three Up and Down rows are three rows, each of its own")
func upDownRowsAreDistinct() {
    let rows = keyTableRows(HelpUnit.guideSection(id: "shortcuts")?.markdown ?? "")
    let found = upDownKeys.map { keys in rows.firstIndex { $0.contains { $0.contains(keys) } } }
    #expect(!found.contains(nil) && Set(found.compactMap { $0 }).count == 3, "clause 2.8: expected three different rows for the three Up and Down lists, got row numbers \(found) in \(rows)")
}

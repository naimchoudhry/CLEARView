import Foundation
import Testing
import HelpContract
import Help

// help#2.10: the guide's Windows section says what File ▸ Open Worktree lists and does.

private func windowsMarkdown() -> String { HelpUnit.guideSection(id: "windows")?.markdown ?? "" }

/// The items of `markdown`: each list item (a line starting with "-", "*", "+" or "1." and the lines that continue it,
/// indented or not) and each other run of lines, ended by a blank line, a heading or a table row. The section is a list
/// without blank lines between its items, so items are told apart by their markers, never by blank lines.
private func items(of markdown: String) -> [String] {
    var items: [String] = []
    var current: [String] = []
    func flush() { if !current.isEmpty { items.append(current.joined(separator: " ")); current = [] } }
    for line in markdown.components(separatedBy: "\n") {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        let isMarker = trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("+ ")
            || trimmed.range(of: #"^\d+[.)] "#, options: .regularExpression) != nil
        if trimmed.isEmpty || trimmed.hasPrefix("#") || trimmed.hasPrefix("|") { flush(); continue }
        if isMarker { flush() }
        current.append(trimmed)
    }
    flush()
    return items
}

/// The items of the Windows section that hold `text`, ignoring case.
private func items(holding text: String) -> [String] {
    items(of: windowsMarkdown()).filter { $0.range(of: text, options: .caseInsensitive) != nil }
}

private func holds(_ item: String, _ words: [String]) -> Bool {
    words.allSatisfy { item.range(of: $0, options: .caseInsensitive) != nil }
}

// clear-clause: help#2.10
@Test("help#2.10: example: the Windows section holds \"File ▸ Open Worktree\", \"worktree\" and \"main checkout\"")
func windowsSectionNamesOpenWorktree() {
    let section = HelpUnit.guideSection(id: "windows")
    #expect(section != nil, "clause 2.10: expected a guide section with id \"windows\", got none")
    let markdown = section?.markdown ?? ""
    for text in ["File ▸ Open Worktree", "worktree", "main checkout"] {
        #expect(markdown.contains(text), "clause 2.10: expected the Windows section's Markdown to hold \(text.debugDescription), got \(markdown.count) characters without it")
    }
}

// clear-clause: help#2.10
@Test("help#2.10: the item naming File ▸ Open Worktree says it lists the worktrees of the folder's git repository and opens the one chosen in a new window")
func windowsSectionSaysWhatOpenWorktreeDoes() {
    let found = items(holding: "File ▸ Open Worktree")
    #expect(!found.isEmpty, "clause 2.10: expected an item of the Windows section naming \"File ▸ Open Worktree\", got none in \(items(of: windowsMarkdown()))")
    #expect(found.contains { holds($0, ["worktrees", "repository", "new window"]) }, "clause 2.10: expected the item naming \"File ▸ Open Worktree\" itself to say it lists the \"worktrees\" of the folder's git \"repository\" and opens the one chosen in a \"new window\", got \(found)")
}

// clear-clause: help#2.10
@Test("help#2.10: the item about the main checkout says a worktree that isn't a CLEAR project lists the main checkout's Evidence and Tasks, for reading")
func windowsSectionSaysNonProjectWorktreeShowsMainCheckout() {
    let found = items(holding: "main checkout")
    #expect(!found.isEmpty, "clause 2.10: expected an item of the Windows section naming the \"main checkout\", got none in \(items(of: windowsMarkdown()))")
    #expect(found.contains { holds($0, ["worktree", "main checkout", "CLEAR project", "Evidence", "Tasks", "read"]) }, "clause 2.10: expected the item naming the \"main checkout\" itself to say that a \"worktree\" that isn't a \"CLEAR project\" lists its main checkout's \"Evidence\" and \"Tasks\", for \"read\"ing, got \(found)")
}

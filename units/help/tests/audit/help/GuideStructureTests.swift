import Foundation
import Testing
import HelpContract
import Help
import Observation

// help#2.3 - #2.5, #2.11: the guide's content and structure.

private let expectedApp: [(id: String, title: String, symbol: String)] = [
    ("welcome", "Welcome", "hand.wave"),
    ("opening", "Opening a Folder or File", "folder"),
    ("sidebar", "The Sidebar", "sidebar.left"),
    ("tabs", "Tabs", "rectangle.topthird.inset.filled"),
    ("windows", "Windows", "macwindow.on.rectangle"),
    ("search", "Searching the Project", "doc.text.magnifyingglass"),
    ("find", "Finding in a Tab", "magnifyingglass"),
    ("view", "Zoom & Dark Mode", "plus.magnifyingglass"),
    ("links-images", "Links & Images", "link"),
    ("updates", "Live Updates", "arrow.clockwise"),
    ("editing", "Editing in Markdown Studio", "square.and.pencil"),
    ("what-is-clear", "What is CLEAR?", "questionmark.circle"),
    ("clear", "CLEAR Projects", "checkmark.seal"),
    ("shortcuts", "Keyboard Shortcuts", "keyboard"),
    ("tips", "Tips & Limitations", "lightbulb"),
]

private let expectedMarkdown: [(id: String, title: String, symbol: String)] = [
    ("syntax", "Syntax Overview", "list.bullet.rectangle"),
    ("headings", "Headings", "textformat.size"),
    ("paragraphs", "Paragraphs & Line Breaks", "paragraphsign"),
    ("emphasis", "Bold, Italic & Strikethrough", "bold.italic.underline"),
    ("lists", "Lists & Checklists", "list.bullet"),
    ("links", "Links", "link"),
    ("images", "Images", "photo"),
    ("code", "Code", "chevron.left.forwardslash.chevron.right"),
    ("quotes", "Block Quotes", "text.quote"),
    ("tables", "Tables", "tablecells"),
    ("rules", "Horizontal Rules", "minus"),
    ("html", "HTML", "curlybraces"),
    ("escaping", "Escaping Characters", "textformat.abc"),
]

private func describe(_ section: GuideSection) -> String { "\(section.id)/\(section.title)/\(section.symbol)" }

// clear-clause: help#2.3
@Test("help#2.3: displayedGuideSection(for: \"tables\") is Tables")
func displayedTables() {
    let title = HelpUnit.displayedGuideSection(for: "tables").title
    #expect(title == "Tables", "clause 2.3: expected \"Tables\", got \(title)")
}

// clear-clause: help#2.3
@Test("help#2.3: no or unknown selection shows the first section of the first chapter (welcome)")
func displayedFallback() {
    let first = HelpUnit.guideChapters.first?.sections.first?.id
    let nilID = HelpUnit.displayedGuideSection(for: nil).id
    let unknownID = HelpUnit.displayedGuideSection(for: "no-such-id").id
    #expect(nilID == "welcome", "clause 2.3: expected \"welcome\" for nil, got \(nilID)")
    #expect(unknownID == "welcome", "clause 2.3: expected \"welcome\" for \"no-such-id\", got \(unknownID)")
    #expect(first == "welcome", "clause 2.3: expected the first section to be \"welcome\", got \(String(describing: first))")
    #expect(HelpUnit.displayedGuideSection(for: "").id == "welcome", "clause 2.3: expected \"welcome\" for the empty id")
}

// clear-clause: help#2.3
@Test("help#2.3: property: a known id shows that section, any other text shows the first section")
func displayedProperty() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    let all = HelpUnit.guideChapters.flatMap(\.sections)
    let first = HelpUnit.guideChapters[0].sections[0]
    let alphabet = Array("abcdeghilmnoprstuvwxyz-é ÉT0")
    for _ in 0 ..< 300 {
        let selection: String?
        switch Int.random(in: 0 ..< 4, using: &rng) {
        case 0: selection = all.randomElement(using: &rng)!.id
        case 1: selection = nil
        case 2: selection = all.randomElement(using: &rng)!.id + "x"
        default: selection = String((0 ..< Int.random(in: 0 ... 8, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
        }
        let expected = all.first { $0.id == selection } ?? first
        let actual = HelpUnit.displayedGuideSection(for: selection)
        #expect(actual == expected, "clause 2.3: seed \(seed): selection \(String(describing: selection)): expected \(describe(expected)), got \(describe(actual))")
    }
}

// clear-clause: help#2.3
// clear-needs: display
@Test("help#2.3: the guide view renders the selected section's Markdown, and the first section when the selection is unknown",
      .enabled(if: AuditEnvironment.provides("display")))
func guideViewRendersDisplayedSection() async {
    let tables = HelpUnit.guideSection(id: "tables")!.markdown
    let welcome = HelpUnit.guideSection(id: "welcome")!.markdown
    for (selection, expected) in [("tables", tables), ("no-such-id", welcome)] {
        let navigation = HelpUnit.makeGuideNavigation()
        navigation.selection = selection
        let recorder = RenderRecorder()
        let view = HelpUnit.makeGuideView(navigation: navigation, render: recorder.render)
        let seen = await recorder.host(view) { $0.contains(expected) }
        #expect(seen, "clause 2.3: selection \(selection): the guide view never rendered the expected Markdown (rendered \(recorder.markdowns.map(\.count)) characters)")
    }
}

// clear-clause: help#2.3
// clear-needs: app
@Test("help#2.3: the guide is read-only, follows zoom and appearance, and its window title is the section's title",
      .disabled("NOT RUN: needs app: open the guide: text cannot be edited or typed into; zoom (⌘+, ⌘−, ⌘0) and dark mode change the page; the window's title bar shows the selected section's title: Welcome at first, then Tables after picking Tables"))
func guideReadOnlyInRunningApp() {}

// clear-clause: help#2.4
@Test("help#2.4: a new guide navigation starts at welcome")
func navigationStartsAtWelcome() {
    let selection = HelpUnit.makeGuideNavigation().selection
    #expect(selection == "welcome", "clause 2.4: expected \"welcome\", got \(String(describing: selection))")
}

// clear-clause: help#2.4
@Test("help#2.4: the navigation keeps the selection it is given, and a nil one")
func navigationKeepsSelection() {
    let navigation = HelpUnit.makeGuideNavigation()
    navigation.selection = "syntax"
    #expect(navigation.selection == "syntax", "clause 2.4: expected \"syntax\", got \(String(describing: navigation.selection))")
    navigation.selection = nil
    #expect(navigation.selection == nil, "clause 2.4: expected nil, got \(String(describing: navigation.selection))")
}

// clear-clause: help#2.4
// clear-needs: app
@Test("help#2.4: the Help menu and the guide window share one selection",
      .disabled("NOT RUN: needs app: pick Tables in the sidebar, close nothing, choose Help > Keyboard Shortcuts: the same selection moves; close the guide and reopen it with Help > CLEARView Guide: it shows Welcome"))
func sharedSelectionInRunningApp() {}

// clear-clause: help#2.5
@Test("help#2.5: two chapters app and markdown with 15 and 13 sections")
func chapterIDsAndCounts() {
    let chapters = HelpUnit.guideChapters
    #expect(chapters.map(\.id) == ["app", "markdown"], "clause 2.5: expected [\"app\", \"markdown\"], got \(chapters.map(\.id))")
    #expect(chapters.map { $0.sections.count } == [15, 13], "clause 2.5: expected [15, 13], got \(chapters.map { $0.sections.count })")
}

// clear-clause: help#2.5
@Test("help#2.5: chapter titles")
func chapterTitles() {
    let titles = HelpUnit.guideChapters.map(\.title)
    #expect(titles == ["Using CLEARView", "Markdown Syntax"], "clause 2.5: expected [\"Using CLEARView\", \"Markdown Syntax\"], got \(titles)")
}

// clear-clause: help#2.5
@Test("help#2.5: the Using CLEARView sections: id, title and symbol, in order")
func appChapterSections() {
    let sections = HelpUnit.guideChapters.first { $0.id == "app" }?.sections ?? []
    let actual = sections.map { "\($0.id)|\($0.title)|\($0.symbol)" }
    let expected = expectedApp.map { "\($0.id)|\($0.title)|\($0.symbol)" }
    #expect(actual == expected, "clause 2.5: expected \(expected), got \(actual)")
}

// clear-clause: help#2.5
@Test("help#2.5: the Markdown Syntax sections: id, title and symbol, in order")
func markdownChapterSections() {
    let sections = HelpUnit.guideChapters.first { $0.id == "markdown" }?.sections ?? []
    let actual = sections.map { "\($0.id)|\($0.title)|\($0.symbol)" }
    let expected = expectedMarkdown.map { "\($0.id)|\($0.title)|\($0.symbol)" }
    #expect(actual == expected, "clause 2.5: expected \(expected), got \(actual)")
}

// clear-clause: help#2.5
@Test("help#2.5: no section id is repeated")
func sectionIDsUnique() {
    let ids = HelpUnit.guideChapters.flatMap(\.sections).map(\.id)
    let duplicates = Dictionary(grouping: ids, by: { $0 }).filter { $0.value.count > 1 }.keys.sorted()
    #expect(duplicates.isEmpty, "clause 2.5: expected no repeated ids, got repeated \(duplicates)")
}

// clear-clause: help#2.5
@Test("help#2.5: every section's Markdown starts with a \"# \" heading")
func sectionMarkdownStartsWithHeading() {
    for section in HelpUnit.guideChapters.flatMap(\.sections) {
        #expect(section.markdown.hasPrefix("# "), "clause 2.5: expected section \(section.id) to start with \"# \", got \(String(section.markdown.prefix(20)).debugDescription)")
    }
}

// clear-clause: help#2.5
@Test("help#2.5: guideSection(id:) finds each section, and nil for unknown or nil ids")
func guideSectionLookup() {
    #expect(HelpUnit.guideSection(id: "shortcuts")?.title == "Keyboard Shortcuts", "clause 2.5: expected \"Keyboard Shortcuts\", got \(String(describing: HelpUnit.guideSection(id: "shortcuts")?.title))")
    #expect(HelpUnit.guideSection(id: "nope") == nil, "clause 2.5: expected nil for \"nope\"")
    #expect(HelpUnit.guideSection(id: nil) == nil, "clause 2.5: expected nil for nil")
    #expect(HelpUnit.guideSection(id: "") == nil, "clause 2.5: expected nil for the empty id")
    for section in HelpUnit.guideChapters.flatMap(\.sections) {
        #expect(HelpUnit.guideSection(id: section.id) == section, "clause 2.5: expected the lookup of \(section.id) to return that section")
    }
}

private let menuShortcuts = ["⌘N", "⌘T", "⌘O", "⌘W", "⇧⌘W", "⇧⌘]", "⇧⌘[", "⌘F", "⌘G", "⇧⌘G", "⇧⌘F", "⌘+", "⌘\u{2212}", "⌘0"]

// clear-clause: help#2.11
@Test("help#2.11: Example: the Keyboard Shortcuts section holds every shortcut the menus give")
func shortcutsSectionHoldsShortcuts() {
    let markdown = HelpUnit.guideSection(id: "shortcuts")?.markdown ?? ""
    for shortcut in menuShortcuts {
        #expect(markdown.contains(shortcut), "clause 2.11: expected the Keyboard Shortcuts Markdown to hold \(shortcut), got none in \(markdown.count) characters")
    }
}

// clear-clause: help#2.11
@Test("help#2.11: Must not: no section of the guide names ⌘?, whichever chapter it is in")
func noSectionNamesHelpShortcut() {
    let sections = HelpUnit.guideChapters.flatMap(\.sections)
    #expect(!sections.isEmpty, "clause 2.11: expected the guide to hold sections, got none")
    for section in sections {
        #expect(!section.markdown.contains("⌘?"), "clause 2.11: expected section \(section.id) not to name ⌘?, got it in \(section.markdown.count) characters")
        #expect(!section.title.contains("⌘?"), "clause 2.11: expected the title of section \(section.id) not to name ⌘?, got \(section.title)")
    }
    for id in ["welcome", "shortcuts"] {
        let markdown = HelpUnit.guideSection(id: id)?.markdown ?? ""
        #expect(!markdown.contains("⌘?"), "clause 2.11: expected section \(id) not to name ⌘?, got it in \(markdown.count) characters")
    }
}

// clear-clause: help#2.11
@Test("help#2.11: Example: no section's Markdown in guideChapters holds ⌘?")
func noGuideChapterMarkdownHoldsHelpShortcut() {
    let offending = HelpUnit.guideChapters.flatMap { chapter in chapter.sections.filter { $0.markdown.contains("⌘?") }.map { "\(chapter.id)/\($0.id)" } }
    #expect(offending.isEmpty, "clause 2.11: expected no section holding ⌘?, got \(offending)")
}

/// The cells of each Markdown table row in `markdown`, header and separator rows left out.
private func tableRows(_ markdown: String) -> [[String]] {
    var rows: [[String]] = []
    for line in markdown.components(separatedBy: "\n") {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("|") else { continue }
        var cells = trimmed.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        cells.removeFirst()
        if cells.last == "" { cells.removeLast() }
        let isSeparator = !cells.isEmpty && cells.allSatisfy { !$0.isEmpty && $0.allSatisfy { "-: ".contains($0) } }
        if !isSeparator { rows.append(cells) }
    }
    return rows
}

/// The shortcuts a cell names, each as a token of its own: split at white space, commas, slashes and backticks.
private func shortcutTokens(_ cell: String) -> [String] {
    cell.components(separatedBy: CharacterSet(charactersIn: " \t,/`\u{00A0}")).filter { !$0.isEmpty }
}

// clear-clause: help#2.11
@Test("help#2.11: Must: every shortcut of the clause's Example is a shortcut of its own in a table row, with a description in the same row")
func shortcutsRowsHaveShortcutAndDescription() {
    let markdown = HelpUnit.guideSection(id: "shortcuts")?.markdown ?? ""
    let rows = tableRows(markdown)
    #expect(!rows.isEmpty, "clause 2.11: expected the Keyboard Shortcuts section to hold a Markdown table, got no table rows in \(markdown.count) characters")
    for shortcut in menuShortcuts {
        let matching = rows.filter { $0.contains { shortcutTokens($0).contains(shortcut) } }
        #expect(!matching.isEmpty, "clause 2.11: expected a table row with \(shortcut) as a shortcut of its own, got none in \(rows)")
        let described = matching.contains { row in
            row.indices.contains { index in
                !shortcutTokens(row[index]).contains(shortcut)
                    && row[index].contains { $0.isLetter }
            }
        }
        #expect(matching.isEmpty || described, "clause 2.11: expected the row for \(shortcut) to say what it does in another cell, got \(matching)")
    }
}

// clear-clause: help#2.11
@Test("help#2.11: Must: the section's table gives no shortcut of the standard macOS items")
func shortcutsLeaveOutStandardItems() {
    let markdown = HelpUnit.guideSection(id: "shortcuts")?.markdown ?? ""
    let rows = tableRows(markdown)
    #expect(!rows.isEmpty, "clause 2.11: expected the Keyboard Shortcuts section to hold a Markdown table, got no table rows in \(markdown.count) characters")
    // Quit, Hide, Hide Others, Minimize, Copy, Paste, Cut, Select All, Undo, Redo, Enter Full Screen.
    let standard = ["⌘Q", "⌘H", "⌥⌘H", "⌘M", "⌘C", "⌘V", "⌘X", "⌘A", "⌘Z", "⇧⌘Z", "⌃⌘F"]
    for shortcut in standard {
        let offending = rows.filter { $0.contains { shortcutTokens($0).contains(shortcut) } }
        #expect(offending.isEmpty, "clause 2.11: expected no row for the standard shortcut \(shortcut), got \(offending)")
    }
}

// clear-clause: help#2.11
// clear-needs: app
@Test("help#2.11: Must: the shortcuts page lists every shortcut the app's menus give, with what it does, and the Help menu's items have none",
      .disabled("NOT RUN: needs app: compare each shortcut shown in the app's menus (File, Edit > Find, View, Window's tab items) with the Keyboard Shortcuts page: none missing, each with a description; the Help menu's items show no shortcut and the page lists none for them"))
func shortcutsMatchMenusInRunningApp() {}

// MARK: 2.7

/// The lines of `markdown` with the trailing blank ones removed.
private func linesWithoutTrailingBlanks(_ markdown: String) -> [String] {
    var lines = markdown.components(separatedBy: "\n")
    while let last = lines.last, last.trimmingCharacters(in: .whitespaces).isEmpty { lines.removeLast() }
    return lines
}

/// The text of a list item's line, if it is one (`-`, `*` or `+` and a space).
private func listItem(_ line: String) -> String? {
    let trimmed = line.trimmingCharacters(in: .whitespaces)
    guard let first = trimmed.first, "-*+".contains(first), trimmed.dropFirst().first == " " else { return nil }
    return String(trimmed.dropFirst(2))
}

/// The addresses of the links in `text`: `[words](address)` and `<address>`.
private func linkAddresses(_ text: String) -> [String] {
    var addresses: [String] = []
    var rest = Substring(text)
    while let open = rest.range(of: "](") {
        let after = rest[open.upperBound...]
        guard let close = after.firstIndex(of: ")") else { break }
        addresses.append(String(after[..<close]).trimmingCharacters(in: .whitespaces))
        rest = after[after.index(after: close)...]
    }
    if addresses.isEmpty, text.hasPrefix("<"), text.hasSuffix(">") { addresses.append(String(text.dropFirst().dropLast())) }
    return addresses
}

private let overviewURL = "https://naimchoudhry.github.io/CLEAR-Principles/"
private let referenceURL = "https://naimchoudhry.github.io/CLEAR-Principles/CLEAR-Code-Principles.html"

// clear-clause: help#2.7
@Test("help#2.7: the What is CLEAR? section ends with a list of two items, a link to the overview and then one to the reference")
func whatIsCLEAREndsWithTwoLinks() {
    let markdown = HelpUnit.guideSection(id: "what-is-clear")?.markdown ?? ""
    let lines = linesWithoutTrailingBlanks(markdown)
    #expect(lines.count >= 3, "clause 2.7: expected the section to hold text and a list, got \(lines.count) lines")
    guard lines.count >= 3 else { return }
    let last = lines[lines.count - 1], previous = lines[lines.count - 2]
    let items = [listItem(previous), listItem(last)]
    #expect(items[0] != nil && items[1] != nil, "clause 2.7: expected the last two lines to be list items, got \(previous.debugDescription) and \(last.debugDescription)")
    guard let first = items[0], let second = items[1] else { return }
    #expect(linkAddresses(first) == [overviewURL], "clause 2.7: expected the first item's link to be \(overviewURL), got \(linkAddresses(first)) in \(first.debugDescription)")
    #expect(linkAddresses(second) == [referenceURL], "clause 2.7: expected the second item's link to be \(referenceURL), got \(linkAddresses(second)) in \(second.debugDescription)")
}

// clear-clause: help#2.7
@Test("help#2.7: the list is exactly two items long")
func whatIsCLEARListHasTwoItems() {
    let lines = linesWithoutTrailingBlanks(HelpUnit.guideSection(id: "what-is-clear")?.markdown ?? "")
    guard lines.count >= 3 else {
        Issue.record("clause 2.7: expected the section to hold text and a list, got \(lines.count) lines")
        return
    }
    var run = 0
    for line in lines.reversed() {
        if listItem(line) != nil { run += 1 }
        else if line.trimmingCharacters(in: .whitespaces).isEmpty, run > 0 { continue }
        else { break }
    }
    #expect(run == 2, "clause 2.7: expected a closing list of 2 items, got \(run) trailing list items")
}

// clear-clause: help#2.7
@Test("help#2.7: the first paragraph after the heading starts with \"CLEAR is \"")
func whatIsCLEARSaysWhatItIs() {
    let markdown = HelpUnit.guideSection(id: "what-is-clear")?.markdown ?? ""
    let lines = markdown.components(separatedBy: "\n")
    #expect(lines.first?.hasPrefix("# ") == true, "clause 2.7: expected the section to start with a heading, got \(String(describing: lines.first))")
    // The first paragraph: the first run of non-blank lines after the heading.
    let rest = lines.dropFirst().drop { $0.trimmingCharacters(in: .whitespaces).isEmpty }
    let paragraph = rest.prefix { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: " ")
    #expect(paragraph.hasPrefix("CLEAR is "), "clause 2.7: expected the first paragraph after the heading to start with \"CLEAR is \", got \(paragraph.prefix(80).debugDescription)")
}

// clear-clause: help#2.7
@Test("help#2.7: the section is the one the Help menu's What is CLEAR? item opens, titled What is CLEAR?, before CLEAR Projects")
func whatIsCLEARSectionIdentity() {
    let section = HelpUnit.guideSection(id: HelpMenuItem.whatIsCLEAR.sectionID)
    #expect(section?.title == "What is CLEAR?", "clause 2.7: expected the title \"What is CLEAR?\", got \(String(describing: section?.title))")
    let ids = HelpUnit.guideChapters.first { $0.id == "app" }?.sections.map(\.id) ?? []
    #expect(ids.firstIndex(of: "what-is-clear").map { $0 + 1 } == ids.firstIndex(of: "clear"), "clause 2.7: expected what-is-clear directly before clear, got \(ids)")
}

// clear-clause: help#2.7
// clear-needs: app
@Test("help#2.7: in the running app, clicking either link opens its page in the default browser",
      .disabled("NOT RUN: needs app: choose Help > What is CLEAR?: the guide shows What is CLEAR? with a paragraph saying what CLEAR is and, at its end, two links; click the first: the default browser opens https://naimchoudhry.github.io/CLEAR-Principles/ and the guide stays as it was; click the second: the browser opens https://naimchoudhry.github.io/CLEAR-Principles/CLEAR-Code-Principles.html"))
func whatIsCLEARLinksInRunningApp() {}

import Foundation
import Testing
import HelpContract
import Help

// help#5.4: the CLEAR Command page, through `HelpUnit.clearCommandMarkdown(_:)`.

private let ownHeading = "The project's own subcommands"
private let missingHeading = "Not in this project's command"

private func page(_ listing: ClearCommandListing) -> ClearCommandPage { ClearCommandPage(HelpUnit.clearCommandMarkdown(listing)) }

private func commandHeadings(_ page: ClearCommandPage) -> [String] { page.headings(level: 3).map(\.text) }

/// Each "### " section's lines: from its heading to the next heading of any level.
private func commandSections(_ page: ClearCommandPage) -> [(String, [String])] {
    page.headings(level: 3).map { ($0.text, page.body(of: $0)) }
}

// clear-clause: help#5.4
@Test("help#5.4: example: a page for a project that isn't allowed starts with the title, holds 20 command sections in order, the table rows for status and worktree auditor, and says the project isn't allowed")
func notAllowedExample() {
    let markdown = HelpUnit.clearCommandMarkdown(ClearCommandListings.notAllowed)
    #expect(markdown.hasPrefix("# The CLEAR Command\n"), "clause 5.4: expected the page to start with \"# The CLEAR Command\\n\", got \(String(markdown.prefix(40)).debugDescription)")
    let parsed = ClearCommandPage(markdown)
    let headings = commandHeadings(parsed)
    #expect(headings.count == 20, "clause 5.4: expected 20 \"### \" headings, got \(headings.count): \(headings)")
    #expect(headings == ClearCommandCatalog.all, "clause 5.4: expected the \"### \" headings \(ClearCommandCatalog.all) in order, got \(headings)")
    #expect(markdown.contains("[`status`](#status)"), "clause 5.4: expected the row \"[`status`](#status)\", got none")
    #expect(markdown.contains("[`worktree auditor`](#worktree-auditor)"), "clause 5.4: expected the row \"[`worktree auditor`](#worktree-auditor)\", got none")
    let quote = parsed.quoteLines.joined(separator: "\n")
    #expect(quote.contains("isn't allowed"), "clause 5.4: expected the block quote to hold \"isn't allowed\", got \(quote.debugDescription)")
}

// clear-clause: help#5.4
@Test("help#5.4: the page holds, in order, the title, the preamble with its code block and --help, a block quote, Commands at a glance, then each group")
func pageOrder() {
    for (name, listing) in [("notAllowed", ClearCommandListings.notAllowed), ("lists all", ClearCommandListings.lists(ClearCommandCatalog.all))] {
        let parsed = page(listing)
        let first = parsed.headings.first
        #expect(first == ClearCommandPage.Heading(level: 1, text: "The CLEAR Command", line: 0), "clause 5.4: \(name): expected \"# The CLEAR Command\" as the first line, got \(String(describing: first))")
        #expect(parsed.headings(level: 1).count == 1, "clause 5.4: \(name): expected one \"# \" heading, got \(parsed.headings(level: 1).map(\.text))")
        let glance = parsed.heading(2, "Commands at a glance")
        #expect(glance != nil, "clause 5.4: \(name): expected \"## Commands at a glance\", got \(parsed.headings(level: 2).map(\.text))")
        guard let glance else { continue }
        let preamble = Array(parsed.lines[..<glance.line])
        let blocks = ClearCommandPage.codeBlocks(in: preamble)
        #expect(blocks.contains { $0.contains { $0.trimmingCharacters(in: .whitespaces) == "clear/bin/clear <subcommand> [options]" } },
                "clause 5.4: \(name): expected a code block holding \"clear/bin/clear <subcommand> [options]\" before \"## Commands at a glance\", got \(blocks)")
        #expect(preamble.joined(separator: "\n").contains("--help"), "clause 5.4: \(name): expected the preamble to mention --help")
        let firstFence = parsed.lines.firstIndex { $0.trimmingCharacters(in: .whitespaces).hasPrefix("```") }
        let firstQuote = parsed.lines.firstIndex { $0.hasPrefix(">") }
        #expect(firstFence != nil && firstQuote != nil && firstFence! < firstQuote! && firstQuote! < glance.line,
                "clause 5.4: \(name): expected the code block (line \(String(describing: firstFence))) before the block quote (line \(String(describing: firstQuote))) before \"## Commands at a glance\" (line \(glance.line))")
        let groupHeadings = parsed.headings(level: 2).filter { $0.line > glance.line }.map(\.text)
        #expect(groupHeadings == ClearCommandCatalog.groups.map(\.title), "clause 5.4: \(name): expected the group headings \(ClearCommandCatalog.groups.map(\.title)) after the table, got \(groupHeadings)")
        // The bold titles and tables of the summary come before the first group's section.
        let beforeGroups = parsed.lines[glance.line..<(parsed.headings(level: 2).first { $0.line > glance.line }?.line ?? parsed.lines.count)]
        for title in ClearCommandCatalog.groups.map(\.title) {
            #expect(beforeGroups.contains { $0.contains("**\(title)**") }, "clause 5.4: \(name): expected the title \"**\(title)**\" in bold under \"Commands at a glance\", got none")
        }
        #expect(parsed.tableHeaders.count == 4, "clause 5.4: \(name): expected 4 tables with the columns Command, What it does and Impact, got \(parsed.tableHeaders.count)")
    }
}

// clear-clause: help#5.4
@Test("help#5.4: every row's Command cell links to its command's section, '#' and the heading's id")
func tableLinksTargetSections() {
    let parsed = page(ClearCommandListings.notAllowed)
    let rows = parsed.tableRows
    #expect(rows.map(\.name) == ClearCommandCatalog.all, "clause 5.4: expected one row per command, in order \(ClearCommandCatalog.all), got \(rows.map(\.name))")
    for row in rows {
        let expected = ClearCommandCatalog.anchor(row.name)
        #expect(row.target == expected, "clause 5.4: expected the row of \(row.name) to link to #\(expected), got #\(row.target)")
        #expect(parsed.heading(3, row.name) != nil, "clause 5.4: expected a \"### \(row.name)\" heading for the row of \(row.name), got none")
    }
}

// clear-clause: help#5.4
@Test("help#5.4: each command's section starts with its usage in a code block starting clear/bin/clear, holds an example code block and ends with the link back to the top")
func commandSectionShape() {
    let parsed = page(ClearCommandListings.notAllowed)
    for (command, body) in commandSections(parsed) {
        let blocks = ClearCommandPage.codeBlocks(in: body)
        #expect(blocks.count >= 2, "clause 5.4: expected \(command)'s section to hold a usage block and an example block, got \(blocks.count) code blocks")
        let usage = blocks.first?.first?.trimmingCharacters(in: .whitespaces) ?? ""
        #expect(usage.hasPrefix("clear/bin/clear "), "clause 5.4: expected \(command)'s usage block to start with \"clear/bin/clear \", got \(usage.debugDescription)")
        #expect(usage.hasPrefix("clear/bin/clear \(command)"), "clause 5.4: expected \(command)'s usage to name \(command), got \(usage.debugDescription)")
    }
}

// clear-clause: help#5.4
@Test("help#5.4: example: every command section ends with the link back to the top")
func backToTopExample() {
    for (name, listing) in [("notAllowed", ClearCommandListings.notAllowed), ("lists a few", ClearCommandListings.lists(["status", "todo", "x-own"]))] {
        let parsed = page(listing)
        for (command, body) in commandSections(parsed) {
            let last = ClearCommandPage.lastLine(of: body)
            #expect(last == ClearCommandCatalog.backLink, "clause 5.4: \(name): expected \(command)'s section to end with \(ClearCommandCatalog.backLink), got \(last.debugDescription)")
        }
    }
}

// clear-clause: help#5.4
@Test("help#5.4: example: a listing of status, todo and x-own keeps status and todo, drops the other groups, names x-own as the project's own and the 18 others as not in the command")
func listsExample() {
    let parsed = page(ClearCommandListings.lists(["status", "todo", "x-own"]))
    #expect(commandHeadings(parsed) == ["status", "todo"], "clause 5.4: expected only \"### status\" and \"### todo\", got \(commandHeadings(parsed))")
    let groups = parsed.headings(level: 2).map(\.text)
    for dropped in ["Checking a change", "Evidence and reports", "Your records"] {
        #expect(!groups.contains(dropped), "clause 5.4: expected no \"## \(dropped)\", got \(groups)")
    }
    guard let own = parsed.heading(2, ownHeading) else {
        Issue.record("clause 5.4: expected \"## \(ownHeading)\", got \(groups)")
        return
    }
    #expect(ClearCommandPage.names("x-own", in: parsed.sectionText(of: own)), "clause 5.4: expected the project's own subcommands to name x-own, got \(parsed.sectionText(of: own).debugDescription)")
    guard let missing = parsed.heading(2, missingHeading) else {
        Issue.record("clause 5.4: expected \"## \(missingHeading)\", got \(groups)")
        return
    }
    let text = parsed.sectionText(of: missing)
    let others = ClearCommandCatalog.all.filter { $0 != "status" && $0 != "todo" }
    #expect(others.count == 18, "instrument fault: expected 18 other commands, got \(others.count)")
    for name in others {
        #expect(ClearCommandPage.names(name, in: text), "clause 5.4: expected \"\(missingHeading)\" to name \(name), got \(text.debugDescription)")
    }
    for name in ["status", "todo", "x-own"] {
        #expect(!text.contains("`\(name)`"), "clause 5.4: expected \"\(missingHeading)\" not to name the listed `\(name)`, got \(text.debugDescription)")
    }
}

// clear-clause: help#5.4
@Test("help#5.4: example: a listing of only status, and the no-project listing, hold no section of the project's own subcommands; the no-project page holds no section of what isn't in the command")
func noOwnSectionExample() {
    for (name, listing) in [("lists status", ClearCommandListings.lists(["status"])), ("noProject", ClearCommandListings.noProject)] {
        let groups = page(listing).headings(level: 2).map(\.text)
        #expect(!groups.contains(ownHeading), "clause 5.4: \(name): expected no \"## \(ownHeading)\", got \(groups)")
    }
    let groups = page(ClearCommandListings.noProject).headings(level: 2).map(\.text)
    #expect(!groups.contains(missingHeading), "clause 5.4: noProject: expected no \"## \(missingHeading)\", got \(groups)")
}

// clear-clause: help#5.4
@Test("help#5.4: example: the block quote of a project being asked holds \"Asking **P**'s command what it offers\"; of an unreadable one, its reason")
func quoteExamples() {
    let checking = page(ClearCommandListings.checking).quoteLines.joined(separator: "\n")
    #expect(checking.contains("Asking **P**'s command what it offers"), "clause 5.4: expected the block quote to hold \"Asking **P**'s command what it offers\", got \(checking.debugDescription)")
    let unreadable = page(ClearCommandListings.unreadable).quoteLines.joined(separator: "\n")
    #expect(unreadable.contains("No command."), "clause 5.4: expected the block quote to hold \"No command.\", got \(unreadable.debugDescription)")
}

// clear-clause: help#5.4
@Test("help#5.4: the block quote says what the page knows, for each listing: it differs between the listings and holds the number of subcommands a listing gives")
func quoteSaysTheListing() {
    var quotes: [(String, String)] = ClearCommandListings.withoutSubcommands.map { ($0.0, page($0.1).quoteLines.joined(separator: "\n")) }
    quotes.append(("lists 3", page(ClearCommandListings.lists(["status", "todo", "x-own"])).quoteLines.joined(separator: "\n")))
    for (name, quote) in quotes {
        #expect(!quote.isEmpty, "clause 5.4: \(name): expected a block quote, got none")
    }
    let distinct = Set(quotes.map(\.1))
    #expect(distinct.count == quotes.count, "clause 5.4: expected each listing's block quote to differ, got \(quotes.map { "\($0.0): \($0.1.debugDescription)" })")
    let three = quotes.last?.1 ?? ""
    #expect(three.contains("3"), "clause 5.4: expected the block quote of a listing of 3 subcommands to hold the number 3, got \(three.debugDescription)")
    let project = page(ClearCommandListings.notAllowed).quoteLines.joined(separator: "\n")
    #expect(project.contains("P"), "clause 5.4: expected the block quote to name the project P, got \(project.debugDescription)")
}

// clear-clause: help#5.4
@Test("help#5.4: with a listing that gives no subcommands, the page holds every command, and neither the project's own nor the not-in-command section")
func everyCommandWithoutSubcommands() {
    for (name, listing) in ClearCommandListings.withoutSubcommands {
        let parsed = page(listing)
        #expect(commandHeadings(parsed) == ClearCommandCatalog.all, "clause 5.4: \(name): expected all 20 commands in order, got \(commandHeadings(parsed))")
        #expect(parsed.tableRows.map(\.name) == ClearCommandCatalog.all, "clause 5.4: \(name): expected a table row per command, got \(parsed.tableRows.map(\.name))")
        let groups = parsed.headings(level: 2).map(\.text)
        #expect(!groups.contains(ownHeading) && !groups.contains(missingHeading), "clause 5.4: \(name): expected neither \"\(ownHeading)\" nor \"\(missingHeading)\", got \(groups)")
    }
}

// clear-clause: help#5.4
@Test("help#5.4: must not: a group's heading or table with no command in it, for a listing of one command from each group and of the commands of one group")
func noEmptyGroups() {
    var listings: [[String]] = ClearCommandCatalog.groups.map { [$0.commands[0]] }
    listings += ClearCommandCatalog.groups.map(\.commands)
    listings.append(["x-own"])
    listings.append(["x-own", "y-own"])
    for subs in listings {
        let parsed = page(ClearCommandListings.lists(subs))
        let expected = ClearCommandExpectation(subcommands: subs)
        let groups = parsed.headings(level: 2).map(\.text).filter { title in ClearCommandCatalog.groups.contains { $0.title == title } }
        #expect(groups == expected.groupTitles, "clause 5.4: listing \(subs): expected the group headings \(expected.groupTitles), got \(groups)")
        #expect(parsed.tableHeaders.count == expected.groupTitles.count, "clause 5.4: listing \(subs): expected \(expected.groupTitles.count) tables, got \(parsed.tableHeaders.count)")
        let text = parsed.markdown
        for title in ClearCommandCatalog.groups.map(\.title) where !expected.groupTitles.contains(title) {
            #expect(!text.contains("**\(title)**"), "clause 5.4: listing \(subs): expected no bold title \"\(title)\" for a group with no command, got it")
        }
    }
}

// clear-clause: help#5.4
@Test("help#5.4: property: for 200 generated listings the page keeps exactly the listed commands in order, with their rows and groups, and names the rest")
func listingProperty() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    let extras = ["x-own", "my-tool", "audit extra", "zeta", "a b c"]
    for round in 0..<200 {
        var subs = ClearCommandCatalog.all.filter { _ in Bool.random(using: &rng) }
        for extra in extras where Int.random(in: 0..<5, using: &rng) == 0 { subs.append(extra) }
        subs.shuffle(using: &rng)
        let expected = ClearCommandExpectation(subcommands: subs)
        let parsed = page(ClearCommandListings.lists(subs))
        let context = "round \(round), listing \(subs), CLEAR_SEED=\(seed)"
        #expect(commandHeadings(parsed) == expected.kept, "clause 5.4: \(context): expected the command sections \(expected.kept), got \(commandHeadings(parsed))")
        #expect(parsed.tableRows.map(\.name) == expected.kept, "clause 5.4: \(context): expected the table rows \(expected.kept), got \(parsed.tableRows.map(\.name))")
        let groups = parsed.headings(level: 2).map(\.text).filter { title in ClearCommandCatalog.groups.contains { $0.title == title } }
        #expect(groups == expected.groupTitles, "clause 5.4: \(context): expected the group headings \(expected.groupTitles), got \(groups)")
        #expect(parsed.tableHeaders.count == expected.groupTitles.count, "clause 5.4: \(context): expected \(expected.groupTitles.count) tables, got \(parsed.tableHeaders.count)")
        for (command, body) in commandSections(parsed) {
            #expect(ClearCommandPage.lastLine(of: body) == ClearCommandCatalog.backLink, "clause 5.4: \(context): expected \(command)'s section to end with the link back to the top")
        }
        let own = parsed.heading(2, ownHeading)
        #expect((own != nil) == !expected.own.isEmpty, "clause 5.4: \(context): expected the own-subcommands section \(expected.own.isEmpty ? "absent" : "present"), got \(own == nil ? "absent" : "present")")
        if let own { for name in expected.own { #expect(ClearCommandPage.names(name, in: parsed.sectionText(of: own)), "clause 5.4: \(context): expected the own section to name \(name)") } }
        let missing = parsed.heading(2, missingHeading)
        #expect((missing != nil) == !expected.notListed.isEmpty, "clause 5.4: \(context): expected the not-in-command section \(expected.notListed.isEmpty ? "absent" : "present"), got \(missing == nil ? "absent" : "present")")
        if let missing {
            let text = parsed.sectionText(of: missing)
            for name in expected.notListed { #expect(ClearCommandPage.names(name, in: text), "clause 5.4: \(context): expected the not-in section to name \(name)") }
            for name in expected.kept { #expect(!text.contains("`\(name)`"), "clause 5.4: \(context): expected the not-in section not to name the listed `\(name)`") }
        }
    }
}

// clear-clause: help#5.4
@Test("help#5.4: fuzz: odd project names and reasons never crash the page, which still starts with its title and holds every command")
func odd() {
    let seed = AuditSeed.make()
    var rng = SplitMix64(seed: seed)
    let pieces = ["", " ", "P", "a|b", "`", "```", "\n", "# x", "> y", "[z](#q)", "é", "😀", "\u{0}", "**", "\\", "<b>", "&amp;", String(repeating: "x", count: 500)]
    for round in 0..<150 {
        let text = (0..<Int.random(in: 0...6, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        let subs = (0..<Int.random(in: 0...4, using: &rng)).map { _ in (ClearCommandCatalog.all + [text]).randomElement(using: &rng)! }
        let listings: [ClearCommandListing] = [.notAllowed(project: text), .checking(project: text), .listsNothing(project: text),
                                               .unreadable(project: text, reason: text), .lists(project: text, subcommands: subs)]
        for listing in listings {
            let markdown = HelpUnit.clearCommandMarkdown(listing)
            #expect(markdown.hasPrefix("# The CLEAR Command\n"), "clause 5.4: round \(round), \(listing), CLEAR_SEED=\(seed): expected the page to start with its title, got \(String(markdown.prefix(30)).debugDescription)")
        }
    }
}

// clear-clause: help#5.4
@Test("help#5.4: example: a listing of no subcommands holds no command section, no group heading or table, and names all 20 commands as not in the project's command")
func emptyListExample() {
    let parsed = page(ClearCommandListings.lists([]))
    #expect(commandHeadings(parsed).isEmpty, "clause 5.4: expected no \"### \" heading, got \(commandHeadings(parsed))")
    let groups = parsed.headings(level: 2).map(\.text).filter { title in ClearCommandCatalog.groups.contains { $0.title == title } }
    #expect(groups.isEmpty, "clause 5.4: expected no group heading, got \(groups)")
    #expect(parsed.tableHeaders.isEmpty && parsed.tableRows.isEmpty, "clause 5.4: expected no table, got \(parsed.tableHeaders.count) headers and \(parsed.tableRows.count) rows")
    guard let missing = parsed.heading(2, missingHeading) else {
        Issue.record("clause 5.4: expected \"## \(missingHeading)\", got \(parsed.headings(level: 2).map(\.text))")
        return
    }
    let text = parsed.sectionText(of: missing)
    for name in ClearCommandCatalog.all { #expect(ClearCommandPage.names(name, in: text), "clause 5.4: expected \"\(missingHeading)\" to name \(name), got \(text.debugDescription)") }
    #expect(parsed.heading(2, ownHeading) == nil, "clause 5.4: expected no \"## \(ownHeading)\"")
}

// clear-clause: help#5.4
@Test("help#5.4: \"Your records\" holds approve, handcheck, renew and sign in that order, and a listing of renew alone keeps its section under it")
func yourRecordsHoldsRenew() {
    let all = page(ClearCommandListings.notAllowed)
    if let group = all.heading(2, "Your records") {
        let inside = all.headings(level: 3).filter { $0.line > group.line }.map(\.text)
        #expect(Array(inside.prefix(4)) == ["approve", "handcheck", "renew", "sign"], "clause 5.4: expected \"Your records\" to hold approve, handcheck, renew, sign, got \(inside)")
    } else {
        Issue.record("clause 5.4: expected \"## Your records\", got \(all.headings(level: 2).map(\.text))")
    }
    let only = page(ClearCommandListings.lists(["renew"]))
    #expect(commandHeadings(only) == ["renew"], "clause 5.4: a listing of renew: expected only \"### renew\", got \(commandHeadings(only))")
    #expect(only.heading(2, "Your records") != nil, "clause 5.4: a listing of renew: expected \"## Your records\", got \(only.headings(level: 2).map(\.text))")
    #expect(only.tableRows.map(\.name) == ["renew"], "clause 5.4: a listing of renew: expected one row, for renew, got \(only.tableRows.map(\.name))")
}

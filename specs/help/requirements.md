---
clear: 0.5
spec: help
tier: 3
owners:
  spec: "@naimchoudhry"
units: [help]
evidence: tests/audit/help/
run: "cd units && swift test --filter 'HelpAudit'"
setup: none
time_limit: 60
---

# Help

The Help menu, the CLEARView Guide window with its searchable sidebar, and the Version History window, as Markdown
Studio has them (its help). Entry point: `HelpUnit` (`HelpEntryPoint`). The guide's prose is content: these clauses
fix its structure (chapters, sections and ids), not its wording. Markdown is shown read-only by a renderer the app
passes in (the Markdown view, markdown-view), at the app's zoom.

Subjects: THE Help_Menu, THE Guide (the guide window and its content), THE Guide_Search (the guide's sidebar
search), THE Version_History (the Version History window and page), THE CLEAR_Command (the CLEAR Command window and
page).

### Requirement 1: The Help menu

- [1.1] SUPERSEDED by 1.4 on 2026-12-13 (delta CV-18)

- [1.2] WHEN CLEARView Guide, Markdown Syntax Reference, Keyboard Shortcuts or What is CLEAR? is chosen, THE
  Help_Menu SHALL select the guide section "welcome", "syntax", "shortcuts" or "what-is-clear" and open the guide
  window, or bring it to the front if it is open.
  - Must not: open a second guide window.
  - Example: `HelpMenuItem.syntaxReference.sectionID` → "syntax"; `.keyboardShortcuts.sectionID` → "shortcuts";
    `.guide.sectionID` → "welcome"; `.whatIsCLEAR.sectionID` → "what-is-clear"; `.versionHistory.sectionID` →
    nil.
  - Example: in the running app, with the guide open at "Links", choosing Keyboard Shortcuts shows Keyboard
    Shortcuts in the same window. (Checked by hand in the running app.)

- [1.3] WHEN Version History is chosen, THE Help_Menu SHALL open the Version History window, or bring it to the front
  if it is open.
  - Must not: open a second Version History window.
  - Example: in the running app, choosing Version History twice shows one Version History window. (Checked by hand
    in the running app.)

- [1.4] SUPERSEDED by 1.5 on 2026-12-16 (delta CV-20)

- [1.5] THE Help_Menu SHALL replace the standard Help menu with, in order: "CLEARView Guide", "Markdown Syntax
  Reference", "Keyboard Shortcuts", a divider, "What is CLEAR?", "CLEAR Command Help" while 5.1 shows it, and
  "Version History", none of them with a keyboard shortcut.
  - Must not: keep the standard "CLEARView Help" item, which has no help book behind it, or give an item ⌘?, which
    macOS keeps for its own Show Help menu.
  - Example: `HelpMenuItem.allCases.map(\.title)` → ["CLEARView Guide", "Markdown Syntax Reference", "Keyboard
    Shortcuts", "What is CLEAR?", "CLEAR Command Help", "Version History"].
  - Example: `HelpMenuItem.clearCommand.sectionID` → nil and `.windowID` → "clear-command";
    `.versionHistory.windowID` → "version-history"; `.guide.windowID`, `.syntaxReference.windowID`,
    `.keyboardShortcuts.windowID` and `.whatIsCLEAR.windowID` → nil.
  - Example: in the running app, with a CLEAR project in the viewer window in front, the Help menu shows these six
    items, with no shortcut beside any of them, the first time it is opened and the second. (Checked by hand in the
    running app.)
  - Decided: 2026-12-13. The owner asked (2026-12-13) for CLEAR Command help in the Help menu, only while the opened
    folder is a CLEAR project. 1.4 was 1.1 with that item.
  - Decided: 2026-12-16. On macOS 27.0.1, a Help menu's item loses ⌘? for good the first time that menu is
    opened, in a bare test app as in this one. The owner chose (2026-12-16) no shortcut for the guide over ⌥⌘/.

### Requirement 2: The guide window

- [2.1] THE Guide SHALL be a single window, the app's window scene "CLEARView Guide" (id "guide"), opening at
  960 × 700 points, with a sidebar (at least 200 points wide, ideally 240) and the selected section beside it.
  - Example: `HelpWindows.guideWindowID` → "guide", `.guideWindowTitle` → "CLEARView Guide",
    `.guideDefaultWidth` → 960, `.guideDefaultHeight` → 700.

- [2.2] THE Guide's sidebar SHALL list each chapter, titled, with its sections under it, each showing its symbol and
  title, in the guide's order (2.5).
  - Example: in the running app, the first group is "Using CLEARView", starting with "Welcome" and a waving hand.
    (Checked by hand in the running app.)

- [2.3] THE Guide SHALL show the selected section's Markdown, rendered read-only at the app's zoom
  (view-options#1.1) and in the app's appearance (view-options#4.1), with the section's title in the window's
  title bar; WHEN no section, or an unknown one, is selected, it SHALL show the first section of the first chapter.
  - Must not: let the guide's text be edited.
  - Example: `displayedGuideSection(for: "tables").title` → "Tables".
  - Example: `displayedGuideSection(for: nil).id` and `displayedGuideSection(for: "no-such-id").id` → "welcome".

- [2.4] THE Guide SHALL start with the Welcome section selected, and keep one selection for the app, shared by the
  Help menu and the window.
  - Example: `makeGuideNavigation().selection` → "welcome".

- [2.5] THE guide SHALL have two chapters, in this order, with these sections (id, title and symbol), in this
  order:
  - "Using CLEARView" (id "app"): welcome "Welcome" `hand.wave`; opening "Opening a Folder or File" `folder`;
    sidebar "The Sidebar" `sidebar.left`; tabs "Tabs" `rectangle.topthird.inset.filled`; windows "Windows"
    `macwindow.on.rectangle`; search "Searching the Project" `doc.text.magnifyingglass`; find "Finding in a Tab"
    `magnifyingglass`; view "Zoom & Dark Mode" `plus.magnifyingglass`; links-images "Links & Images" `link`;
    updates "Live Updates" `arrow.clockwise`; editing "Editing in Markdown Studio" `square.and.pencil`;
    what-is-clear "What is CLEAR?" `questionmark.circle`; clear "CLEAR Projects" `checkmark.seal`; shortcuts
    "Keyboard Shortcuts" `keyboard`; tips "Tips & Limitations" `lightbulb`.
  - "Markdown Syntax" (id "markdown"): syntax "Syntax Overview" `list.bullet.rectangle`; headings "Headings"
    `textformat.size`; paragraphs "Paragraphs & Line Breaks" `paragraphsign`; emphasis "Bold, Italic &
    Strikethrough" `bold.italic.underline`; lists "Lists & Checklists" `list.bullet`; links "Links" `link`; images
    "Images" `photo`; code "Code" `chevron.left.forwardslash.chevron.right`; quotes "Block Quotes" `text.quote`;
    tables "Tables" `tablecells`; rules "Horizontal Rules" `minus`; html "HTML" `curlybraces`; escaping "Escaping
    Characters" `textformat.abc`.
  - Must not: repeat a section id. Every section's Markdown starts with a "# " heading.
  - Example: `guideChapters.map(\.id)` → ["app", "markdown"], with 15 and 13 sections.
  - Example: `guideSection(id: "shortcuts")?.title` → "Keyboard Shortcuts"; `guideSection(id: "nope")` → nil;
    `guideSection(id: nil)` → nil.

- [2.6] SUPERSEDED by 2.11 on 2026-12-16 (delta CV-20)

- [2.7] THE guide's What is CLEAR? section SHALL say what CLEAR is, then end with a bulleted list of two links to the
  CLEAR site: its overview, `https://naimchoudhry.github.io/CLEAR-Principles/`, then its reference,
  `https://naimchoudhry.github.io/CLEAR-Principles/CLEAR-Code-Principles.html`. They open in the default browser,
  as any web link in a document does (markdown-view#4.2).
  - Example: `guideSection(id: "what-is-clear")?.markdown` ends with a bulleted list of two items: a link whose
    address is the overview's, as written above, then one whose address is the reference's.
  - Example: in `guideSection(id: "what-is-clear")?.markdown`, the first paragraph after the heading starts with
    "CLEAR is ".
  - Example: in the running app, clicking either link opens its page in the default browser. (Checked by hand in
    the running app.)
  - Decided: 2026-12-06. The owner asked (2026-12-06) for the Help menu to explain what CLEAR is, and chose a guide
    section with links to the site over a menu item that opens the site. The site's pages are self-contained web
    pages with their own styles, scripts and drawings, which the guide's Markdown view keeps out
    (web-content-safety), so they can't show in the guide as written.

- [2.8] SUPERSEDED by 2.9 on 2026-12-08 (delta CV-12)

- [2.9] THE guide's Keyboard Shortcuts section SHALL list the sidebar's keys, with what they do: Up and Down, after a
  click in the Files list, the search results or the Evidence list, show the row above or below
  (viewer-window#5.14, #12.10, #15.12), and after a click in the Tasks list, select the task above or below, which
  Return then shows (viewer-window#16.7); Right and Left open and close a folder, or a spec or clause of the
  Evidence list.
  - Example: the section's Markdown holds a table row for each of "↑ or ↓, after a click in the sidebar", "↑ or ↓,
    after a click in the results", "↑ or ↓, after a click in the Evidence list" and "↑ or ↓, after a click in the
    Tasks list", two rows holding "→ or ←", and a row holding "Return, in the Tasks list", each with what the keys
    do in the same row.
  - Decided: 2026-12-08. The guide has listed the other keys since 1.2.2, which no clause said until 2.8 (CV-13):
    2.6 lists the menus' shortcuts only. 2.9 adds the Tasks list's (viewer-window CV-12-supersede).

- [2.10] THE guide's Windows section SHALL say that File ▸ Open Worktree lists the worktrees of the opened folder's
  git repository, and opens the one chosen in a new window (viewer-window#18.3, #18.4); and that a worktree that
  isn't a CLEAR project lists its main checkout's Evidence and Tasks, for reading (viewer-window#18.6, #18.8).
  - Example: `guideSection(id: "windows")?.markdown` holds "File ▸ Open Worktree", "worktree" and "main checkout".

- [2.11] THE guide's Keyboard Shortcuts section SHALL list every keyboard shortcut of the app's own menu items, with
  what it does: those of File, Edit ▸ Find, View and Window's tab items; the Help menu's items have none (1.5). The
  standard items macOS gives every app, such as Hide, Quit, Copy, Minimize and Enter Full Screen, are left out, as in
  Markdown Studio's guide.
  - Must not: name ⌘? in any section of the guide.
  - Example: the section's Markdown holds "⌘N", "⌘T", "⌘O", "⌘W", "⇧⌘W", "⇧⌘]", "⇧⌘[", "⌘F", "⌘G", "⇧⌘G",
    "⇧⌘F", "⌘+", "⌘−" and "⌘0".
  - Example: no section's Markdown in `guideChapters` holds "⌘?".

### Requirement 3: Searching the guide

- [3.1] THE Guide's sidebar SHALL have a search field with the prompt "Search the Guide".
  - Example: `HelpWindows.searchPrompt` → "Search the Guide".

- [3.2] WHEN the search text, trimmed at either end of white space (the tab and every Unicode space separator, such
  as the space, the no-break space U+00A0, the em space U+2003 and the ideographic space U+3000), is empty, THE
  Guide_Search SHALL list every chapter and section; otherwise it SHALL list only the sections whose title or
  Markdown contains the trimmed text, ignoring case as Foundation's `.caseInsensitive` search does
  (`String.range(of:options:)`, the same in every locale), keeping chapter and section order, and leaving out
  chapters with no such section.
  - Must not: match ignoring accents, reorder sections by relevance, or remove white space from inside the text.
  - Example: chapters A [s1 "Links" / "Use brackets", s2 "Tables" / "Pipes"] and B [s3 "Code" / "Fenced links"]:
    "links" → A [s1], B [s3]; "  PIPES " → A [s2]; "zzz" → []; "" → both chapters, all sections.
  - Example: "cafe" doesn't match "café"; "CAFÉ" does.
  - Example: "STRASSE" matches "Straße", and "ss" matches "ß" (full case folding).
  - Example: "\u{00A0}pipes\u{3000}" → A [s2]; "\u{2003}\t" → both chapters, all sections; "use  brackets" (two
    spaces) → [].

- [3.3] WHILE a search hides the selected section, THE Guide SHALL keep showing it.
  - Must not: change the selection, or clear the section shown, because of a search.
  - Example: in the running app, showing Tables, searching "links" leaves Tables shown, though it isn't listed.
    (Checked by hand in the running app.)

### Requirement 4: Version History

- [4.1] THE Version_History SHALL be a single window titled "Version History" (id "version-history"), opening at
  720 × 760 points and at least 480 × 400, showing the Version History page rendered read-only at the app's zoom
  and appearance.
  - Example: `HelpWindows.versionHistoryWindowID` → "version-history", `.versionHistoryDefaultWidth` → 720,
    `.versionHistoryMinHeight` → 400.

- [4.2] SUPERSEDED by 4.4 on 2026-12-07 (delta CV-6)

- [4.3] THE Version_History SHALL read the running version as "<CFBundleShortVersionString> (<CFBundleVersion>)"
  from the app's bundle, with "?" for either that is missing.
  - Example: ["CFBundleShortVersionString": "1.1", "CFBundleVersion": "2"] → "1.1 (2)".
  - Example: ["CFBundleShortVersionString": "1.1"] → "1.1 (?)"; nil → "? (?)".

- [4.4] SUPERSEDED by 4.5 on 2026-12-07 (delta CV-7)

- [4.5] SUPERSEDED by 4.6 on 2026-12-08 (delta CV-8)

- [4.6] SUPERSEDED by 4.7 on 2026-12-08 (delta CV-9)

- [4.7] SUPERSEDED by 4.8 on 2026-12-08 (delta CV-13)

- [4.8] SUPERSEDED by 4.9 on 2026-12-08 (delta CV-12)

- [4.9] SUPERSEDED by 4.10 on 2026-12-09 (delta CV-14)

- [4.10] SUPERSEDED by 4.11 on 2026-12-09 (delta CV-15)

- [4.11] SUPERSEDED by 4.12 on 2026-12-10 (delta CV-16)

- [4.12] SUPERSEDED by 4.13 on 2026-12-13 (delta CV-17)

- [4.13] SUPERSEDED by 4.14 on 2026-12-15 (delta CV-19)

- [4.14] SUPERSEDED by 4.15 on 2026-12-16 (delta CV-21)

- [4.15] SUPERSEDED by 4.16 on 2026-12-21 (delta CV-25)

- [4.16] SUPERSEDED by 4.17 on 2026-12-23 (delta CV-27)

- [4.17] SUPERSEDED by 4.18 on 2026-12-23 (delta CV-29)

- [4.18] THE Version History page SHALL be "# Version History", a blank line, "You're using CLEARView
  **<version>**.", a blank line, then each release as a "## <version> — <Month Year>" section, newest first, each
  listing what the release brought.
  - Example: `versionHistoryMarkdown(currentVersion: "1.5.6 (17)")` starts with "# Version History\n\nYou're
    using CLEARView **1.5.6 (17)**.\n\n## 1.5.6 — December 2026".
  - Example: the release headings run "## 1.5.6 — December 2026", "## 1.5.5 — December 2026", "## 1.5.4 — December
    2026", "## 1.5.3 — December 2026", "## 1.5.2 — December 2026", "## 1.5.1 — December 2026", "## 1.5 — December
    2026", "## 1.4.2 — December 2026", "## 1.4.1 — December 2026", "## 1.4 — December 2026", "## 1.3 — December
    2026", "## 1.2.2 — December 2026", "## 1.2.1 — December 2026", "## 1.2 — December 2026", "## 1.1.2 — December
    2026", "## 1.1 — December 2026", then "## 1.0 — December 2026".

### Requirement 5: CLEAR Command help

- [5.1] WHILE the viewer window in front (viewer-window#9.4) has a CLEAR project open (viewer-window#5.9), THE
  Help_Menu SHALL show "CLEAR Command Help", and otherwise leave it out; WHEN it is chosen, THE Help_Menu SHALL open
  the CLEAR Command window, or bring it to the front if it is open.
  - Must not: dim the item instead of leaving it out, or open a second CLEAR Command window.
  - Example: in the running app, with the CLEARView repository open in the window in front, the Help menu holds
    CLEAR Command Help between What is CLEAR? and Version History; after File ▸ New Window, with the new empty
    window in front, it doesn't; with the guide in front of the repository's window, it does. (Checked by hand in
    the running app.)
  - Example: in the running app, choosing CLEAR Command Help twice shows one CLEAR Command window. (Checked by hand
    in the running app.)
  - Decided: 2026-12-13. The owner asked (2026-12-13) for the item only while the opened folder is a CLEAR project.
    The window in front is the one the File and View menus act for, and it stays the same while a help window is
    in front.

- [5.2] THE CLEAR_Command window SHALL be a single window, the app's window scene "CLEAR Command" (id
  "clear-command"), opening at 760 × 800 points and at least 480 × 400, showing the CLEAR Command page (5.3) for the
  project in the viewer window in front, rendered read-only at the app's zoom (view-options#1.1) and in its
  appearance (view-options#4.1), with "CLEAR Command — <the opened folder's name>" in its title bar while that window
  has a CLEAR project open, and "CLEAR Command" otherwise. WHEN it opens, and WHEN another project comes to the front
  or the project comes to be allowed, it SHALL ask the window in front to check what the project's command offers
  (viewer-window#17.1).
  - Must not: ask whether to allow the project, or let the page be edited.
  - Example: `HelpWindows.clearCommandWindowID` → "clear-command", `.clearCommandWindowTitle` → "CLEAR Command",
    `.clearCommandDefaultWidth` → 760, `.clearCommandDefaultHeight` → 800, `.clearCommandMinWidth` → 480,
    `.clearCommandMinHeight` → 400.
  - Example: in the running app, with the CLEARView repository in front and allowed, the window's title is "CLEAR
    Command — CLEARView", its page says the command offers the subcommands its `capabilities` lists, and View ▸ Zoom
    In enlarges the page. (Checked by hand in the running app.)
  - Decided: 2026-12-13. Settled on the trial build: the owner chose a page in the Markdown view, as the guide is,
    over a native one, so that it follows the app's zoom (2026-12-13), with in-page links (markdown-view#4.3,
    #4.4) for its table.

- [5.3] SUPERSEDED by 5.4 on 2026-12-22 (delta CV-26)

- [5.4] THE CLEAR Command page (`clearCommandMarkdown(_:)`) SHALL hold, in this order:
  - "# The CLEAR Command";
  - what the command is, how to run it (a code block holding `clear/bin/clear <subcommand> [options]`), `--help`,
    the time limits, and what CLEARView's Tasks section runs for the person;
  - a block quote saying what the page knows of the project's command, by the listing: no CLEAR project in front,
    not allowed, being asked, the number of subcommands it lists, that it lists nothing, or that it couldn't be
    asked, and why;
  - "## Commands at a glance", then for each group its title in bold and a table with the columns Command, What it
    does and Impact, one row per command, whose Command cell is a link to the command's section ("#" and its
    heading's id, markdown-view#4.4);
  - for each group, "## <group>", then for each command "### <command>", its usage in a code block starting
    `clear/bin/clear `, what it does, its impact, who runs it and its time limit, its options, an example in a code
    block, and the link "[↑ Back to top](#the-clear-command)".

  The groups and their commands, in this order: "Where things stand": status, todo, ledger, radius, fingerprint,
  capabilities; "Checking a change": check-pr, ids, tags, examples, selftest; "Evidence and reports": evidence,
  report, matrix, worktree auditor, qualify; "Your records": approve, handcheck, renew, sign. WHEN the listing gives the
  subcommands the command lists, the page SHALL keep only the commands it lists, then hold "## The project's own
  subcommands" naming those it lists that the page doesn't name, and "## Not in this project's command" naming
  those the page names that it doesn't list, each only when it names any; otherwise the page SHALL hold every
  command.
  - Must not: hold a group's heading or table with no command in it.
  - Example: `clearCommandMarkdown(.notAllowed(project: "P"))` starts with "# The CLEAR Command\n", holds 20 "### "
    headings, in the order above, and the rows "[`status`](#status)" and "[`worktree auditor`](#worktree-auditor)";
    its block quote holds "isn't allowed".
  - Example: `.lists(project: "P", subcommands: ["status", "todo", "x-own"])` → "### status" and "### todo" and no
    other "### " heading; no "## Checking a change", "## Evidence and reports" or "## Your records"; "## The
    project's own subcommands" naming `x-own`; "## Not in this project's command" naming the 18 others.
  - Example: `.lists(project: "P", subcommands: ["status"])` and `.noProject` hold no "## The project's own
    subcommands"; `.noProject` holds no "## Not in this project's command".
  - Example: `.lists(project: "P", subcommands: [])` → no "### " heading and no group's heading or table, and "## Not
    in this project's command" naming all 20.
  - Example: `.checking(project: "P")` → the block quote holds "Asking **P**'s command what it offers";
    `.unreadable(project: "P", reason: "No command.")` → it holds "No command.".
  - Example: every "### " section ends with "[↑ Back to top](#the-clear-command)".
  - Decided: 2026-12-13. Settled on the trial build (the owner: "Looks right", 2026-12-13): a summary table at the
    top linking to each command's details, its impact and its options, as the owner asked (2026-12-13). The
    subcommands are CLEAR 0.5's (`clear capabilities` lists a command's own); what each says, and the block quote's
    words, are content, not fixed here. A command that lists an empty array lists no subcommand (16.17), so the page
    shows none: the evidence auditor asked (2026-12-13).
    2026-12-22 (delta CV-26): the page names CLEAR 0.8's subcommands, which add `renew` to "Your records" (PROC-24,
    PROC-26); `handcheck`'s usage gives its `--shown` and `--answered`, as content.

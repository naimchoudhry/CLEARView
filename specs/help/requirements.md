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
search), THE Version_History (the Version History window and page).

### Requirement 1: The Help menu

- [1.1] THE Help_Menu SHALL replace the standard Help menu with, in order: "CLEARView Guide" (⌘?), "Markdown Syntax
  Reference", "Keyboard Shortcuts", a divider, "What is CLEAR?" and "Version History".
  - Must not: keep the standard "CLEARView Help" item, which has no help book behind it.
  - Example: `HelpMenuItem.allCases.map(\.title)` → the five titles above, in order; only `.guide` has a key
    equivalent ("?").
  - Example: in the running app, the Help menu shows these items, and ⌘? opens the guide. (Checked by hand in the
    running app.)
  - Decided: 2026-12-05. As in Markdown Studio (its help). The owner asked (2026-12-05) for full Help menu guides
    like Markdown Studio's, with a version history.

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

- [2.6] THE guide's Keyboard Shortcuts section SHALL list every keyboard shortcut of the app's own menu
  items, with what it does: those of File, Edit ▸ Find, View, Window's tab items and Help. The standard items macOS
  gives every app, such as Hide, Quit, Copy, Minimize and Enter Full Screen, are left out, as in Markdown Studio's
  guide.
  - Example: the section's Markdown holds "⌘N", "⌘T", "⌘O", "⌘W", "⇧⌘W", "⇧⌘]", "⇧⌘[", "⌘F", "⌘G", "⇧⌘G",
    "⇧⌘F", "⌘+", "⌘−", "⌘0" and "⌘?".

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

- [4.13] THE Version History page SHALL be "# Version History", a blank line, "You're using CLEARView
  **<version>**.", a blank line, then each release as a "## <version> — <Month Year>" section, newest first, each
  listing what the release brought.
  - Example: `versionHistoryMarkdown(currentVersion: "1.5.1 (12)")` starts with "# Version History\n\nYou're using
    CLEARView **1.5.1 (12)**.\n\n## 1.5.1 — December 2026".
  - Example: the release headings run "## 1.5.1 — December 2026", "## 1.5 — December 2026", "## 1.4.2 — December
    2026", "## 1.4.1 — December 2026", "## 1.4 — December 2026", "## 1.3 — December 2026", "## 1.2.2 — December
    2026", "## 1.2.1 — December 2026", "## 1.2 — December 2026", "## 1.1.2 — December 2026", "## 1.1 — December
    2026", then "## 1.0 — December 2026".

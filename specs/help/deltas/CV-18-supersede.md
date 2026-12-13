---
kind: supersede
clauses: { supersede: ["1.1"], add: ["1.4", "5.1", "5.2", "5.3"] }
ticket: CV-18
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner asked (2026-12-13) for CLEAR Command help in the Help menu, only while the opened folder is a CLEAR
project: an overview of how to use the command, and the current commands and how to use each. Then (2026-12-13) for a
summary table of the commands at the top, each linked to its description, with more on what each does, what it
changes and its options; and for the page to follow the app's zoom. 1.4 is 1.1 with the new item; 5.1 shows it only
while the viewer window in front has a CLEAR project open; 5.2 is its window, a page in the Markdown view like the
guide; 5.3 fixes the page's structure: the overview, the table, a section per command, and only the subcommands the
project's command lists, once it is allowed (viewer-window#17.1).

Contract: `HelpWindows` gains the CLEAR Command window's id, title and sizes; `ClearCommandListing` is new, what the
window knows of the project's command; `HelpMenuItem` gains `.clearCommand` and `windowID`; `HelpEntryPoint` gains
`makeHelpMenuItems(navigation:showsClearCommand:openWindow:)`, `clearCommandMarkdown(_:)` and
`makeClearCommandView(listing:check:render:)`. The old `makeHelpMenuItems(navigation:openWindow:)` stays, and leaves
the item out. The tags citing 1.1 cite 1.4.

Expected radius: the help unit (`HelpUnit.swift`, a new `ClearCommandHelp.swift`, and Version History's 1.5.1 entry
in `VersionHistory.swift`); the app shell (`app/CLEARViewApp.swift`, the menu and the window; `app/AppServices.swift`,
which works out the listing from the window in front); markdown-view CV-18-supersede (the in-page links the table
uses); viewer-window CV-18-add (the check of what the command offers); the guide's CLEAR Projects section; README
(Features, What's new); and `docs/hand-checks.md`.

Product checks: help#1.4 (needs app: the running Help menu), help#5.1 (needs app: the item shows only with a CLEAR
project in the window in front, and opens one window), help#5.2 (needs app: the window's title, its page for an
allowed project, and the app's zoom on it).

Trial: settled on the trial build `trial/CV-18` (PROC-17), installed beside the released app as CLEARView Trial CV-18.
The owner looked at three versions: a Markdown page; a native page with the linked table, which they liked but which
didn't follow the app's zoom; and the Markdown page again with the table and in-page links, of which they said "Looks
right" (2026-12-13). 5.3's structure is that last version's.

Version: part of CLEARView 1.5.1 (12), as the owner chose (2026-12-13).

Open questions for Gate 1:
- The new tags in `app/CLEARViewApp.swift`, `app/AppServices.swift` and `HelpUnit.swift` lapse the hand checks of
  every clause tagged in those files, as in CV-15 to CV-17, across help, view-options and viewer-window.

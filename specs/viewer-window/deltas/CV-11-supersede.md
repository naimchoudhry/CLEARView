---
kind: supersede
clauses: { supersede: ["8.1", "10.1", "11.1", "12.1"], add: ["8.8", "10.15", "11.2", "12.11", "15.1", "15.2", "15.3", "15.4", "15.5", "15.6", "15.7", "15.8", "15.9", "15.10", "15.11", "15.12", "15.13", "15.14"] }
ticket: CV-11
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: part of CLEARView 1.2.2, as the owner chose (2026-12-08). The owner proposed (2026-12-08) a read-only view of
the audit evidence, clause first and code second, for Gate 2 (see evidence CV-11-add). It shows only in a CLEAR
project (2026-12-08), as a sidebar section between Files and Search, as the owner asked (2026-12-08). Clicking a
test shows its whole file at the test, as the owner chose (2026-12-08), with links to the oracles and fixtures it
uses. Xcode stays the place to edit, run and debug the tests, and CLEARView must not become a second, weaker Xcode:
the view only shows, and hands a file to Xcode. 12.11, 8.8, 11.2 and 10.15 supersede 12.1, 8.1, 11.1 and 10.1. Each
keeps its old rule and adds the Evidence section, Open in Xcode in Edit in Markdown Studio's place, and tabs that
show an evidence file's page. 8.5 and 10.2 still cite 8.1, whose tombstone names 8.8.

Contract:
- `ViewerSidebarMode` gains `.evidence`, between `.files` and `.search`; `ViewerModeling` gains `sidebarModes`.
- `ViewerDetail` gains `.evidenceFile(EvidenceFile)`; `ViewerMovedTab` gains `isEvidenceFile`.
- New: `ViewerEvidence` (what the section shows), `ViewerEvidenceRow` (a spec's, clause's or test's row), and
  `ViewerEvidenceLabel` with `ViewerEvidenceTone` (a row's state: its words, help tag and colour).
- `ViewerModeling` gains `evidence`, `expandedEvidence`, `setEvidenceRow(_:expanded:)`, `showEvidence(_:)`,
  `openEvidenceInNewTab(_:)`, `openEvidenceInNewTabFromDoubleClick(_:)`, `xcodeButton`, `openInXcode()` and
  `windowDidBecomeKey()`.
- `ViewerFileEditing` also stands for Xcode. `ViewerWindowEntryPoint` gains a `makeModel` that also takes an
  evidence reader and an Xcode editor, `makeXcodeEditor()`, `evidenceFileDocument(_:)`, `evidenceGate2Label(_:)`,
  `evidenceResultLabel(_:)`, `evidenceFlag(_:)` and `evidenceTestNote(_:)`.
- The contract imports the new `EvidenceContract`.

Expected radius: viewer-window (contract; the model, the sidebar and its control, the window's view, the toolbar, and
a new Xcode editor beside the Markdown Studio one); the new evidence unit (evidence CV-11-add); `app/`, which passes
each window's model the evidence reader and the Xcode editor; `units/Package.swift`. The auditor re-tags the tests
that cite 8.1, 10.1, 11.1 and 12.1. The rest of the radius: help's Guide (The Sidebar, CLEAR Projects and Keyboard
Shortcuts sections) and Version History's 1.2.2 entry, with no help clause change; README (What's new, Features,
Keyboard shortcuts if needed, How it's built); and `docs/hand-checks.md`. Joining 1.2.2 changes `app/` and
`units/Package.swift`, which every hand check and report depends on, so all of 1.2.2's hand checks come again with
this delta's. viewer-window's CV-9 and CV-10 approvals lapse with its spec and evidence, and are given again.

Open questions for Gate 1:
- 12.11: Evidence shows while the tree lists `clear/rules.md`, the test the folder symbols use (5.9). A window that
  shows Evidence goes back to Files when it opens anything without it.
- 15.1: every spec shows, Tier 3 ones too (with no Gate 2 state, 15.2). Rows start closed, and stay as left while
  the window is open.
- 15.2: the state is the spec's newest Gate 2 approval's, of any ticket (evidence#2.4).
- 15.3: a clause shows its report's result but not whether that report is current (evidence CV-11-add's last
  question).
- 15.6, 15.7: a test or clause is brought into view by the tab's find bar ("func <name>", "[<id>]"), as a project
  search result is (12.6). The find bar shows, open, with the match current. Scrolling with no find bar would need a
  page script of the app's own, which web-content-safety#1.1 rules out.
- 15.7: a spec's row shows its `requirements.md` from the top, rather than the spec's folder page.
- 15.8: a link to an oracle or fixture shows its page from the top. Links go only to the files the page uses, not to
  every oracle and fixture, as the proposal leaves out a file tree of them.
- 15.9: Open in Xcode opens the file, not at the test's line: without running `xed`, which the sandbox doesn't
  allow, macOS has no way to ask Xcode for a line.
- 15.11: the index is read again when the section is chosen and when the window becomes the key window, not on
  every file change. Only the shown file is watched (5.8).
- 15.13: the rows have no shortcut menu (no Open in New Tab, Show in Finder or Open in Xcode there); ⌘-click and
  double-click still open a new tab.
- Not in this delta: the owner's zone rule would make the auditor's `specs/*/findings/` view-only too, but the Files
  list's shortcut menu still offers Edit in Markdown Studio for them (8.5). A later ticket?

Gate 1 again: the approvals of 2026-12-08 11:49 were given before `units/Package.swift` declared `EvidenceContract`,
which viewer-window's contract imports, so their intent fingerprints changed when the build wired it in. With the
clause changes below (15.6, 15.9, 15.13), Gate 1 is given again.

Backward check (`findings/CV-11.md`), answered (2026-12-08):
- Flag, evidence weaker than clause (15.13 and a listed Markdown file in `tests/audit/`): taken. Such a file is
  evidence (evidence#4.1), so 15.13 covers it, as the owner's zone rule says, and the code offered it Edit in
  Markdown Studio. It no longer does: the toolbar button is hidden while one is shown, its shortcut menu has no
  Edit in Markdown Studio, and a folder of them no Edit All Files. 15.13's Must not now says so, with an Example,
  and the auditor adds a test for it. Show in Finder stays: it shows where the file is and hands it to no app to
  open.
- Flag, evidence weaker than clause (15.14 for New Tab): taken. For New Tab, what 10.3 shows for a file no longer
  listed is the file read again, which, failing, shows 5.6's "Can't Read" message; the code shows that, and 15.6 now
  says it for an evidence file. The auditor adds the New Tab case.
- Flag, evidence weaker than clause (15.2 to 15.5 test the label functions): accepted. The list's layout is the
  view's, which the contract doesn't expose; its hand checks, with 15.1's, 15.12's and 15.13's, are in
  `docs/hand-checks.md`.
- Flag, no clause (the "Can't Open … in Xcode" alert): taken. 15.9 now says so, as 8.3 does for Markdown Studio,
  with an Example; the auditor adds a test.
- Flag, no clause (a "Can't Read" message for an evidence file): taken. 15.6 now says so, as 5.6 does for a listed
  file, with an Example; the auditor adds a test.
- Flag, no clause (the index read when a CLEAR folder opens while Evidence is chosen): covered by 15.1, "WHILE the
  sidebar shows Evidence, THE Viewer SHALL list the opened project's evidence index": a newly opened project's index
  has to be read for it, or the section would go on saying that it is reading.
- Flag, no clause ("No Specs"): accepted as how 15.1's list shows an index with no spec: macOS's empty-list view,
  with no state of its own.
- Flag, no clause (a double-click puts back the first tab's find bar): covered by 10.4, "shows again what it showed
  before": the first click had changed the tab's find bar to the row's search, and the bar is part of what the tab
  shows.
- Flag, no clause (escaped names, percent-encoded addresses): accepted as what 15.8 needs. A link "named by its
  file's name" needs the name escaped, or `_` or `*` in it would turn into emphasis; a link that leads to the file
  needs an address no character can end. The page decodes the address to the same path, so the oracle's encoding of
  spaces only and the code's lead to the same file.
- Flag, untagged (`clear-clause:` lines citing several clauses): not a flag here. One clause per line is the rule
  for `clear-implements:` lines (`clear/bin/clear`'s tags check); a test's `clear-clause:` line may cite several
  (evidence#1.2), as across the project.
- Flag, untagged (`ViewerWindowView.swift`'s link wiring): taken. The file now carries 15.10's tag.
- Flag, outside radius (`clear/` files): accepted. They are PROC-7's (`clear/deltas/PROC-7-sandbox-stubs.md`),
  which awaits the process owner's signature.
- Flag, help (the Keyboard Shortcuts rows): accepted as the Guide's wording, as in CV-10's answer: help#2.6 asks the
  section for every shortcut of the app's menus and doesn't limit it to those.
- Flag, help (the Guide's text tied to no help clause): accepted as the Guide's content (help#2.5), under
  `visible: true`. Its CLEAR Projects part now also names BACKLOG and other results, as 15.3 shows them.
- Open, why records are missing (no repository, no branch, unreadable): not shown, as 15.2 and 15.3 don't ask.
  Proposed to the owner as a later ticket.
- Open, evidence pages aren't watched: meant for now. Only the shown listed file is watched (5.8). A page shows its
  file as read when it was shown, and reads it again when its tab is made current or made again (15.14). Watching
  them could join the later ticket.
- Open, the `makeModel`s with no evidence (`NoEvidence`, `NoXcode`): accepted as the harness's seam, as
  `NoMarkdownStudio` and `NothingRevealed` are.
- Open, Files shown while a CLEAR folder loads: meant. While a folder loads there's no tree, so no Evidence section
  (12.11's "while the opened folder's tree lists `clear/rules.md`"); the window shows Evidence again once the tree
  is in, if it was chosen.
- Open, help's radius: taken. The radius now names the Guide's three sections.
- Open, help#2.6 and the arrow-key rows: not in this delta; a later help delta could name them.

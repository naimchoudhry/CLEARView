---
kind: supersede
clauses: { supersede: ["5.3"], add: ["5.4"] }
ticket: CV-26
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: the CLEAR Command page names CLEAR 0.5's subcommands, and shows `renew`, which this project's command has had
since PROC-24, under "The project's own subcommands". CLEAR 0.8 names `renew`, and the project follows 0.8 since
PROC-26. 5.4 is 5.3 with `renew` in "Your records", after `handcheck`, so the page names 20 subcommands, and its
Examples counted again. What each subcommand says, `handcheck`'s `--shown` and `--answered` among it, and the
page's mentions of the CLEAR version are content; the builder brings them to 0.8, with the Guide's Tasks text on
Renew… and the times.

Contract: the doc comment of `clearCommandMarkdown(_:)` in `units/help/contract/HelpContract.swift` cites 5.4
instead of 5.3, as do the `clear-implements` tags that cite 5.3.

Expected radius: `units/help/src/ClearCommandHelp.swift`, `GuideContent.swift` (the Tasks section's text), the tags
that cite 5.3, Version History's 1.5.4 entry (`VersionHistory.swift`, content under 4.16); and the auditor's tests
for 5.4, which follow those of 5.3.

Product checks: none.

Hazards:
- H1: doesn't apply, the CLEAR Command window is one window (5.2, unchanged).
- H2: 5.1 and 5.2 still decide what the page says for a folder that isn't a CLEAR project; 5.4 changes only the
  list of commands.
- H3: doesn't apply, no menu or shortcut changes.
- H4: doesn't apply, the page is Markdown rendered as before; no new kind of element.
- H5: doesn't apply.
- H6: the block quote for a command that couldn't be asked is as in 5.3.
- H7: doesn't apply, the page is made again from what the command lists.
- H8: doesn't apply, one more section.
- H9: doesn't apply.
- H10: one more heading and table row, read as the others are.

Version: CLEARView 1.5.4 (15) (viewer-window CV-26-supersede).

Open questions for Gate 1:
- As in CV-15 to CV-25, the new tags lapse the checks of every clause tagged in the files that hold them.

Answers to the backward check (`findings/CV-26.md`, 2026-12-22):
- Flag 1: the Guide says the page lists every command of CLEAR 0.8.
- Open, `README.md` said CLEARView follows CLEAR 0.5: it says 0.8, in 1.5.4.

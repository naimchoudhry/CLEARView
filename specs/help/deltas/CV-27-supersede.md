---
kind: supersede
clauses: { supersede: ["4.16"], add: ["4.17"] }
ticket: CV-27
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: 1.5.5 (16) is a new release (project-files and viewer-window CV-27), which Version History lists first. 4.17 is
4.16 with Examples for the new release, the rule unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.17 instead of 4.16, as do the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: Version History's text, with an entry for the release (`VersionHistory.swift`); the Guide's text on
the Files list (`GuideContent.swift`); the tags in `HelpUnit.swift` and `app/AppServices.swift`; and the auditor's
tests for 4.17, which follow those of 4.16.

Product checks: none.

Hazards:
- H1: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H2: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H3: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H4: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H5: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H6: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H7: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H8: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H9: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.
- H10: doesn't apply, the change is a Version History entry and Guide text, on pages built as before.

Version: CLEARView 1.5.5 (16) (project-files CV-27-supersede).

Open questions for Gate 1:
- As in CV-25, the new tags lapse the checks of every clause tagged in the files that hold them (`HelpUnit.swift`,
  `VersionHistory.swift` and `app/AppServices.swift`), across help, view-options and viewer-window.

Answers to the backward check (`findings/CV-27.md`, 2026-12-23):

- Clauses that cite a superseded clause in passing (2.9 cites viewer-window#5.14) keep their text: each tombstone
  names the clause that took its place, and changing their words would take a clarify delta, with hand checks, for
  no change in behaviour. A departure from the rule that cross-references stay current, written here for the owner
  (input for CLEAR 0.9).

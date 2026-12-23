---
kind: supersede
clauses: { supersede: ["4.15"], add: ["4.16"] }
ticket: CV-25
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: 1.5.4 (15) is a new release (viewer-window CV-25-supersede), which Version History lists first. 4.16 is 4.15 with
Examples for the new release, the rule unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.16 instead of 4.15, as do the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: Version History's text, with an entry for the release (`VersionHistory.swift`); the tags in
`HelpUnit.swift` and `app/AppServices.swift`; and the auditor's tests for 4.16, which follow those of 4.15.

Product checks: none.

Hazards:
- H1: doesn't apply, the change is a Version History entry, text on a page built as before.
- H2: doesn't apply, the change is a Version History entry, text on a page built as before.
- H3: doesn't apply, the change is a Version History entry, text on a page built as before.
- H4: doesn't apply, the change is a Version History entry, text on a page built as before.
- H5: doesn't apply, the change is a Version History entry, text on a page built as before.
- H6: doesn't apply, the change is a Version History entry, text on a page built as before.
- H7: doesn't apply, the change is a Version History entry, text on a page built as before.
- H8: doesn't apply, the change is a Version History entry, text on a page built as before.
- H9: doesn't apply, the change is a Version History entry, text on a page built as before.
- H10: doesn't apply, the change is a Version History entry, text on a page built as before.

Version: CLEARView 1.5.4 (15) (viewer-window CV-25-supersede).

Open questions for Gate 1:
- As in CV-15 to CV-21, the new tags lapse the checks of every clause tagged in the files that hold them
  (`HelpUnit.swift`, `VersionHistory.swift` and `app/AppServices.swift`), across help, view-options and viewer-window.

Answers to the backward check (`findings/CV-25.md`, 2026-12-22): no flags and nothing open.

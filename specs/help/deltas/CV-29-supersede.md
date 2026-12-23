---
kind: supersede
clauses: { supersede: ["4.17"], add: ["4.18"] }
ticket: CV-29
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: 1.5.6 (17) is a new release (markdown-view CV-29-fix), which Version History lists first. 4.18 is 4.17 with
Examples for the new release, the rule unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.18 instead of 4.17, as do the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: Version History's text, with an entry for the release (`VersionHistory.swift`); the tags in
`HelpUnit.swift` and `app/AppServices.swift`; and the auditor's tests for 4.18, which follow those of 4.17.

Product checks: none.

Hazards:
- H1: doesn't apply, the change is a Version History entry, on a page built as before.
- H2: doesn't apply, the change is a Version History entry, on a page built as before.
- H3: doesn't apply, the change is a Version History entry, on a page built as before.
- H4: doesn't apply, the change is a Version History entry, on a page built as before.
- H5: doesn't apply, the change is a Version History entry, on a page built as before.
- H6: doesn't apply, the change is a Version History entry, on a page built as before.
- H7: doesn't apply, the change is a Version History entry, on a page built as before.
- H8: doesn't apply, the change is a Version History entry, on a page built as before.
- H9: doesn't apply, the change is a Version History entry, on a page built as before.
- H10: doesn't apply, the change is a Version History entry, on a page built as before.

Version: CLEARView 1.5.6 (17) (markdown-view CV-29-fix).

Open questions for Gate 1:
- As in CV-27, the new tags lapse the checks of every clause tagged in the files that hold them (`HelpUnit.swift`,
  `VersionHistory.swift` and `app/AppServices.swift`), across help, view-options and viewer-window.

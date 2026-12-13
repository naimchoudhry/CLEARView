---
kind: supersede
clauses: { supersede: ["4.12"], add: ["4.13"] }
ticket: CV-17
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.5.1 (12) (viewer-window CV-17-add), as the owner chose (2026-12-13), is a release, and the owner
chose (2026-12-13) that Version History lists it first: 4.13 is 4.12 with Examples for 1.5.1 (12), the rule
unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.13 instead of 4.12, as do the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: help's Version History text, with a 1.5.1 entry (`VersionHistory.swift`); the tags in
`HelpUnit.swift` and `app/AppServices.swift`; and the auditor's tests for 4.13, which follow those of 4.12. 4.13's
Examples read the version, 1.5.1 (12), that the release sets in `CLEARView.xcodeproj/project.pbxproj`. The Guide says
nothing of how a selected row looks, so it doesn't change.

Product checks: none.

Open questions for Gate 1:
- As in CV-15 and CV-16, the new tags lapse the hand checks of every clause tagged in the files that hold them
  (`HelpUnit.swift`, `VersionHistory.swift` and `app/AppServices.swift`): about 11 across help, view-options and
  viewer-window. The owner accepted that cost for this release (2026-12-13).

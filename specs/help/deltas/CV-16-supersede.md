---
kind: supersede
clauses: { supersede: ["4.11"], add: ["4.12"] }
ticket: CV-16
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.5 (11) (viewer-window CV-16-supersede), as the owner chose (2026-12-10), is a release, so Version
History lists it first: 4.12 is 4.11 with Examples for 1.5 (11), the rule unchanged. The Guide's Tasks and Evidence
sections say what the release adds: the Observations section, the Observation button and the steps in the hand
check's sheet, the Sign sheet's words, how a NOT RUN clause stands in the Evidence list, and what the Tasks list says
when a project's command lacks `todo` or doesn't say what it can do (the guide's content, 2.5). The spec's front
matter moves to `clear: 0.5`.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.12 instead of 4.11, as do the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: help's Version History text, with a 1.5 entry; the Guide's Tasks and Evidence sections
(`GuideContent.swift`); and the auditor's tests for 4.12, which follow those of 4.11. 4.12's Examples read the
version, 1.5 (11), that the release sets in `CLEARView.xcodeproj/project.pbxproj`.

Product checks: none.

Backward check (`findings/CV-16.md`), answered (2026-12-10): no flags.
- Open, the Guide: the builder left it out of the change, and has written it now: the Guide's Evidence, Tasks and
  Checking tasks off sections say what 1.5 adds, as this delta's Why says.
- Open, the 1.5 entry's words: free text, which follows viewer-window#16.19 and #16.21, as the auditor read it. No
  change.

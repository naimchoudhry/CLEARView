---
kind: supersede
clauses: { supersede: ["4.9"], add: ["4.10"] }
ticket: CV-14
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.4.1 (9) (viewer-window CV-14-supersede) is a release, so Version History lists it first: 4.10 is
4.9 with Examples for 1.4.1 (9), the rule unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.10 instead of 4.9, as do the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: help's Version History text, with a 1.4.1 entry; the Guide's CLEAR Projects section, which says
that the Tasks list needs a git clone of the project (the guide's content, 2.5); and the auditor's tests for 4.10,
which follow those of 4.9. 4.10's Examples read the version, 1.4.1 (9), that the viewer-window delta sets in
`CLEARView.xcodeproj/project.pbxproj`.

Open questions for Gate 1:
- As in CV-6 to CV-13: 4.10 names the newest release in its Examples, so each release supersedes it again.

Backward check (`findings/CV-14.md`), answered (2026-12-09): the two FLAGs, the Guide's new sentences and the 1.4.1
bullets, which no help clause words, are accepted as documentation, as in CV-11 to CV-13: the backward check found
them true to viewer-window#16.14 to #16.16. The Open item is this delta's own question.

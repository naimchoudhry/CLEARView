---
kind: supersede
clauses: { supersede: ["4.6"], add: ["4.7"] }
ticket: CV-9
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.2.2 (viewer-window CV-9-add) is a release, so Version History lists it first. 4.6's Examples named
1.2.1 as the newest release. 4.7 is 4.6 with Examples for 1.2.2 (6); the rule itself is unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.7 instead of 4.6.

Expected radius: help's Version History text, the Guide's lines on tabs, which now say that a tab can be dragged
to another place and name the items in a tab's shortcut menu, and its Windows section's line on Move Tab to New
Window. 4.7's Examples read the version, 1.2.2 (6), that the viewer-window delta sets in
`CLEARView.xcodeproj/project.pbxproj`.

Open questions for Gate 1:
- As in CV-6, CV-7 and CV-8: 4.7 names the newest release in its Examples, so each release supersedes it again.

Backward check (`findings/CV-9.md`), answered (2026-12-08):
- Flag, no clause (the Guide's lines on tabs and its Windows line): content, as in CV-6 to CV-8.
  viewer-window#10.12–10.14 are the clauses they describe, and the radius names them.
- Flag, evidence weaker than clause (the 1.2.2 bullet and the Guide's lines): accepted, as in CV-6 to CV-8. They're
  content; 4.7 fixes the page's layout and order.
- Open, the Guide's Windows line: inside the radius, which now names it.
- Open, the Guide's "from the top, with its find bar hidden": viewer-window#10.14 now says it in the clause itself,
  not only in its Decided note.

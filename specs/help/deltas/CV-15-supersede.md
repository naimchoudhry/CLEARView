---
kind: supersede
clauses: { supersede: ["4.10"], add: ["4.11"] }
ticket: CV-15
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.4.2 (10) (viewer-window CV-15-add), as the owner chose (2026-12-09), is a release, so Version History
lists it first: 4.11 is 4.10 with Examples for 1.4.2 (10), the rule unchanged. The spec's front matter moves to
`clear: 0.4` (PROC-11).

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.11 instead of 4.10, as do the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: help's Version History text, with a 1.4.2 entry; the Guide's Find in Project section, which says
what an invalid expression shows and would say what a search that runs too long shows (the guide's content, 2.5);
and the auditor's tests for 4.11, which follow those of 4.10. 4.11's Examples read the version, 1.4.2 (10), that the
release sets in `CLEARView.xcodeproj/project.pbxproj`.

Hand checks: by PROC-10's key, the new tags lapse the hand checks of every clause tagged in the files that hold
them: help's 1.1, 1.2, 1.3, 2.3, 2.4, 3.2 and 4.1 (`HelpUnit.swift`, `VersionHistory.swift` and
`app/AppServices.swift`), and through `app/AppServices.swift`, view-options#1.1 and #4.1 and seven of
viewer-window's (viewer-window CV-15-add). The Guide's sentence lapses help's 2.6 and 2.7 too (`GuideContent.swift`):
9 of help's 13 in all.

Open questions for Gate 1:
- As in CV-6 to CV-14, 4.11 names the newest release in its Examples, so each release supersedes it again. Each
  time, the tag in `app/AppServices.swift` changes, and that lapses the hand checks of every clause tagged there: 11
  across help, view-options and viewer-window. Examples that named no particular release as the newest, or the
  Version History page built in a file of `app/` of its own, would end that; neither is drafted here.
- Whether the Guide gains the sentence on a search that runs too long, at the cost of help's 2.6 and 2.7.

Backward check (`findings/CV-15.md`), answered (2026-12-09): no FLAG.
- Open, the Guide's new sentence in Find in Project and the 1.4.2 bullets, which no help clause words: accepted as
  documentation, as in CV-11 to CV-14. This answers the Open question above: the Guide gains the sentence.
- Open, "1.4.2 (10)" in 4.11's Examples, which no test ties to the project file: the app reads its version from its
  bundle (4.3), and help#2.3 and #4.1's hand check in `docs/hand-checks.md` now asks the person to see the installed
  copy's version, 1.4.2 (10), in Version History, with 1.4.2 first.

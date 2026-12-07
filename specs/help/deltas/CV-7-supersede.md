---
kind: supersede
clauses: { supersede: ["4.4"], add: ["4.5"] }
ticket: CV-7
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.2 (markdown-view CV-7-add) is a release, so Version History lists it first. 4.4's Examples named
1.1.2 as the newest release. 4.5 is 4.4 with Examples for 1.2 (4); the rule itself is unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.5 instead of 4.4.

Expected radius: help's Version History text, and the Guide's lines that describe front matter (Syntax Overview,
CLEAR Projects, the find bar's "What's searched" and one limitation). 4.5's Examples read the version, 1.2 (4),
that the markdown-view delta sets in `CLEARView.xcodeproj/project.pbxproj`.

Open questions for Gate 1:
- As in CV-6: 4.5 names the newest release in its Examples, so each release supersedes it again.

Backward check (`findings/CV-7.md`), answered (2026-12-07):
- Flag, no clause (the version in `project.pbxproj`): release housekeeping, as in CV-6, now named in the radius
  here and in the markdown-view delta's. No clause sets the version; `clear/rules.md` (Project docs) does.
- Flag, outside radius (README and `docs/hand-checks.md`): both are in the markdown-view delta's radius, the
  release's main delta.
- Flag, evidence weaker than clause (the release's text and the Guide's lines): accepted, as in CV-6. They're
  content; 4.5 fixes the page's layout and order.
- Flag, no clause (the Guide's lines on front matter): noted only; markdown-view#1.11 and #6.2 and
  viewer-window#12.6 are the clauses they describe.
- Open, 4.5 naming the newest release: the Gate 1 question above.
- Open, the "Folder pages" bullet: it speaks of front matter only, which a summary passes over as the page reads
  it (viewer-window#14.6); it claims nothing about the summary's other rules.
- Open, the 13 help hand checks: stale for the version and for help's own change (the Version History text), as
  in CV-6.
- Open, the Guide's line on searching for "kind: add": it says how the app is now; if Gate 1 changes that, the line
  changes.

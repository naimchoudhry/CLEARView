---
kind: supersede
clauses: { supersede: ["4.5"], add: ["4.6"] }
ticket: CV-8
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.2.1 (viewer-window CV-8-add) is a release, so Version History lists it first. 4.5's Examples named
1.2 as the newest release. 4.6 is 4.5 with Examples for 1.2.1 (5); the rule itself is unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.6 instead of 4.5.

Expected radius: help's Version History text, and the Guide's lines on the sidebar's shortcut menu and on editing in
Markdown Studio, which now name Edit in Markdown Studio and Edit All Files in Markdown Studio. 4.6's Examples read
the version, 1.2.1 (5), that the viewer-window delta sets in `CLEARView.xcodeproj/project.pbxproj`.

Open questions for Gate 1:
- As in CV-6 and CV-7: 4.6 names the newest release in its Examples, so each release supersedes it again.

Backward check (`findings/CV-8.md`), answered (2026-12-08):
- Flag, no clause (the Guide's lines on the sidebar's shortcut menu): content, as in CV-6 and CV-7.
  viewer-window#8.5–8.7 are the clauses they describe, and the radius names them.
- Flag, evidence weaker than clause (the 1.2.1 bullet and the Guide's lines): accepted, as in CV-6 and CV-7. They're
  content; 4.6 fixes the page's layout and order.
- Open, 4.6 naming the newest release: the Gate 1 question above.
- Open, the Guide's sentence on Markdown Studio's Open Documents In setting: kept, as it tells the reader where the
  files go; it changes if Markdown Studio's setting does. viewer-window#8.7's Example says the same.
- Open, the Guide stating that a folder with no files of its own leaves the item out: it says how the app is now;
  if Gate 1 changes that (viewer-window CV-8-add), the line changes with it.
- Open, the 13 help hand checks: stale for the version, as in CV-6 and CV-7; `docs/hand-checks.md` lists them.

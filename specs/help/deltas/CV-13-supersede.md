---
kind: supersede
clauses: { supersede: ["4.7"], add: ["2.8", "4.8"] }
ticket: CV-13
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.3 (7) (viewer-window CV-13-supersede) is a release, so Version History lists it first. 4.7's
Examples named 1.2.2 as the newest release. 4.8 is 4.7 with Examples for 1.3 (7); the rule itself is unchanged.
2.8 is new: the guide's Keyboard Shortcuts section has listed the sidebar's arrow keys since 1.2.2, which no clause
said, as 2.6 covers the menus' shortcuts only; CV-10's and CV-11's backward checks asked for a clause.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.8 instead of 4.7.

Expected radius: help's Version History text, with a 1.3 entry; the Guide's CLEAR Projects section, which says what
the line above the Evidence list's specs means (viewer-window#15.15), and whose line that the current tab's file
updates as it's saved then holds for a test file too (viewer-window#15.16); and the auditor's tests for 2.8. The
guide's arrow-key rows are already there. 4.8's Examples read the version, 1.3 (7), that the viewer-window delta sets
in `CLEARView.xcodeproj/project.pbxproj`.

Open questions for Gate 1:
- As in CV-6 to CV-9: 4.8 names the newest release in its Examples, so each release supersedes it again.
- 2.8 names the keys, not where in the section they're listed: they stay in "The sidebar" table, after the menus'
  shortcuts of "Windows and tabs".

Backward check (`findings/CV-13.md`), answered (2026-12-08):
- Flag, no clause (the Guide's text on the records line, and on test files that update as they're saved):
  accepted as the Guide's content (2.5), under `visible: true`, as CV-11 answered for its Evidence text.
- Flag, no clause (the wording of 1.3's bullets in Version History): accepted, as for every release: 4.8 asks for
  the heading and what the release brought.
- Flag, evidence weaker than clause (2.8's rows need only some description): taken. The auditor checks each row's
  words: "above or below" for Up and Down; "open", "close" and "folder" for one Right and Left row, and "open",
  "close" and "spec or clause" for the other.
- Open, where the rows sit: anywhere in the Keyboard Shortcuts section meets 2.8, which names the keys, not the
  table, as the delta's Gate 1 question said.
- Open, Right and Left in the search results: as 2.8 reads; the results have no folders to open.
- Open, the running version and Version History's first heading: as in CV-6 to CV-9.

Gate 1 again: these answers change the delta, and with it Gate 1's fingerprint, so Gate 1 is given again.

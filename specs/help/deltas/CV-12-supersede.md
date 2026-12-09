---
kind: supersede
clauses: { supersede: ["2.8", "4.8"], add: ["2.9", "4.9"] }
ticket: CV-12
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.4 (8) (viewer-window CV-12-supersede) is a release, so Version History lists it first: 4.9 is 4.8
with Examples for 1.4 (8), the rule unchanged. And the new Tasks list has keys of its own (viewer-window#16.7): Up
and Down select a task, and Return shows it. 2.9 is 2.8 with the Tasks list's rows.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.9 instead of 4.8.

Expected radius: help's Version History text, with a 1.4 entry; the Guide's Keyboard Shortcuts section, with the
Tasks list's rows, and its CLEAR Projects section, which says what the Tasks section shows, that
`clear/bin/clear todo` writes the list, that Refresh brings it up to date, that the app runs a project's
`clear/bin/clear` only once the person allows the project, and how a task is checked off; and its Getting Started
and Editing in Markdown Studio sections, which say that CLEARView changes no file itself (the guide's content,
2.5); and the auditor's tests for 2.9 and 4.9, which follow those of 2.8 and 4.8. 4.9's Examples read the version,
1.4 (8), that the viewer-window delta sets in `CLEARView.xcodeproj/project.pbxproj`.

Open questions for Gate 1:
- As in CV-6 to CV-13: 4.9 names the newest release in its Examples, so each release supersedes it again.

Backward check (`findings/CV-12.md`), answered (2026-12-08):
- Flag, no clause (the Guide's new text on Tasks, checking tasks off and allowing a project, and its "four"
  sections): accepted as the Guide's content (2.5), under `visible: true`, as CV-9 to CV-13 answered. What it says
  is viewer-window#12.12's and Requirement 16's, which their hand checks see.
- Flag, no clause ("Tasks for an agent, such as findings, have none"): taken: it was untrue of a report, which has
  Run…. The Guide now says that findings and backlog tasks have none.
- Flag, no clause ("CLEARView only reads your files: it never changes one", in Getting Started and Editing in
  Markdown Studio): taken. Both now say that CLEARView changes no file itself, and that in a project you allow,
  only the project's own `clear/bin/clear` writes, for a task you check off; README's "Read-only and safe" says the
  same.
- Flag, no clause (1.4's "No longer sandboxed" bullet): taken in part. "It still reads only what you open" goes, as
  viewer-window#7.7 makes no such claim; the bullet says that CLEARView changes no file itself and runs no program
  but an allowed project's `clear/bin/clear`. The settings' move stays, as what the person sees after the update,
  and the viewer-window delta names it under 7.7.
- Flag, evidence weaker than clause (2.9's Tasks rows need only "above or below" and some description): taken. The
  auditor requires "select" in the Tasks list's Up and Down row and "show" in its Return row, the words that set it
  apart from the other lists.
- Open, 4.9's version and the project's: as in CV-6 to CV-13.
- Open, whether the CLEAR Projects section's statements should be pinned: left as the Guide's content, as above.
- Open, Right and Left in the Tasks list: as 2.9 reads, which names Up, Down and Return; they change nothing there
  (viewer-window#16.7).

Gate 1 again: these answers change the delta, and with it Gate 1's fingerprint, so Gate 1 is given again.

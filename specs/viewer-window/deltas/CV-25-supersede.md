---
kind: supersede
clauses: { supersede: ["16.13"], add: ["16.24"] }
ticket: CV-25
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner asked (2026-12-19) why each hand check takes so long to record in CLEARView. Each confirmed action runs
`clear/bin/clear` with its arguments and then refreshes the list with `clear/bin/clear todo` (16.13), and the next
action waits for that refresh. PROC-23 (2026-12-21) brought one hand check from about 11 to about 4 seconds, of which
the refresh is about 3. Twelve hand checks recorded in a row still take about 50 seconds; with one refresh at the end
they would take about 18.

16.24 is 16.13 with one change: WHEN another action of the window waits as an action's run ends, the refresh is put
off to the end of the last action's turn, and a task whose action succeeded leaves the list at once
(`finishedTasks`), as it would after that refresh, unless one of its actions still runs or waits. A refresh is never
skipped: one put off runs at the end even when the last action couldn't start or was stopped before it ran. A task
whose action failed or was stopped stays, as the list has it, and the alert is as before. Opening another folder drops
a put-off refresh with what waits. A single action, and a Refresh asked for while actions run (16.23), are as before.

Contract: `ViewerModeling` gains `finishedTasks: Set<EvidenceTask.ID>`, read only.

Expected radius: `units/viewer-window/src/ViewerModel+RunningClear.swift`, `ViewerModel.swift`,
`ViewerTasksList.swift` and the contract; the auditor's evidence for 16.24 (16.13's evidence moves to it); README
(What's new), Version History and `docs/hand-checks.md`.

Product checks: viewer-window#16.24 eye (needs app: recording several hand checks in a row in the running app).

Hazards:
- H1: each window has a model and a queue of its own (16.23), so a second window's actions neither wait for nor
  refresh this one's.
- H2: doesn't apply, no action runs where `clear/bin/clear` can't (16.16, 18.8).
- H3: doesn't apply, no menu item or shortcut.
- H4: doesn't apply, the Tasks list is SwiftUI.
- H5: doesn't apply, no sheet, field or focus changes.
- H6: 16.24 says what a failed, stopped or unstarted run does to a put-off refresh: it still runs at the end.
- H7: a task that leaves the list early comes back if the refresh still lists it, as Open questions says.
- H8: doesn't apply.
- H9: the subject of the change: actions queued while one runs share one refresh at the end.
- H10: doesn't apply, nothing new on screen; a finished task leaves the list as a refreshed one would.

Trial: none. 16.24 sets no new look: a finished task leaves the list as a refresh would remove it, only sooner.

Version: CLEARView 1.5.4 (15), proposed.

Open questions for Gate 1:
- A finished task leaves the list before the refresh confirms it. If the refresh then still lists it (a hand check
  that needs another record, say), it comes back. The alternative is to keep it showing "Running…" until the end,
  which looks stuck when many are queued.
- 16.13 is cited by 22 other clauses for running one command at a time; those citations stay as they are, as with
  earlier supersedes (5.1 in CV-19). Its evidence and its hand check move to 16.24.

Answers to the backward check (`findings/CV-25.md`, 2026-12-22):
- Flags 1 and 2, a put-off refresh after a run that couldn't start or lacked its subcommand, and a run stopped while
  another waits: the auditor added tests for both to `TasksBatchTests.swift`.
- Flag 3, hiding a finished task is in the view: the view only leaves out the tasks in `finishedTasks`, which the
  tests check; the running app's step under 16.27 in `docs/hand-checks.md` checks the rest.
- Flag 4: the tests and fixtures no longer cite 16.13. Comments in the source still name it, as the tombstone says
  where its text went; they are not tags.
- Flag 5: `docs/hand-checks.md` names 1.5.4 (15).
- Open, a list written by a `clear/bin/clear todo` run elsewhere: 16.27 means the window's own run, the one that
  follows the actions; left as it is.

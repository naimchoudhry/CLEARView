---
kind: supersede
clauses: { supersede: ["16.1", "16.3", "16.6"], add: ["16.14", "16.15", "16.16"] }
ticket: CV-14
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.4.1 (9), a fix, as the owner chose (2026-12-09). On another Mac, the owner opened in 1.4 (8) a copy
of this project downloaded from GitHub as a ZIP, with no `.git`, and the Tasks list showed the alert "Couldn't
refresh the Tasks list", with a Python traceback from `clear/bin/clear`, again each time it was closed. Two causes:
`clear/bin/clear` stops at once in a folder with no `.git`, as it first asks git for the repository's top folder;
and 16.6 refreshes a list that is missing or out of date whenever the window becomes key, which closing the alert
makes it. A failed refresh writes no list, so each close refreshed, failed and showed the alert again. Reproduced on
2026-12-09: the project's `clear/bin/clear todo` in a copy with no `.git` gives the same traceback, and in the model
a failing refresh followed by three key-window events ran `todo` four times. The owner took the fix proposed that
day:
- 16.16, in place of 16.6: a refresh that ends with 16.9's alert stops the automatic refreshes in that window, until
  a refresh succeeds (one asked for by a click on Refresh, or by an action) or a folder is opened in the window,
  whatever made it fail. A refresh that was stopped changes nothing here. And before each reading of the list, the
  watcher's too, the Viewer asks the evidence reader whether the opened folder holds a git repository
  (evidence#6.4); where it last said no, nothing runs, not even for a click or an action, and 16.10 asks nothing;
  and when it says so, what runs stops, and what waits and 16.10's question go, as when another folder opens.
- 16.15, in place of 16.3: with no git repository, the line says "No git repository", as the Evidence list's line
  does (15.15), with no Refresh button.
- 16.14, in place of 16.1: with no git repository, no list, and under the line "Open a git clone of the project to
  list what remains to be done".

Contract: `ViewerTasks` gains `noRepository`, and the doc comments that cite 16.1, 16.3 or 16.6 cite 16.14, 16.15 or
16.16 instead. No entry point changes, so the auditor sandbox's stubs need none.

Expected radius: viewer-window (the contract; the model, `ViewerModel.swift`, for 16.16 and the new state; the Tasks
list, `ViewerTasksList.swift`, for 16.14's text and 16.15's line); the tests of 16.1, 16.3 and 16.6, which the
auditor tags 16.14, 16.15 and 16.16, with new ones for what they add; evidence (6.4, evidence CV-14-add); help
(Version History's 1.4.1 entry, help CV-14-supersede, and the Guide's CLEAR Projects section, for a folder with no
git repository); README (What's new, and the Tasks feature); the app's version, 1.4.1 (9), which is part of every
hand check's key; and `docs/hand-checks.md`.

Open questions for Gate 1:
- In Terminal, `clear/bin/clear` still ends with a Python traceback in a folder with no `.git`. A plain message there
  would be a process change (a PROC delta), left out: the app no longer runs it in such a folder.

The auditor's first round asked (2026-12-09):
- Whether a click on Refresh or an action runs in a folder with no git repository, where 16.16's Must-not says
  nothing runs: no. 16.15's line has no Refresh there and, with no list, there is no task to act on; the model
  refuses both too, once the reader has said so, as 16.16's Must-not and its Example now say.
- Whether a report of the watcher asks the reader about the repository before reading: yes; 16.16 now says so.
- 16.8, 16.9 and 16.10 still cite 16.1, 16.3 and 16.6: a citation follows the tombstone to 16.14, 16.15 and 16.16,
  as elsewhere in these specs (5.8 cites 5.3, 14.1 cites 14.3), so those clauses don't change.
- A refresh that was stopped neither ends with 16.9's alert nor succeeds, so by 16.16's words it neither starts nor
  lifts the stop: the clause needs no more words for it.
- 16.15's "No git repository" line and 16.14's text for it have no accessor in the contract: one would change an
  entry point, and so the sandbox's stubs, a process change. They are checked by hand, as the Tasks list's other
  texts are.

Backward check (`findings/CV-14.md`), answered (2026-12-09):
- FLAG, the `enqueue` check no test reached: it kept a question 16.10 asked before the folder lost its `.git` from
  running on Allow, while the question stayed open. 16.16 now says that when the reader says the folder holds no
  git repository, what runs stops, with no alert, and what waits and 16.10's question go, as when another folder
  opens (16.13), with an Example. The model does so where it reads that answer, and the check in `enqueue` is gone.
  This answers the fourth Open question too.
- FLAG, a stopped refresh: 16.16's words decide it, as a stopped refresh neither ends with 16.9's alert nor
  succeeds. The auditor adds tests for a refresh stopped by Don't Run This Project's clear (16.10), with and
  without an earlier alert.
- FLAG, comments citing 16.1 and 16.6 in the test oracles and fixtures: the auditor moves them to 16.14 and 16.16.
- Open, the hand-checked texts: as accepted above, with no accessor in the contract.
- Open, `NoEvidence`: meant. The shorter `makeModel` entry points, which older tests use, give no evidence reader
  and no clear runner, and a reader that finds nothing finds no repository either; the app's windows always have
  the evidence unit's reader (`app/AppServices.swift`).
- Open, Don't Run This Project's clear on the "No git repository" line: meant to stay. The folder may still be
  allowed from before, and the menu is how to stop allowing it; nothing runs there either way.
- Open, the refresh an action makes: it is a refresh like any other, so its alert stops the automatic refreshes
  too, as 16.16 reads. The auditor adds a test for an action whose refresh fails.

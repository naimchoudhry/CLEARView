---
kind: add
clauses: { add: ["17.1"] }
ticket: CV-18
tier: 2
emergency: false
visible: false       # the CLEAR Command window shows it (help CV-18-supersede)
---
Why: the CLEAR Command page lists only the subcommands the project's command offers (help#5.3), as the owner chose
(2026-12-13), and never asks to allow the project. 17.1: the model of the window in front runs
`clear/bin/clear capabilities` when asked, only in an allowed CLEAR project with a repository, in its turn with the
Tasks list's runs, and keeps what it lists, or why it couldn't run. The evidence auditor found (2026-12-13) that
16.17's Must not allows `capabilities` only just before a refresh's or an action's run; the owner chose (2026-12-13)
that 17.1 names itself the one other run, so 16.17 is unchanged.

Contract: `ViewerModeling` gains `isCLEARProject` (what 5.9 and 14.5 already go by, now public for the Help menu,
help#5.1), `isCheckingClearCapabilities`, `clearCapabilitiesFailure` and `checkClearCapabilities()`.

Expected radius: viewer-window (`ViewerModel.swift`, its two new properties; `ViewerModel+RunningClear.swift`, a
capabilities run in the queue of 16.13; `ViewerModel+Tasks.swift`, which forgets the failure when another folder
opens); the auditor's evidence for 17.1, with a fake runner as for 16.17.

Product checks: none. The check is the model's, and a fake runner reaches it.

Trial: settled with help CV-18 on `trial/CV-18` (the owner: "Looks right", 2026-12-13).

Version: part of CLEARView 1.5.1 (12), as the owner chose (2026-12-13).

Open questions for Gate 1:
- `ViewerModel+RunningClear.swift` is tagged with 9 clauses of Requirement 16, so the change lapses their hand
  checks; a separate file can't hold the run, which has to wait in the same queue.

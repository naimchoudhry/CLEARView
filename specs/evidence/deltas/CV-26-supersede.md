---
kind: supersede
clauses: { supersede: ["6.3"], add: ["6.6"] }
ticket: CV-26
tier: 2
emergency: false
visible: false
---
Why: CLEARView's command follows CLEAR 0.8 since PROC-26. Its `clear/todo.json` offers two things the reader drops:
the action `renew`, which renews with one record the hand checks a backward check's finding clears (PROC-24), and
`times`, set on a hand check's pass and fail, which asks a tool to send when the clause was shown and when it was
answered. The owner chose (2026-12-22) to bring the app to 0.8 in 1.5.4 (15), with CV-25.

6.6 is 6.3 with "renew" among the actions it names, and each action's `times`: true only where the file holds
`"times": true`. Anything else there is false, so a list doesn't become unreadable over a field a reader may ignore.

Contract: in `units/evidence/contract/EvidenceContract.swift`, `EvidenceTaskActionKind` gains `renew`, and
`EvidenceTaskAction` gains `times: Bool`, with `times: Bool = false` as the last argument of its initialiser, so
those who make one today don't change.

Expected radius: `units/evidence/src/TasksList.swift` and the contract; its consumer, the viewer-window unit, which
CV-26's viewer-window delta changes; the auditor's evidence for 6.6, which moves from 6.3's.

Product checks: none.

Hazards:
- H1: doesn't apply, the reader reads one file and keeps no window state.
- H2: doesn't apply, a list is read only where `todo` wrote one (6.4, 6.5 unchanged).
- H3: doesn't apply, no menu or shortcut.
- H4: doesn't apply, no rendered text.
- H5: doesn't apply, no focus.
- H6: doesn't apply, the reader runs nothing.
- H7: 6.6 reads the file as it is when asked, as 6.3 did; a list written by an older command, with no `times` or
  `renew`, reads as before.
- H8: doesn't apply, one more field per action.
- H9: doesn't apply, reading only.
- H10: doesn't apply, no screen.

Version: CLEARView 1.5.4 (15), with CV-25, as the owner chose (2026-12-22).

Answers to the backward check (`findings/CV-26.md`, 2026-12-22):
- Flag 1: the contract's doc comments cite 6.6.

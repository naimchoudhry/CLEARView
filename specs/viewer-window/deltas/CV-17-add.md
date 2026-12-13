---
kind: add
clauses: { add: ["15.21"] }
ticket: CV-17
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner found (2026-12-13) the Evidence list's selected row hard to read: the list draws it in the accent
colour, coral, and PASS in green and "By hand" in grey (15.3, 15.19) barely show on it. They chose (2026-12-13) the
light tint the Tasks list already marks its selected task with (16.7). 15.21: the Evidence list marks its selected
row, a spec, a clause or a test, with a light tint of the accent colour while the list has keyboard focus in the
active window, and a grey one otherwise, and the row keeps its colours.

Contract: no change.

Expected radius: viewer-window (`ViewerEvidenceList.swift`, which marks the row, with its own copy of the Tasks list's
way of stopping the table drawing its own selection, so that `ViewerTasksList.swift`, tagged with 16 clauses, and
their hand checks are left as they are; the auditor's evidence for 15.21, a hand check); README (What's new); help
(Version History); the app's version; and `docs/hand-checks.md`, for 15.21's hand check.

Product checks: viewer-window#15.21 (needs app: how the selected row looks in the running sidebar).

Trial: settled on the trial build `trial/CV-17` (PROC-17), installed beside the released app as CLEARView Trial:
the owner looked and said "Looks right" (2026-12-13), with no change to the clause.

Version: CLEARView 1.5.1 (12), a fix, as the owner chose (2026-12-13).

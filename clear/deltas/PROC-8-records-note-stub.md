---
kind: process
ticket: PROC-8
approved_by: Naim Choudhry 2026-12-08
---
Why: CV-13, part of CLEARView 1.3 (7), adds `evidenceRecordsNote(_:)` to viewer-window's entry point
(viewer-window#15.15). viewer-window's stub no longer satisfies its contract without it, so the evidence wouldn't
compile in the auditor's sandbox. And `clear/environment.md` doesn't say that the volume ignores case in file
names, which one of the auditor's first tests for evidence#1.4 tripped on, as CV-2's auditor had.

What this changes:
- `clear/sandbox/stubs/viewer-window/ViewerWindowUnit.swift`: a stub of `evidenceRecordsNote(_:)`, like the
  entry point's other members.
- `clear/environment.md`: a third file system section, with what was observed in a scratch folder: writing
  `z.swift` beside `Z.swift` writes to `Z.swift`.

Left as they are:
- `clear/bin/clear`, `clear/rules.md`, the role files and `clear/VERSION`.
- The other stubs: help's contract changes only a doc comment, and evidence's doesn't change.
- Reports, approvals and hand checks: no fingerprint covers `clear/sandbox/` or `clear/environment.md`, so none
  goes stale.

Tested on 8 December 2026: `clear worktree auditor evidence viewer-window help --export` made the sandbox, and
`swift build --build-tests` passed in it.

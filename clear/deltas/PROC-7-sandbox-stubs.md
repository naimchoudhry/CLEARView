---
kind: process
ticket: PROC-7
approved_by: Naim Choudhry 2026-12-08
---
Why: CV-11, part of CLEARView 1.2.2, adds a unit, `evidence`, and new members to viewer-window's entry point.
`clear worktree auditor --export` copies a stub of every unit that has a contract, and stops with "no stub for
evidence" when one is missing. viewer-window's stub no longer satisfies its contract, so the evidence wouldn't
compile in the sandbox. The evidence spec's Examples also make repositories with git (`git gc`, `git worktree
add`, `git init --object-format=sha256`), and `clear/environment.md` says nothing about git.

What this changes:
- `clear/sandbox/stubs/evidence/EvidenceUnit.swift`: new, a stub of `EvidenceEntryPoint`, like the other stubs.
- `clear/sandbox/stubs/viewer-window/ViewerWindowUnit.swift`: `import EvidenceContract`, and stubs of the entry
  point's new members: the `makeModel` that also takes an evidence reader and an Xcode editor, `makeXcodeEditor()`,
  `evidenceFileDocument(_:)`, `evidenceGate2Label(_:)`, `evidenceResultLabel(_:)`, `evidenceFlag(_:)` and
  `evidenceTestNote(_:)`.
- `clear/environment.md`: a new section, git, with what was observed in a scratch repository: where git is and
  its version, what `git gc --aggressive` and `repack` with `repack.useDeltaBaseOffset=false` store, what
  `git init --object-format=sha256` and `git worktree add` write, and that loose objects are read-only. And a
  second file system section: the folder enumerator's `/private/var` paths, and the decomposed names
  `Data.write(to:)` stores, which three of the auditor's first tests for evidence tripped on. And a section on
  process limits: lowering `RLIMIT_NPROC` stops programs starting, and setting the old limits back fails, which
  made the auditor's second round of tests for evidence hang the test run.

Left as they are:
- `clear/bin/clear`, `clear/rules.md`, the role files and `clear/VERSION`.
- Reports, approvals and hand checks: no fingerprint covers `clear/sandbox/` or `clear/environment.md`, so none
  goes stale.

Tested on 8 December 2026: `clear worktree auditor evidence viewer-window --export` made the sandbox, and
`swift build --build-tests` passed in it.

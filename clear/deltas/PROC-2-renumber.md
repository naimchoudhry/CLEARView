---
kind: process
ticket: PROC-2
approved_by: Naim Choudhry 2026-12-08
---
Why: on 6 December 2026 the owner renumbered CLEAR so that its version shows it is still an experimental draft.
CLEAR 1.3 is now 0.3, and 1.0 to 1.2 are now 0.0 to 0.2. No rule changed.

What this changes:
- `clear/rules.md`, `clear/VERSION` and the drafter's front matter template name CLEAR 0.3.
- The `clear` command names CLEAR 0.3 in its description, in `--version` and in the reports it writes. Its own
  version stays 0.2.0, which isn't tied to CLEAR's.
- README.md's How it's built names CLEAR 0.3.

Left as they are:
- Each spec's front matter (`clear: 1.3`). Changing it changes the spec's fingerprint, which would make every Gate 1
  approval and hand check stale, so each spec moves to `clear: 0.3` with its next delta. Nothing reads the value.
- PROC-1, the CV deltas and findings, and the reports, approvals and hand checks on `clear-records`, which say what
  was true when they were written.

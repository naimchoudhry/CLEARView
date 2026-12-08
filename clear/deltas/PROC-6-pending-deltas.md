---
kind: process
ticket: PROC-6
approved_by: Naim Choudhry 2026-12-08
---
Why: every process delta here says `approved_by: process owner (pending)`, and nothing reads that line. A change
to the process zone can be merged without the process owner signing it, and nothing says so. This makes `check-pr`
say so.

What this changes:
- `clear/bin/clear`: `check-pr` prints one more line, `clear/process`. It lists each file in `clear/deltas/` whose
  `approved_by` is missing, empty or holds the word "pending", in any case. With none it says pass.
- `clear/rules.md`: the Checks section names the new line.

How a delta is signed: the process owner replaces the line with their name and the date, as in
`approved_by: A. Person, 8 December 2026`, and commits it. An agent writes the delta as pending and never signs it.

Report only: the line never fails `check-pr`, as `clear/approvals` doesn't. Six deltas are pending today, this one
included, and a failing check would stop every merge until all were signed. To make it fail, write a new delta.

Left as they are:
- `clear/VERSION` and the command's version, 0.2.0. No verdict changes, so no report goes stale.
- Clauses, contracts, evidence, records and the other checks.

Not checked: who wrote the name. The line is text in a file, and the commit's author and Role trailer are the only
sign of who changed it. Nor does the check look at whether a change to the process zone came with a delta at all.

Tested on 8 December 2026:
- Here, `clear check-pr` on a change of no files, before this delta was written: the line listed the five
  deltas then here, and it exited 0.
- The same function was tested in a scratch clone of the CLEAR-Principles repository (its PROC-5): signed
  deltas weren't listed, a delta with no `approved_by` line was, and with every delta signed the line said pass.

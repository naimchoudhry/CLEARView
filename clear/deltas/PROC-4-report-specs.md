---
kind: process
ticket: PROC-4
approved_by: Naim Choudhry 2026-12-08
---
Why: on 7 December 2026 the CLEAR reference gained a rule from Markdown Studio's PROC-5 and PROC-7: evidence that
several specs share runs once, and `clear report` takes any number of specs (`clear report [spec…]`). CLEARView's
`clear` command (0.2.0) is behind that in one place, and this delta records the gap. It changes no file but itself.

The gap:
- `clear report` takes one spec, or none for every spec. It can't be given several.

What it costs here, with six specs:
- When some specs are stale, their reports are written one at a time, and an audit target that two of them share
  runs again for each.
- The other way, `clear report` with no name, runs each target once but also reports on the specs that are
  current. A report is filed under its five fingerprints alone, so each of those writes over the file that is
  already there, and only the history of `clear-records` keeps the earlier report.

What already matches the reference:
- `clear check-pr` collects the audit targets of the specs it checks and runs each once, with one seed. So does
  `clear report`, whether it is given one spec or none.

To close it: take Markdown Studio's PROC-7 change to `cmd_report`, so that `clear report help markdown-view` builds
once, runs each target once and writes one report for each spec named. That is a change to `clear/bin/clear` only,
with no clause, contract or evidence change, and `clear/VERSION` stays as it is, so no report goes stale.

Left as they are: reports, approvals and hand checks. No fingerprint covers `clear/deltas/`, so none goes stale.

---
kind: process
ticket: PROC-12
approved_by: Naim Choudhry 2026-12-09
---
Why: Markdown Studio's PROC-9, written on 9 December 2026 to take CLEAR 0.3 and 0.4 there, ported its command from
CLEARView's. It added three of CLEAR 0.3's rules that CLEARView's command never kept, and fixed two faults that
CLEARView's command has too. The owner asked the same day for them to be ported here once PROC-11 was committed
(6bb2805).

What this changes:
- `clear/VERSION`: `command: 0.4.0`. Each change below could alter a verdict, so the command takes a new version,
  and every report goes stale and is written again (PROC-11). A hand check's key holds no file in `clear/`, so no
  hand check lapses.
- Checks from the base (CLEAR 0.3): when a change edits `clear/bin/clear`, `check-pr` runs the base's copy and
  exits with its result, so a change can't choose the checks that judge it. `--own` tries the change's own copy.
  Before, `check-pr` always ran the change's copy.
- One report per run (CLEAR 0.3): a report is filed under its five fingerprints and its run,
  `<fingerprints>-<run>.json`, where the run is its UTC time and seed, and it records the run as `run`. Before, a
  second run on the same fingerprints wrote over the first, so running again until a pass hid a failure. A run whose
  evidence doesn't build writes no report, as it judged nothing; before, it wrote a FAIL for every clause.
- Failures a re-run can't clear (CLEAR 0.3): a spec is CURRENT when the latest report for its fingerprints is PASS
  and no report for them failed a test. After a failed run it is BLOCKED: `status` names the run that failed and says
  a re-run can't clear it, and `report` exits non-zero even when its own run passed. `todo` lists "A report for
  <spec>" with that reason and with no command or action, as running the report again can't clear it; CLEARView
  shows such a task with no copy button and no shortcut menu (viewer-window#16.4). A failed hand check isn't a run:
  it stands until a person records a passing one, as PROC-10 has it.
- The "func" misread: `.disabled(` was looked for in a test's attributes cut at the first "func ", so a test whose
  name says "func " lost them, and its skip was read as a failure. The attributes are now read from after the name,
  up to `func` and a name.
- The leftover test process: a target that runs past its time limit is stopped with every process under it.
  `swift test` runs the tests in a helper with a process group of its own, and stopping `swift test` alone left the
  helper running. A test that gave no result in a target stopped this way says so, "no result: HelpAudit hung and
  was stopped after 900 s", where it said "did not run": the lines the old note looked for are lost when the target
  is stopped. Markdown Studio's PROC-9 has the same note.
- `clear/rules.md`: a paragraph in Checks on checks from the base, one report per run, and when a spec is current.

Where this departs from CLEAR 0.4: nothing new. PROC-11's departures stand.

Left for the owner to decide:
- CLEARView's Evidence list shows each spec's newest report (evidence#2.3). After a failed run and a passing re-run
  on the same files it shows the passing run's results, while `status` says BLOCKED and the Tasks list says why.
  Showing the state there takes a delta to evidence and viewer-window.
- `check-pr`'s base is `main`, as before. Until main has this command, `check-pr` on develop runs main's copy,
  command 0.2.0 from 1.4.1, which keys a hand check to its whole spec (before PROC-10). On this change it passed
  every check, but listed all 81 of viewer-window's hand-checked clauses as blocking the release, as the split
  changed the spec's units. `check-pr --own` and `status` give the count this command keeps. The first release after
  this change is judged that way; from then on main's copy is this one.
- Markdown Studio's PROC-9 isn't committed there yet. If it changes any of these before it is, they can be ported
  again.

Compared on 9 December 2026: the old command (0.3.0, at 59a14f7) and the new one, in a clone of develop at 59a14f7
with a copy of the records, so that no real record was written. The new one kept the old `clear/VERSION` there until
the change was committed in the clone, so that only its logic differed.
- `status`, `status viewer-window`, `ids`, `ids --base main`, `tags`, `fingerprint viewer-window`, `ledger evidence`
  and `radius help`: the same output.
- `evidence` for every spec on seed 424242: the same output, line for line, from the first new command and from the
  final one: the same outcome for all 1,491 tests (1,329 passed, 162 skipped) and the same verdict for all 7 specs.
- A trial file in help's evidence for each change, taken out again after it:
  - A disabled test named "help#4.10: a PROC-12 trial named after the func keyword": the old command read its skip
    as a failure, "BLOCKED by 4.10"; the new one gave PASS.
  - A test that slept for 900 s, with a 30 s limit: the old command left the test helper running, moved under
    launchd in a process group of its own; the new one left no process, and each test of the target with no result
    said "no result: HelpAudit hung and was stopped after 30 s". Both gave the same verdict. Outside the clone, a
    process whose child had a process group of its own: `kill` left the child running, and `kill_tree` stopped both.
  - A test that failed when an environment variable was set, run once with it and once without, on the same files:
    the new command wrote two reports, `…-20261209T135851Z-150639020591438.json` (FAIL) and
    `…-20261209T135859Z-113868988823788.json` (PASS); help was BLOCKED after both, and `report` exited 1 both times.
    `status` named the failed run, and `todo` listed "A report for help" with that reason and no command or action.
    The old command wrote the second report over the first, and help was CURRENT.
  - A test file that doesn't compile: the new command wrote no report and exited 1; the old one wrote a report in
    which every clause failed, "the evidence did not build".
- With the change committed in the clone: `check-pr --base HEAD~1` ran 0.3.0's copy, and `--own` this one; both passed
  every check. `check-pr` against main ran 0.2.0's copy, as above, and passed every check; `--own` passed every
  check, viewer-window "PASS · NOT RUN ×48".
- In this checkout afterwards: `--version` says "clear 0.4.0 (CLEAR 0.4)", and `tags` and `ids` pass. Every spec was
  STALE by its environment fingerprint alone until one `report` run wrote all seven reports under the new names, all
  PASS, viewer-window "PASS · NOT RUN ×48". `check-pr --own` passed every check, and `check-pr` ran main's copy,
  which passed every check and listed viewer-window's 81 clauses, as above. No hand check lapsed.

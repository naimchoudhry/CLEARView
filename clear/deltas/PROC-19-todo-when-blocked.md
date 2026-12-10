---
kind: process
ticket: PROC-19
files: [clear/bin/clear, clear/rules.md]
---
Why: `clear todo` lists a spec's hand checks and observations only while the spec is current. Once a check on the
built product fails, a person's hand check or the auditor's observation, the next report fails that clause and is
blocked by it, and from then on `todo` lists for the spec only "A report for <spec>: Its report says BLOCKED by …",
offered to run again, which can't clear it. It lists none of the spec's checks on the built product, among them the
only task that clears a failed observation without a change to the code: the person's hand check that overrules it,
for which the command writes "Fix the code, or check it by hand to overrule the observation" and which no list
showed. `status <spec>` still lists them. The gap came with PROC-16 and was found while comparing PROC-18; CV-16's
release would meet it the first time an observation failed. The owner chose (10 December 2026) to close it before
CV-16.

What this changes:
- In `clear todo`, a spec whose report is blocked not by a failed test but by checks on the built product, or by
  clauses without evidence at Tier 0 to 2, has its hand checks and observations listed as a current spec's are: the
  hand check of each clause whose check failed, with its reason, those drawn or named for a person, and the auditor's
  observations.
- Its report is still listed there, but offered to run again only once a new one wouldn't be blocked: when none of
  those checks fails and every clause has the evidence its Tier needs. Until then its reason says what would block a
  new one, such as "15.3 fails on the built product until the code changes or a person's passing hand check overrules
  it" or "3.3 has no evidence", and it names no command.
- `selftest`'s observed step follows its clause on to a report that its failed observation blocks: `todo` then lists
  the clause's hand check and no run, and after a person's pass, a run.
- `clear/rules.md` says when `todo` lists a blocked spec's checks and offers to run its report.
- Nothing else: a spec that is current, stale or has no report is listed as before, and so is one a failed test
  blocks, whose report has no run (PROC-12); the Gate 2 approval still waits for a current report; the verdicts, the
  reports, `status` and the checks are as they were. No verdict can change, so the command stays 0.5.0, and the
  reports stand.

Where this departs from CLEAR 0.5: nowhere. 0.5 has `todo` list what remains to be done, and a blocked spec's checks
on the built product are part of it.

For CLEAR 0.6:
- The interface could say that `todo` lists the checks on the built product of a spec they block, and offers to run a
  report only where a new one could say something else, so that a viewer of any project shows what clears a block.

Left for the owner to decide: nothing.

Compared on 10 December 2026, in scratch clones of this repository at develop (PROC-17, c9eff84) with PROC-18
committed on it and signed in the clone, a copy of the records and no remote, so that no real record was written,
each run of a command under a cap of processes and time that none reached:
- PROC-18's fixture, on which viewer-window's clauses stand in every state a check on the built product can give,
  taken on step by step, with `status`, `status viewer-window` and `todo` run by the old command (PROC-18's) and the
  new at each step. `status` printed the same at every step, and the two commands' reports at the first step were the
  same but their run, time and seed.
  - Blocked by 15.3, which the clone's owner failed by hand, and 16.11, which the auditor saw fail: the old `todo`
    listed only the report, with a run. The new one listed the hand checks of 15.3 and 16.11, with their reasons, of
    16.7, 16.8 and 16.10, which the sample drew, and of 16.12, which a delta clarifies, and the observations of 16.13
    and 16.14, which is what `status viewer-window` gives as failed or waiting; and the report, with no run.
  - After the owner's pass of 16.11 overruled the observation, and again after a report then blocked by 15.3 alone:
    the same without 16.11, and no run.
  - After the owner passed 15.3: the new `todo` offered to run the report, and the next report was PASS · NOT RUN ×6,
    current, with the same tasks from both commands.
  - A clause the drafter added to web-content-safety, at Tier 2, with no test: its report was blocked, and the new
    `todo` offered no run, saying 3.3 has no evidence, where the old one offered one.
  - A test of help#1.1 that the auditor made fail: both listed its report with no run, as PROC-12 has it.
- `selftest` passed all 24 steps in 281 seconds, while other reports ran. Its observed step followed view-options#1.1
  to a report BLOCKED by 1.1, where `todo` listed the hand check and no run, and, after the person's pass, a run. A
  copy with the new `selftest` and the old `todo` failed that step alone. On the good change and the 15 bad ones that
  `selftest` made, kept in its clone, the old command and the new, each with `--own` against the clone's main,
  printed the same.
- This change, committed in the clone as the toolsmith, with Claude Code (desktop app) and claude-opus-5-5, on
  PROC-18: with `--own` against develop, `clear/process` failed on the delta and its two files until the delta was
  signed in the clone, and then every check passed. As you'd run it against develop, develop's copy (PROC-18's)
  judged it and passed every check. Against main, main's copy (8326154) judged it and passed every check, reporting
  only that PROC-13 to this delta have no `approved_by` line, as that copy is from before PROC-14. `todo` then listed
  nothing: every report stood.

Expected radius: `clear/bin/clear`, `clear/rules.md` and this delta. No spec, contract, evidence, code or record
changes, and the reports stand.

---
kind: process
ticket: PROC-18
files: [clear/bin/clear, clear/rules.md]
---
Why: CV-16, CLEARView's change for CLEAR 0.5, is to show for each clause whose tests came back NOT RUN whether a
person checked it on the built product, the auditor observed it, or it waits, and for whom, and opens the auditor's
observation. The command works that out (PROC-16), and `status` prints it, but nothing a tool reads holds it:
`clear/todo.json` lists only what waits, and a report says PASS for a clause checked either way, with who in the
words of its `notes`. CLEAR 0.5 has a tool rely only on what the command's interface gives it, never on the words it
prints: its `todo.json` rule came from a viewer that read one project's own output and failed on another's. A hand
check of a clause drawn from the auditor's observations doesn't name the observation either, so the person can't see
what the auditor did and saw. The owner chose (10 December 2026) to have the command say both before CV-16 is
drafted.

What this changes:
- `clear report`: each row of a clause whose tests came back NOT RUN holds `product_check`, and no other row does;
  the words of its `notes` stay as they are. The field holds:
  - `by`: whose check the row's result rests on, `person` for a person's hand check or `auditor` for the auditor's
    observation, a check that passed for a PASS and failed for a FAIL; null while the clause waits, as NOT RUN.
  - `waits`: whom it waits for, `person` or `auditor`; null once a check settles it.
  - `observation`: the file that holds the auditor's standing observation of the clause, such as
    `specs/viewer-window/observed/1.4.2-10.md`, or null.
- `clear todo`: a hand check names that file as its `path`, where an observation of its clause stands: one drawn for
  a person, one the auditor saw fail, and any other the auditor observed before a delta named the clause. `path` is
  one of the fields CLEAR 0.5 lets a task name. A click on a hand check in CLEARView still opens its clause, which
  comes before a path (viewer-window#16.5).
- `clear/rules.md` says what `product_check` holds and what a hand check's `path` names, and that `product_check` is
  the project's own.
- Nothing else: the verdicts, the release lines, what `report`, `status` and `todo` print, the checks and the
  records' other fields are as they were. No verdict can change, so the command stays 0.5.0, and the reports stand: a
  report written after this holds the field, and one written before doesn't.

Where this departs from CLEAR 0.5:
- `product_check` is this project's own, as 0.5 has no field for it. 0.5 says a file that a tool outside the
  repository reads is added to CLEAR's page first, and until then only the project's own tools may use it. CLEARView
  is this project's own tool, and also a viewer of other projects, so CV-16 is to show `product_check` where a report
  has it and to work without it, from what 0.5's interface gives.
- CLEARView has read the records since 1.0 (evidence, Requirement 2): a report's `verdict`, `written_at` and its
  rows' `id`, `result` and `notes`, and a Gate 2 approval's fields. 0.5 fixes what a record holds but not its fields'
  names, so this reading was already outside the interface; this delta adds one field to it.

For CLEAR 0.6:
- The interface could say how each NOT RUN clause stands, in a file a tool reads: a field of the report's rows, as
  here, or a list beside `todo.json`. Without it, a viewer can show what waits but not who checked what.
- The records' fields could be named on the page, as the interface's files are, since a viewer reads them.

Left for the owner to decide: nothing.

Compared on 10 December 2026, in scratch clones of this repository at develop (PROC-17, c9eff84), with a copy of the
records and no remote, so that no real record was written, each run of a command under a cap of processes and time
that none reached:
- A fixture in which viewer-window's clauses stand in every state a check on the built product can give: the builder
  changed a file that 16.2, 16.4, 16.5 and 16.7 to 16.15 are tagged in, so their hand checks lapsed; a delta
  clarified 16.12; the auditor observed 16.2, 16.4, 16.5 and 16.7 to 16.10 passing and 16.11 failing, and 16.2, 16.4
  and 16.5 were drawn for a person; then the clone's owner passed 16.2 and 16.15 by hand and failed 15.3.
- Reports of viewer-window, help, view-options and evidence, by the old command (c9eff84's) and then the new, on the
  same tree and records: each the same but its run, time and seed, with the same verdict and release line, and every
  row the same in its id, result, tests, lines and notes. `product_check` was on exactly the rows whose tests came
  back NOT RUN, 82 of viewer-window's 120, 13 of help's 17, 10 of view-options' 21 and 1 of evidence's 19, and said
  what each row's notes say. On viewer-window, BLOCKED by 15.3 and 16.11, it gave a person on 71 passing rows and on
  15.3, the auditor on 16.7 to 16.10 and on 16.11, a wait for a person on 16.4, 16.5 and 16.12 and for the auditor on
  16.13 and 16.14, and the observation file on 16.2, 16.4, 16.5, 16.7 to 16.10 and 16.11.
- `status`, `status viewer-window` and `todo` printed the same with either command, and `todo` wrote the same tasks.
  As viewer-window was BLOCKED, `todo` listed none of its hand checks, only its Gate 1 tasks and a report to run,
  which can't clear it: a gap from PROC-16 that this change leaves as it was.
- The clone's owner then passed 15.3 and 16.11 by hand, which overruled the failed observation, and viewer-window's
  next report was the same by each command, PASS · NOT RUN ×5, with 16.11 by a person beside the auditor's
  observation. `todo` listed the same eight tasks with either command, among them the hand checks of 16.4, 16.5 and
  16.12 and the observations of 16.13 and 16.14; with the new one, the hand checks of 16.4 and 16.5 named the
  observation file as their `path`, and that of 16.12, which has no observation, named none.
- `selftest` passed all 24 steps in 263 seconds, while other reports ran, and left nothing running. On the good
  change and the 15 bad ones it made, kept in its clone, the old command and the new, each with `--own` against the
  clone's main, printed the same, every check and every problem line.
- This change, committed in the clone as the toolsmith, with Claude Code (desktop app) and claude-opus-5-5, on
  PROC-17: with `--own` against develop, `clear/process` failed on the delta and its two files until the delta was
  signed in the clone, and then every check passed. As you'd run it against develop, develop's copy (PROC-17's)
  judged it and passed every check. Against main, main's copy (8326154) judged it and passed every check, reporting
  only that PROC-13 to this delta have no `approved_by` line, as that copy is from before PROC-14. `todo` then listed
  nothing: every report stood.

Expected radius: `clear/bin/clear`, `clear/rules.md` and this delta. No spec, contract, evidence, code or record
changes. The reports stand; the agent writes them again so that every current one holds the field.

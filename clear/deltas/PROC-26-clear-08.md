---
kind: process
ticket: PROC-26
files: [clear/bin/clear, clear/VERSION, clear/rules.md, clear/roles/builder.md, clear/models.yaml]
---
Why: the last of three process changes that move CLEARView to CLEAR 0.8, as the owner chose on 22 December 2026.
PROC-24 took 0.8's rules for hand checks and PROC-25 its rules for deltas. This one takes what 0.8 asks of the
command itself, its context budgets and its interface, and sets `clear: 0.8`.

What this changes:
- Ceilings. Besides its time limit, every run is stopped once more than 64 processes run under it at once, or once
  it has filled more than 4 GB of disk (`CLEAR_MAX_PROCESSES`, `CLEAR_MAX_DISK_GB`). It stops as a run past its time
  limit does: it ends what it started, writes no record, fails with status 125 and says which ceiling. A cold build
  of the units reaches 23 processes and 0.45 GB, so the defaults leave room for real work and stop a runaway, such as
  the copy that started itself about 10,000 times, within a second. The command reads both once a second.
- One run to a folder. A run that writes a record or builds and runs the evidence takes the checkout's lock:
  `evidence`, `report`, `check-pr`, `selftest`, `approve`, `handcheck`, `renew`, `sign` and `worktree`. A second
  one in the same worktree waits up to a minute (`CLEAR_LOCK_WAIT`), saying what it waits for, and then refuses,
  naming the run that holds the lock. The runs a run starts itself, such as main's copy under `check-pr`, share its
  lock. `status`, `todo`, `capabilities` and the other read-only subcommands run beside it, so CLEARView's Tasks list
  still refreshes while a report runs.
- A run whose files change doesn't count. `report` takes each spec's fingerprints before the evidence runs and
  again after, and writes no record when they differ. `check-pr` compares HEAD, the changes and the untracked files
  at its start and its end, and fails `clear/evidence` when they differ.
- A temporary folder for each run. The programs a run starts get it as `TMPDIR`, so the tests' settings, caches and
  files go there, and it is removed when the run ends. The evidence already writes its files and settings suites
  under the temporary folder, so no test changes. Your temporary folder holds seven `clear-audit-defaults-*`
  folders from earlier runs today; runs under this command leave none.
- Context budgets. `clear/models.yaml` sets `unit_budget: 100000` and `regen_budget: 40000`, in tokens counted as
  characters divided by four. `status` ends with the units over the unit budget and the files over the regeneration
  budget; `status <spec>` lists each of the spec's units and every file over. The regeneration budget replaces the
  builder's 200-line rule: a file over it is patched. Today three units are over the unit budget, viewer-window
  (about 353,000), evidence (152,000) and markdown-view (105,000), almost all of it their evidence, and 29 of 73 files
  are over the regeneration budget. The 200-line rule put 17 files out of reach of regeneration; 40,000 puts 29,
  and the two sets share only 9: a short file whose evidence is heavy now counts as large, and a long file with
  little behind it as small. Both numbers are the owner's to change before signing.
- `clear: 0.8` and command 0.8.0. The ceilings can stop a run, and `report` can now refuse to write, so the version
  moves, and every report runs again. `capabilities` says 0.8.
- A fault PROC-25 brought in is put right. Once `clear/hazards.md` was committed, `selftest`'s clone had it, and the
  delta of its good change answered no hazard, so the good change was reported and the step failed. PROC-25's own
  `selftest` passed only because the file wasn't committed yet. The deltas `selftest` writes now answer each hazard.
- The rules and the builder's role file say all this. `selftest` adds two steps: with the clone's lock held, a hand
  check waits, refuses and writes nothing while `status` runs, and is written once the lock is free; and `evidence`
  from a cold build, under a ceiling of 3 processes and then of 1 MB, stops each time, naming the ceiling, leaving
  nothing running and no run folder.

The interface CLEAR 0.8 fixes, and this command:
- Required, all present: `status`, `fingerprint`, `ids`, `evidence`, `report`, `check-pr`, `capabilities`,
  `selftest`.
- Named, present: `radius`, `worktree auditor`, `ledger`, `todo`, `sign`, `approve`, `handcheck`, `renew`.
- Named, left out, for the reasons PROC-17 gives: `examples` (the Examples here are prose that the auditor's tests
  take in, not inputs an oracle can run), `matrix` (no release here needs a traceability matrix: every spec is Tier 2
  or 3) and `qualify` (there is no qualification set yet).
- The project's own: `tags`.
- `clear/todo.json` keeps format 1 and the task kinds 0.8 lists. A renewal is a `handcheck` task with the `renew`
  action, and a hand check's Pass and Fail have `times: true`, as 0.8 describes. The working copy of the 0.8 page
  names `renew` and the actions; the published page doesn't yet.

What CLEARView does with it: nothing yet. It reads `capabilities` and `clear/todo.json`, neither of which changes
shape. A queued action that finds the lock held waits up to a minute and then shows the command's refusal, as it
shows any failure. Renew, and the shown and answered times, come in the app's own delta.

Where this departs from CLEAR 0.8:
- The command stays a script in `clear/bin/`, with the project's facts in it, as the owner chose. 0.8 prefers one
  command, installed and pinned, with the facts in a settings file.
- `check-pr` and `report` build and run in the checkout, not in a copy made for the run: a copy would rebuild the
  units from nothing every time. Instead an edit made while they run makes them record nothing and fail, as above,
  so what they judge is still what was there.
- The disk ceiling is the drop in the volume's free space, so another program filling the disk counts too. A ceiling
  on the run's own files alone would mean walking the build folder every second.
- The context budgets are reported by `status` and fail nothing. The units over the budget aren't split here: each
  split is a Move delta of its own, for the owner to schedule.
- How long `status` and `todo` take isn't recorded at each run. PROC-23 measured it (a hand check takes about 4
  seconds), and nothing in this change makes either slower: `status` reads the source files once more, adding under a
  second.

Expected radius: `clear/bin/clear`, `clear/VERSION`, `clear/rules.md`, `clear/roles/builder.md` and
`clear/models.yaml`. No Source, Evidence or Derived file changes. Every report goes stale through the command's
version, and through `clear/VERSION`, which the environment fingerprint holds.

What was compared: the command as PROC-25 committed it (0.7.0, at aa3cc94) and this one, on the clones of the
repository used for PROC-25, each with a copy of `clear-records` and no remote. Each ran `todo`, `todo --base v1.5`
and `status`, and wrote hand checks with a real note, the old placeholder and a blank one. One of the 31 states,
a release whose tag moved, can't be set up now that `v1.5.3` exists, so 30 were compared, as they were for PROC-25,
whose delta says 31. Of 419 outputs, every difference was in `status`: the same lines, then one more, saying no
context budgets are set, as those clones have no budgets in `clear/models.yaml`. No exit status, task, verdict,
state or written record differed. In this checkout,
with the lock held by a running `evidence`, a second `evidence` waited two seconds and refused, naming it, while
`status` ran; `evidence` under a ceiling of one process stopped at once and left nothing running; and the test
runner ran with the run's folder as `TMPDIR`, which was gone afterwards. `selftest` passes, with its two new steps,
after the last change.

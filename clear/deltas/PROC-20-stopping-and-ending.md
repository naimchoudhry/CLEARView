---
kind: process
ticket: PROC-20
files: [clear/bin/clear, clear/rules.md]
---
Why: the auditor's observation of 1.5 (11) found two faults in `clear/bin/clear`, not in the app, while it observed
viewer-window#16.13 on 11 December 2026:
- Every run took about 1.5 seconds more than its work: Record Pass took 6.8 seconds, four runs of 1.1 to 1.9 seconds
  each. At its end a run ends whatever it started, as PROC-15 has it, with `kill_tree`, which reads the command's
  tree of processes until it holds no new one. Each reading ran `ps` under the command, so each found that `ps`, a
  new process each time: the loop ran all fifty times, and then sent SIGKILL to fifty pids that had ended, which by
  then could have been another program's.
- A report stopped with CLEARView's Stop left the test runner's helper running, handed to launchd, after Stop and
  after its window closed. CLEARView stops a run as Ctrl-C in Terminal does, with SIGTERM to its process group
  (evidence#7.3), and with SIGKILL to the group 5 seconds later if the run hasn't ended. The SIGTERM reached `swift
  test` as well as the command, so `swift test` and the command each ended on its own, racing, while the command was
  still reading its tree fifty times; a SIGKILL in that time ends the command before it has ended the helpers, which
  `swift test` starts each in a process group of its own. PROC-15's `selftest` sends its SIGTERM to the command
  alone, and never stops a report by its group.

What this changes:
- `kill_tree` reads the process table without the `ps` that reads it, so a run that started nothing ends at once,
  and it kills only the processes it paused, leaving alone a pid whose process had ended before it could be paused.
- `swift build`, each `swift test`, a base copy's `check-pr`, the change's copy that `check-pr` runs for
  `clear/interface` and the clone's command that `selftest` runs start in a session of their own. A signal to the
  command's process group then reaches the command alone, which ends them in order, their helpers too, as PROC-15
  has it. A run killed outright with SIGKILL, which no program can answer, now leaves `swift build` or `swift test`
  running as well as their helpers, where a SIGKILL to its group ended those two before; `clear/rules.md` already
  says to stop a run with Ctrl-C or SIGTERM, and CLEARView sends SIGKILL only 5 seconds after its SIGTERM.
- `selftest` stops a report while the test runner's helpers run in both ways, with a SIGTERM to the command and with
  one to its process group, as CLEARView's Stop sends it, and checks that a run that starts nothing, `capabilities`,
  ends having started at most 5 processes and left none: 26 steps, where it had 24.
- `clear/rules.md` says that a stop may be sent to the command or to its process group, and that its long runs
  start in a session of their own.
- Nothing else: what each subcommand prints, the records, the verdicts and the checks are as they were. No verdict
  can change, so the command stays 0.5.0, and the reports stand.

Where this departs from CLEAR 0.5: nowhere. 0.5 has the command end what it starts when a run ends or is stopped,
and a signal to its process group is how a terminal and a viewer stop it.

For CLEAR 0.6:
- The interface could say that a stop may come to the command's process group, as a terminal and a viewer send it,
  and that the command ends what it started either way.
- `selftest` runs its good change and its runs in a clone of the repository as it stands, so they fail while its
  spec, view-options here, has a check on the built product that failed, as view-options#1.1 has on develop since
  the auditor's observation of 1.5 (11). It could set aside its spec's checks on the built product in its clone, or
  choose a spec that none blocks.

Left for the owner to decide: nothing.

Compared on 11 December 2026, in a scratch clone of this repository at develop (2f4352f), with a copy of the
records and no remote, so that no real record was written, each run under a cap of processes and time that none
reached, the old command being develop's copy (0.5.0, PROC-19's):
- `capabilities`, `status`, `status` of each of the 7 specs and `todo`, run by the old command and the new on the
  same clone: each printed the same, with the same status, and `todo` wrote the same list but its time. The new one
  took 0.09 seconds for `capabilities`, where the old took 1.65, and 0.4 to 2.8 for each `status <spec>`, where the
  old took 2.0 to 4.3.
- `report view-options` and `report help` by each, blocked by the failed observations of 1.1 that the clone holds:
  the same reports but their seed and record name.
- `report view-options` by each, sent SIGTERM to its process group once a test helper ran, as CLEARView's Stop does,
  twice while `swiftpm-testing-helper` ran and once while `swiftpm-xctest-helper` did: both ended with status 143,
  saying so, wrote no record and left nothing running, the old one 3.3 to 3.5 seconds after the SIGTERM and the new
  one 0.15 to 0.25. With SIGKILL to the group 2 seconds after the SIGTERM, twice: the old one was killed before it
  ended, and the new one had ended. Neither left a helper running here, so the leftover the auditor saw wasn't made
  again on this Mac; the new command no longer leaves the helpers' end to a race, or to the time it takes.
- `selftest` of the new command passed all 26 steps in 153 seconds, in the clone after its person overruled
  view-options#1.1 by hand there, which blocks the good change and the runs on develop as it stands. A copy with the
  new `selftest` and the old `kill_tree`, reading of `ps` and no sessions of their own failed "ending" alone, with
  15 processes seen under `capabilities` in 1.8 seconds; its stops by the group passed, as the stops above did.
- This change, committed in the clone as the toolsmith, with Claude Code (desktop app) and claude-opus-5-5, on
  develop: with `--own` against develop, `clear/process` failed on the delta and its two files until the delta was
  signed in the clone, and then every check passed. As you'd run it against develop, develop's copy judged it and
  passed every check. Against main, main's copy (8326154, CLEAR 0.4) failed `clear/roles` on five of develop's CV-16
  commits, which its older zones don't allow, as it would without this change, and passed the rest.

Expected radius: `clear/bin/clear`, `clear/rules.md` and this delta. No spec, contract, evidence, code or record
changes, and the reports stand.

---
kind: process
ticket: PROC-15
files: [clear/bin/clear, clear/roles/toolsmith.md, clear/rules.md]
---
Why: CLEAR 0.5 fixes the command's interface: which subcommands it has and what they print, so that a tool outside
the repository, such as CLEARView, asks a project's command what it offers instead of assuming it. It asks for two
subcommands this command lacks, `capabilities` and `selftest`, and for `check-pr` to check the interface as
`clear/interface`. It also asks that the command stop what it starts: every run has a time limit, and when a run
ends, every process it started ends with it, the test runner's helpers included. This is the second of four process
changes that take 0.5 here.

What PROC-12 and PROC-13 left:
- One step of a run had a time limit: each audit target's `swift test`, 900 seconds, after which PROC-12 ends it and
  every process under it. Nothing else had one: `swift build --build-tests`, `swift --version`,
  `xcodebuild -version`, `launchctl`, each git call, and the base's copy that `check-pr` starts. PROC-13 keeps that
  copy from starting itself, by recognising the one commit that did; a copy that hung any other way would hang
  `check-pr` with it.
- A run stopped from outside died at once and left what it had started, unless the signal reached `swift test` as
  well, which ends its helpers; each of them is in a process group of its own. Stopped while `evidence view-options`
  ran its tests, the old command left `swift test` and `swiftpm-testing-helper` running when SIGTERM went to the
  command alone, as `kill` sends it and as a tool that times a run out does. CLEARView's Stop and Ctrl-C, which
  signal the command's whole group, left nothing.

What this changes:
- `clear capabilities` prints, as JSON, `format` 1, the CLEAR and command versions (`clear` and `command`, from
  `clear/VERSION`), the 16 subcommands this command has and the 11 checks `check-pr` runs, in the order it prints
  them. The subcommands are the 8 that 0.5 requires (status, fingerprint, ids, evidence, report, check-pr,
  capabilities, selftest), the 7 named ones it has (radius, worktree auditor, ledger, todo, sign, approve, handcheck)
  and `tags`, its own. `examples`, `matrix` and `qualify` aren't there, as the owner chose on 10 December 2026;
  PROC-17 lists them with the reasons. A field of this project's own, `report_only`, names the checks that block
  nothing yet (`clear/approvals`); a reader that doesn't know it ignores it, as 0.5 says.
- `clear/interface`, a new required check in `check-pr`, after `clear/hygiene`. It runs the change's copy of the
  command, whichever copy runs the checks, as a tool would: its `capabilities` must print format 1 with both
  versions, its subcommands and its checks, and list each subcommand 0.5 requires; each one it lists must answer
  `--help`; and each one its parser has must be listed. It finds the parser's list on the usage line `--help` prints,
  as only the command's own check may: a tool outside the repository goes by `capabilities` alone.
- `clear selftest` tests the command in a clone of the repository that it makes, with a copy of the records and no
  remote, and removes at the end (`--keep` keeps it). It prints one line for each of 21 steps and fails if any fails:
  the interface part; `check-pr` on main with no change; `report view-options` past a time limit of 5 seconds, while
  the clone's build is cold; a `report` sent SIGTERM while a compiler of a cold build compiles a unit's code; a good
  change, which every check passes (a clause with its delta, the README, an app file that implements the clause, a
  process change signed in the clone, and the Gate 1 approval); each subcommand it lists, run for real in the clone
  (`approve`, `sign` and `check-pr` in the other steps, and `selftest` is the run itself); 13 bad changes, at least
  one for each check, which `check-pr` rejects (a clause ID used twice, a clause with no delta, a tag citing a clause
  the spec doesn't have, the auditor writing app code, a person's commit naming a model, a visible delta with no
  README change, a conflict marker, three broken interfaces, units code that doesn't build, an unsigned process
  delta, and a delta with no approval, which `clear/approvals` reports); `check-pr` on a change to the command, so
  that a copy of itself runs the checks; and a `report` sent SIGTERM while the test runner's helpers run. The steps
  that stop a run, and the one in which a copy runs, fail if it left anything: a process it started that was handed
  to launchd while it ran, or one still running 0.05 seconds after it ended, among those it saw and any naming the
  clone, leaving out those that have ended and wait to be reaped. They read the process table every 0.05 seconds,
  since a compiler cut off from `swift build` can end by itself within a second, before a later look would find it.
  In the clone it signs any process delta that waits, as "clear selftest", so that it can test a change before the
  owner signs it.
- Every run has a time limit: `CLEAR_TIME_LIMIT` seconds when it is set, else two hours for `evidence`, `report`,
  `check-pr` and `selftest` and ten minutes for the rest: 17 times the longest run measured here, and about a hundred
  times the longest of the rest. A run past it, or stopped by SIGTERM, SIGINT or SIGHUP, first pauses every process
  under it, parents first, reading the process table again until no new one appears, and then ends them all, so that
  none can start another or be handed to launchd before it is found; then it fails, with 124 past its limit or 128
  plus the signal's number, and says so and that it wrote no record. A second stop, such as a second Ctrl-C, changes
  nothing. A run that ends any other way ends whatever is still under it too. The base's copy that `check-pr` starts,
  `swift build` and every other call the command makes run within the run's limit; the 900 seconds for each audit
  target stay.
- A record waits for the stop signals while it is written, so it is written whole or not at all, and a run that is
  being stopped writes none. If one was written before the stop, the run says so.
- `clear/rules.md`: the checks in the order `capabilities` lists them, `capabilities` and `clear/interface` in
  Checks, the time limit and `selftest` in The command, in place of "There is no `selftest` yet".
  `clear/roles/toolsmith.md`: a change to the command goes to the owner only once its `selftest` passes.
- No new command version: no report's verdict can change. A run that ends within its limit writes what it wrote
  before, and one that doesn't writes nothing. `check-pr`'s verdict can change, as PROC-13's and PROC-14's could: a
  change that breaks the interface fails it.

Where this departs from CLEAR 0.5:
- 0.5 runs `selftest` "against the real repository, with its real permissions". Here it runs in a clone made from the
  repository at the start of the run: the same files, history, records and hooks, under the person's own account, on
  the real toolchain. Its good change needs a Gate 1 approval and a signed process delta, which may be written only
  in a clone: `approve` and `sign` are the owner's, and `selftest` isn't among the subcommands that add records. What
  it tests is the command and the repository as they are; nothing it writes reaches either.
- A process that detaches itself, as a daemon does, leaves the tree before a stop can find it. None of the test
  runner's helpers does, and `selftest` looks for any process naming its clone, so one that did would fail it.

Left for CV-16, the app's change for 0.5:
- CLEARView can now run `clear capabilities` first, use only what it lists, and say which subcommand a project's
  command lacks in place of the "Couldn't refresh the Tasks list" alert.
- The app sets no time limit of its own. Each run it starts now has the command's, ten minutes for `todo`, `sign` and
  the rest of what the Tasks section runs; whether the app should set a shorter one is a question for CV-16.

Compared on 10 December 2026: in a scratch clone of this repository with a copy of the records and no remote, so that
no real record was written, on the system's Python, 3.9.6. Each run of a command went through a cap of 20 to 900
processes and 60 to 3,600 seconds, or, in the first stop trials, a limit of 600 seconds a trial, and none reached it.
What the old command left running, as said below, the trials ended. What two broken copies left had ended by itself
two seconds after each run, when the trial looked for it. Nothing else was left.
- The old command (cf61bb8's) and the new, on the same tree with this change: `--version`, `status`, `tags`,
  `ids --base main`, `radius help`, `fingerprint viewer-window`, `ledger help` and `todo` printed the same, and
  `todo` wrote the same list but for its time. `status` took 4.6 seconds with the old and 4.8 to 5.0 with the new,
  which reads the process table once more as it ends.
- `selftest` passed every step, in 228 and 236 seconds while another project's builds ran on the Mac (a load average
  of about 8), and left nothing running and no clone; an earlier draft took 118 and 127 seconds on a quieter Mac. It
  failed four broken copies made from the new command, each at the steps meant to catch it: `clear/hygiene` passing
  anything (at `clear/hygiene`); no time limit (at the time limit, with status 0 and a record); a stop that doesn't
  end what it started before it unwinds (at the time limit and the stopped build: as the stop unwinds through
  Python's `subprocess.run`, it kills `swift build` alone, so the compilers that `swift build` started are handed to
  launchd before the clean-up as the run ends can find them); and one that ends nothing (at those two and the stopped
  tests, with `swift test` left running). The third copy passed an earlier draft of `selftest`, which looked for
  leftovers a second after each run and had no stopped build: a compiler cut off from `swift build` ends by itself
  within the second, and the time limit can fall between compiles. Hence the step, and the look every 0.05 seconds.
- On the good change and the 13 bad ones `selftest` made, kept in its clone, the old command and the new, each with
  `--own` against the clone's main, gave every check the same state: the good change passed everything, and each bad
  change failed the check meant for it. The new one's `clear/interface` failed the three broken interfaces and passed
  the rest.
- Stopped while `evidence view-options` ran its tests, the old command and the new:
  - SIGTERM to the command alone: the old one ended without a word and left `swift test` and `swiftpm-testing-helper`
    running; the new one said it was stopped by SIGTERM, ended with 143, and left nothing.
  - SIGINT to its group, as Ctrl-C sends it: the old one printed a KeyboardInterrupt traceback, and the new one ended
    with 130 and said why; neither left anything.
  - SIGTERM to its group, then SIGKILL 5 seconds later if any of it is left, as CLEARView's Stop does (evidence#7.3):
    neither left anything, and the new one ended with 143, within the 5 seconds.
- Past a time limit of 4 seconds, on a cold build: the old command has none, and ran `evidence view-options` to its
  end in 27 seconds; the new one stopped `report view-options` after 4 seconds with 124, wrote no record, and left
  nothing running. `CLEAR_TIME_LIMIT=soon`, or 0, stopped it with status 1 before it ran anything.
- `kill_tree`, on a parent that starts a child every 5 milliseconds: the old one left 2 or 3 of about 60 children
  running in each of three trials, started after it had read the process table; the new one, which pauses each
  process before it kills any, left none.
- In a clone of the clone, a record wasn't written when a stop was waiting as the write began, nor after a stop, and
  a second SIGTERM while the run was stopping changed nothing; with no stop waiting, the record was written.
- The longest run here, `evidence` for every spec at once, took 424 seconds with the new command, and every spec
  passed. The longest of the rest were `todo`, about 6 seconds, and `status`, about 5.
- This change, committed in the clone as the toolsmith, with Claude Code (desktop app) and claude-opus-5-5, on
  PROC-14: the new copy with `--own` against develop failed `clear/process` on the delta and its three files until
  the delta was signed in the clone, and then passed every check, `clear/interface` and `clear/provenance` among
  them. As you'd run it against develop, develop's copy (PROC-14's) judged it and passed every check, and PROC-14's
  copy with `--own` did the same. Against main, main's copy (8326154) judged it and passed every check, with PROC-13,
  PROC-14 and this delta reported as having no `approved_by` line, a report only, as that copy is from before
  PROC-14.

Expected radius: the three files on the `files:` line and this delta. No spec, contract, evidence, code, record or
user doc changes.

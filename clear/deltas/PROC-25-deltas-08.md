---
kind: process
ticket: PROC-25
files: [clear/bin/clear, clear/VERSION, clear/rules.md, clear/roles/drafter.md, clear/hazards.md]
---
Why: the second of three process changes that move CLEARView to CLEAR 0.8, as the owner chose on 22 December 2026.
PROC-24 took 0.8's rules for hand checks. This one takes its rules for deltas. The project still follows 0.5 until
PROC-26 sets `clear: 0.8`.

What this changes:
- The Fix delta, from 0.6. A bug in code that breaks a clause as it is written is `<ticket>-fix.md`, with
  `clauses: { fix: [...] }`. For a Fix that the change adds or changes, `clear/deltas` refuses it unless:
  - it names fixed clauses and nothing else;
  - it has a `Missed:` line;
  - each named clause is live, with its text as it was at the base;
  - a test that the change adds or changes cites each one in a `clear-clause:` tag.
  Until now every bug fix was an Add.
- The Looks and Upkeep lanes. At Tier 2 and 3, a change with no clause names its kind in each commit, with
  `Kind: looks` or `Kind: upkeep` and a `Ticket:` line. `clear/deltas` refuses such a commit when:
  - it names another kind, or has no ticket;
  - it changes a spec, a contract or a test;
  - it changes a file tagged with a Tier 0 or 1 clause. No spec here is below Tier 2, so this never fires now.
  `clear/approvals` reports, without blocking, one that changes a tagged file and has no backward check,
  `findings/<ticket>.md`.
- The hazard list. `clear/hazards.md` is new, with ten lines from CLEARView's own late faults: a second window, a
  folder that isn't a project, reserved shortcuts, WebKit's loose text, focus left behind, a stopped command, files
  changing while shown, very large inputs, queued actions, and the accessibility settings 0.8 names. A spec delta
  answers each one under a `Hazards:` heading. `clear/approvals` reports a hazard with no answer, and Gate 1's task
  in `todo` names them.
- Check lanes. On the Product checks line each clause can carry `run`, `observe` or `eye`. Gate 1's task counts them.
  `clear/approvals` reports a clause with no lane. A clause whose latest lane is `eye` waits for a person and is
  never observed.
- Notes are not intent. A delta's `Notes:` heading, or `## Notes`, ends its intent: the spec's fingerprint leaves out
  everything from it on. A delta with no Notes heading is hashed as it was, so no approval given before this change
  lapses through it.
- Gate 1 needs the contract written. `approve --gate 1` refuses a delta whose Contract paragraph names, in backticks,
  a file that isn't there yet.
- The rules and the drafter's role file say all this. `selftest` adds three steps:
  - a Fix with no regression test, refused;
  - a looks commit that changes a spec, refused;
  - a delta's Notes, which leave the spec's fingerprint as it was, while the same line above them changes it.
- A fault PROC-24 brought in is put right. With a record on `clear-records` that isn't JSON, its new count of
  repeats made `status` stop with an error, and with such a record named to sort last, `todo` stopped too. What
  counts or explains a check now leaves an unreadable record out: the repeats, the renewals and the last check
  behind a lapse. Verdicts read records as before. The PROC-24 comparison missed it: its harness set the cause text
  aside and didn't look at the exit status of `status`.
- The command is now 0.7.0: `clear/deltas` refuses changes it let through before. Every report goes stale and runs
  again.

What CLEARView does with it: nothing new. The Tasks section shows the longer reasons on Gate 1 tasks as text.

What it means for CV-25: its two deltas were drafted under 0.5 and answer no hazard and give no lane, so
`check-pr --own` now reports four notes, none blocking. Answering them would change the deltas' intent and cost
their three Gate 1 approvals. That is the owner's call. Leaving them is fine, since nothing blocks.

Where this departs from CLEAR 0.8:
- A Fix's check that "every earlier test gives the same result on both" the old code and the new isn't made. It
  would mean building and running the evidence twice. The report runs the evidence on the new code, and the Fix's
  own test must cite the clause. Whether that test fails on the old code is the auditor's to show, as before.
- 0.8 says `clear/deltas` checks the hazard answers. Here they are report-only, as the approvals are (PROC-1), so a
  delta drafted before this change doesn't start to block. The same goes for check lanes.
- A change with no delta and no Kind line is still let through, as refactors were. 0.8 lets a change through
  without a delta only when its commits name a kind, but it also allows refactors with no delta. CLEARView keeps the
  refactor's path.
- The owner's look at a Looks build has no record. It is a person's step, like a trial build.
- `approve` checks that the contract files the delta names are there, not that the signatures are: names in the
  Contract paragraph are too loosely written to check.

Expected radius: `clear/bin/clear`, `clear/VERSION`, `clear/rules.md`, `clear/roles/drafter.md` and
`clear/hazards.md`. No Source, Evidence or Derived file changes. Every report goes stale through the command's
version.

What was compared: the command as PROC-24 committed it (0.6.0, at 02f0d20) and this one, on the same 31 clones of
the repository as for PROC-24, each with a copy of `clear-records` and no remote. Each ran `todo`, `todo --base v1.5`
and `status`, and wrote hand checks with a real note, the old placeholder and a blank one. Of 417 outputs, every
difference was one of two:
- Gate 1 tasks name their check lanes. The deltas in those clones give no lanes, so the reason ends ". Check lanes:
  run 0, observe 0, eye 0, none given <n>". There is no `clear/hazards.md` in those clones, so no hazard is named.
- In the two clones with a broken record, 0.6.0's `status` stopped with an error (and its `todo` too, in one). This
  one ran to the end, with the same tasks as the clones without the broken record.
No verdict, state, task, approval or written record differed. Every current delta's spec fingerprint is as it was,
since none has a Notes heading, so no Gate 1 approval lapses: `todo` in this checkout lists the same tasks with
either command. `selftest` passes, with its three new steps, after the last change.

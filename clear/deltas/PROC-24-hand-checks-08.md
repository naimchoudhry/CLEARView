---
kind: process
ticket: PROC-24
files: [clear/bin/clear, clear/VERSION, clear/rules.md, clear/roles/auditor-backward.md]
---
Why: the owner chose on 22 December 2026 to move CLEARView to CLEAR 0.8 before 1.5.4 is released, and settled
the questions 0.8 left open: a `renew` subcommand, a hand check's times with the sitting worked out from them, and
tools that always run the project's `clear/bin/clear`. This is the first of three process changes. It takes 0.8's
rules for checks signed by hand. The other two take its rules for deltas, and the move to 0.8 itself, which sets
`clear: 0.8` in `clear/VERSION`. Until then the project still follows 0.5.

What this changes:
- A lapse names its cause. For each check on the built product that waits, `clear status <spec>` and `clear todo`
  say why the latest hand check or observation of its clause no longer stands. The command works the clause's key
  out again from the commit the check was recorded on, and from the files as they are now, and names what changed:
  - the clause's text;
  - a file tagged with the clause, named;
  - a file with no clause tag, or the project's settings, named;
  - or that it was carried into 5 releases.
  Where the key worked out at that commit isn't the key the check was recorded under, the cause is unknown and the
  task says so: the files had changes not committed when it was recorded. Of the 138 latest hand checks of
  viewer-window, help and view-options, 79 can be worked out, 22 were recorded on uncommitted files, and 37 under
  the key before PROC-10.
- `clear renew <spec> --finding <file>` renews, with one record on `clear-records`
  (`<spec>/renewals/<time>.json`), the lapsed hand checks that the backward check's finding clears. A finding
  clears a clause with a line `- CLEARS <spec>#<id>: <why>`.
  - It refuses at Tier 0 and 1, and refuses a finding that isn't committed as it is, or that a commit other than
    the auditor's last changed.
  - It renews only a passing check whose lapse was through files with no clause tag alone, worked out as above,
    within its carry limit. It names each clause it refuses, and why.
  - A renewed check stands under the clause's key as it is now, is carried from the build it was made on, and
    shows as "renewed by <person> on <date> from <finding>".
  - `todo` lists one task to renew the checks that a finding in the change clears, in place of their own hand-check
    tasks, with a `renew` action.
- A hand check's note says what was seen. `handcheck` refuses a blank note, the placeholder `todo` now shows
  ("<what you did and saw>") and the one it showed before ("Checked by hand in the running app"). `todo`'s Pass and
  Fail actions now start with an empty note, so the person writes one.
- A hand check takes `--shown` and `--answered`, two times in UTC, given together or not at all. The shown time
  must be no later than the answered time. The answered time can't be in the future, or more than six hours ago.
  The record keeps both. `todo` marks the Pass and Fail actions with `"times": true`, so a tool knows to give them
  after the note.
- `clear status` prints for each spec a second line:
  - how many hand checks and approvals repeat one made before for the same clause, or the same ticket, gate and
    capacity;
  - and, for the current build, how many hand checks were answered within 5 seconds of being shown, and how many
    were recorded within 5 seconds of the person's one before.
  On the records of 22 December: viewer-window has 659 repeats in 769 hand checks, and 87 in 152 approvals.
- `capabilities` lists `renew`. `selftest` has a step for it, and the rules and the backward check's role file say
  how a finding clears a clause.
- The command is now 0.6.0, as a renewed check can turn a clause that waited into one that passes. Every report goes
  stale, and each spec's evidence runs again under the new command.

What CLEARView does with it: nothing new until the app changes. CLEARView 1.5.3 shows no action it doesn't know,
so it doesn't offer Renew… yet; the command line in the task says how. It passes the note after a hand check's
arguments, as before, and no times, which are optional. It now starts the note field empty, and its button stays
dimmed until something is typed (viewer-window#16.19).

Where this departs from CLEAR 0.8:
- "Count the repeats … and the cause of each": the repeats are counted, but their causes aren't. Working out the
  cause of each of 1,000 earlier records would mean reading the files at each record's commit. Only current lapses
  get a cause.
- Renewal is for hand checks only. 0.8 renews checks that lapsed through a shared file and says observations lapse
  "like a hand check", without saying whether they are renewed. None is renewed here: an observation is the
  auditor's, and the auditor observes again.
- No sitting is opened or closed, as the owner chose: a sitting is the checks one person makes on one build, worked
  out from their times. The reference's working copy says so too (CLEAR 0.8, as edited on 22 December 2026).

Expected radius: `clear/bin/clear`, `clear/VERSION`, `clear/rules.md` and `clear/roles/auditor-backward.md`. No
Source, Evidence or Derived file changes. Every spec's report goes stale through the command's version, and is run
again before the next release.

What was compared: the old command (0.5.0, at 172691e) and the new one, run on the same 31 clones of the repository,
each with a copy of `clear-records` and no remote. The clones covered the repository as recorded; released, with
and without its tag moved; a voided sample; no records branch; an app file, the spec, a contract and a process delta
edited; observations uncommitted, by the builder and failing; broken records; a failed report; no tags; no main;
the files of v1.4.2, v1.5, v1.5.1 and v1.5.2; and the records at 10 earlier commits. In each clone both commands
ran `todo`, `todo --base v1.5` and `status`, and wrote hand checks with a real note, the old placeholder and a blank
one. 405 outputs were compared once the cause text, which only the new command writes, was set aside. Every
difference was one this delta makes:
- `todo`'s command line shows `<what you did and saw>`, and its Pass action starts with an empty note;
- `handcheck` refuses the old placeholder and a blank note, which the old command recorded (58 writes);
- `status` prints its second line.
No verdict, state, task or approval differed, and no other record was written differently. Two clones couldn't be
compared by the harness itself: one where the release tag was already in place, and one where a record broken under
another key stopped both commands writing `todo.json`. `renew` and the times have no counterpart in the old command,
so `selftest`'s new "renewed" step tests them in a clone:
- a placeholder note is refused;
- a check is made with its times;
- the project's settings change, and the check lapses with that cause;
- a renewal from the builder's finding is refused, and one from the auditor's makes the check stand, marked renewed;
- a tagged file changes, the check lapses with that cause, and renewing again is refused.
`selftest` passes, in 202 s.

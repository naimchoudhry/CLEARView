---
kind: process
ticket: PROC-22
files: [clear/models.yaml]
---
Why: CV-19, CLEARView 1.5.2 (13), was committed on develop on 15 December 2026, on the owner's word "Commit by role",
in three commits: 3cdf167 (drafter), fffc3b9 (auditor) and b0ac4eb (builder). `clear/bin/clear check-pr` (main...HEAD,
58 files) then passed every check but `clear/provenance`, which said: "3cdf16761 (drafter): Claude Code (desktop app)
with claude-fable-5-2 isn't approved for the drafter in clear/models.yaml". `clear/models.yaml` approves that tool for
the drafter, the builder and the toolsmith with claude-opus-5-5 alone. The drafting session was started from another
Claude Code session in the desktop app, and ran on Claude Fable 5.2, the model that session was given. Its commit
names the model that did the work, not one the file approves: the owner was told before the commit that it would fail
`clear/provenance`, and chose to commit by role with the true model named. The auditor's commit names
claude-sonnet-5-5 and the builder's claude-opus-5-5, as the file approves. The drafter's work in 3cdf167 is in its own
zone (the specs' requirements and deltas, the contracts and a sandbox stub), and the owner recorded Gate 1 for it,
five approvals on `clear-records` on 15 December 2026, and Gate 2 for evidence and viewer-window. The three commits
aren't pushed, but no record names them, and making 3cdf167 again with another model named would make its trailer
untrue unless that model did the drafting again.

What this changes:
- `clear/models.yaml` approves claude-fable-5-2 with "Claude Code (desktop app)" for the drafter, in an entry of its
  own. The command approves each tool, model and role that one entry lists together, every model with every role, so
  adding the model to the existing entry would approve it for the builder and the toolsmith too. This approves it for
  the drafter alone: not the builder, the toolsmith or the auditor. Every other approval is as it was.
- The file approves by tool, model and role, not by commit, so this can't approve 3cdf167 alone: it approves
  claude-fable-5-2 for the drafter from now on, for every later drafter commit as well, until another delta takes it
  back.
- `clear/bin/clear selftest` commits its drafter's changes, in its own clone, with the first tool and model the file
  approves for the drafter, in sorted order: with this entry, Claude Code (desktop app) with claude-fable-5-2 in place
  of claude-opus-5-5. Each is approved, so the checks it shows don't change.
- Nothing else: the command and its version (0.5.0), the rules, the records, the reports and the verdicts of every
  other check are as they were. `clear/models.yaml` is in no fingerprint, so no report goes stale. `clear/provenance`
  passes 3cdf167.

Where this departs from CLEAR 0.5:
- 0.5 has `clear/provenance` reject any tool and model that `clear/models.yaml` doesn't approve. This approves the
  model after a commit made with it, so that the commit passes: the record of that commit's model is kept true, and
  the file is changed to fit it. A new drafter model needs no qualification in 0.5, as a new builder's doesn't: a
  person approves the drafter's work at Gate 1, as the owner did for CV-19.

For CLEAR 0.6:
- `clear/provenance` reads `clear/models.yaml` as the change has it, so a change can approve the model that made it,
  and the process owner's signature on its delta is what stops that. 0.6 could judge provenance by the base's
  approvals, with a recorded exception for a named commit, so that approving one commit doesn't approve its model
  from then on.
- An agent session started from another one takes that session's model unless it is given one. 0.6 could ask that a
  session check its model against the approved list before it starts work in a role, not at the commit.

Left for the owner to decide:
- Whether the approval stays after 1.5.2 is released, so that the drafter may run on claude-fable-5-2 again, or a
  later delta takes it back. `clear/provenance` judges only the commits between the base and HEAD, so once main holds
  3cdf167 a delta that takes the approval back no longer fails it.
- Whether a drafter started from another session should name its model before it starts, as a step in the drafter's
  role file, so that a model the file doesn't approve is found before the work is done rather than at `check-pr`.
- Whether to sign this delta at all. The other way through is to have the drafting done again on claude-opus-5-5 and
  the three commits made again, which develop allows as they aren't pushed; Gate 1 would then hold only if the
  specs, deltas and contracts came out as they are now.

Compared on 15 December 2026: the command is unchanged, so there was no old and new command to compare. In a scratch
clone of this repository at develop (b0ac4eb), with a copy of the records and no remote, so that no real record was
written, `check-pr` (main...HEAD) ran three times, each time with the evidence of evidence, help and viewer-window
passing:
- Before this change (58 files): `clear/provenance` failed on 3cdf167 alone, with the line quoted above, and
  `clear/process` passed.
- With this change committed in the clone as the toolsmith (60 files): `clear/provenance` passed, and `clear/process`
  failed on this delta, "not signed yet", and on `clear/models.yaml`, which no recorded approval covers.
- With this delta signed in the clone, by a name made up for the clone: every check passed.
`clear/bin/clear selftest` then passed in the same clone, in 179 s; by the order in which it reads the file, its
drafter's commits there named claude-fable-5-2, which its output doesn't show. This paragraph was written after those
runs, so the delta the clone signed differs from this one here alone.

Expected radius: `clear/models.yaml` and this delta. No spec, contract, evidence, code or record changes, and the
reports stand.

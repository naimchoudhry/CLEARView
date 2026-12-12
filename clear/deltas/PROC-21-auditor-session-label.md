---
kind: process
ticket: PROC-21
files: [clear/models.yaml]
---
Why: before releasing 1.5 (11), `clear/bin/clear check-pr --base main --own` failed `clear/provenance` on four
commits of the first observing auditor of 1.5 (11), 4377763, 5da0da5, c746dd5 and 2f4352f, made on 11 December 2026.
That auditor ran as a session of its own in the Claude desktop app, not as a sub-agent of the builder's session, and
named its tool so: "Claude Code (desktop app), separate session". `clear/models.yaml` approves the auditor only as
"Claude Code (desktop app), separate sub-agent session". The model, claude-sonnet-5-5, is the one it approves for the
auditor, and the work is the auditor's own, in its own zone (`observed/`). The commits can't be made again without
changing every commit after them on develop and the records that name them.

What this changes:
- `clear/models.yaml` approves "Claude Code (desktop app), separate session" for the auditor, with claude-sonnet-5-5
  alone, as it approves the sub-agent session: the same tool and model, the auditor started from a session of its
  own instead of from inside the builder's. It approves it for no other role and no other model.
- Nothing else: the command, the rules, the records, the reports and the verdicts of every other check are as they
  were. `clear/provenance` passes the four commits; the command stays 0.5.0.

Where this departs from CLEAR 0.5:
- 0.5 has a change judged by the base branch's copy of the command. 1.5 (11) is the first release made under 0.5,
  and main's copy (8326154) is CLEAR 0.4's: it doesn't know 0.5's zones or its process records, so it fails
  `clear/roles` on every auditor commit to `observed/` and on the drafter's sandbox stub (f0d0563), and
  `clear/process` on every delta signed by a record (PROC-13 to PROC-21), which no change to this one could answer.
  For this release, develop's copy judges the change, with `check-pr --base main --own`, as PROC-13 was judged on
  10 December 2026; once main holds 0.5's command, main's copy judges again.

For CLEAR 0.6:
- `clear/models.yaml` names a tool by an exact label, so two names for the same tool and model, here a sub-agent and
  a session of its own, fail provenance. The tool could be named apart from how its session was started, or a tool
  approved with the ways it may be started.
- The first change made under a new CLEAR version is judged by the old version's copy, which can't know the new
  zones or records. 0.6 could say that the release which adopts a version is judged by the change's own copy, with
  the owner's word written in its delta.

Left for the owner to decide: nothing.

Compared on 12 December 2026: the command is unchanged, so there was no old and new command to compare. In a scratch
clone of this repository at develop (0b4256a), with a copy of the records and no remote, so that no real record was
written: `check-pr --base main --own` failed `clear/provenance` on the four commits before this change, and with it
passed `clear/provenance`; `clear/process` failed on this delta and `clear/models.yaml` until the delta was signed in
the clone.

Expected radius: `clear/models.yaml` and this delta. No spec, contract, evidence, code or record changes, and the
reports stand.

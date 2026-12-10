---
kind: process
ticket: PROC-14
files: [clear/bin/clear, clear/models.yaml, clear/process-baseline.json, clear/roles/toolsmith.md, clear/rules.md]
---
Why: CLEAR 0.5, published on 10 December 2026, adds a toolsmith role for the process zone, says that an agent never
commits as a person, and records the process owner's approval of a process delta like any other approval. Its
section on roles came partly from this repository: all 20 commits that changed `clear/bin` or `clear/deltas` here
carry the person role with a model named, because no agent role could write `clear/`, and an approval was a line of
text in the delta. PROC-13 kept its line when 8326154 changed its text, and `clear/process` took any text in place
of a name, as a report only. This is the first of four process changes that take 0.5 here, and the last one
made under the rules before it.

What this changes:
- The toolsmith (`clear/roles/toolsmith.md`): it writes the process zone (`clear/`, `.githooks/`, `.gitignore`,
  `AGENTS.md`, `CLAUDE.md`), each change with its process delta in the same commit, and nothing in Source, Evidence
  or Derived. It never approves its own delta. `clear/roles` checks its paths, and that a toolsmith commit touching
  the process zone carries a process delta. `clear/models.yaml` approves Claude Code (desktop app) with
  claude-opus-5-5 as the toolsmith, as it does for the drafter and the builder.
- `clear/provenance`, a new required check, for each commit made under these rules: the Role, Tool, Model and Session
  trailers; no model on a person's commit; and an agent's tool and model approved for its role in
  `clear/models.yaml`, which nothing read before. A commit is judged by the rules it was made under, told by whether
  its parent has `clear/roles/toolsmith.md`, so this change's own commit is judged by the rules before it, which
  asked for a Role trailer only. From now on a role that `clear/rules.md` doesn't name fails `clear/roles`; before,
  it could write anything, as a person can.
- `clear sign <delta>` records the process owner's approval on `clear-records`, under `process/<ticket>/`: who, when,
  the hash of the delta and of each process file its `files:` line names, and a fingerprint of them all. It edits no
  file. It refuses a delta that still has an `approved_by` line, a `files:` line naming a file outside the process
  zone, and a delta already approved as it is.
- `clear/process` is required, and reads those records: every process delta is approved by a record as it is now,
  and every process file the change touches is, as it is now, named on the `files:` line of a delta whose record holds
  it. `todo` lists a task to sign each delta that waits, saying why: not signed yet, changed since the owner signed
  it on a date, or changed since it was kept as history.
- PROC-1 to PROC-12 stand as history, as the owner chose on 10 December 2026: `clear/process-baseline.json` holds
  each one's hash, and an edit to one needs a record like any other. PROC-13 doesn't: 8326154 changed its text
  after 2a26cc3 signed it, so the line comes out here and the owner signs it again, as a record.
- The auditor sandbox's stubs (`clear/sandbox/stubs/`) follow the contracts, so the drafter may write them with the
  contract they follow, and `clear/process` doesn't count them as process files. Without that, every contract change
  would need a process delta.
- `clear/rules.md`: the toolsmith in the Process zone, `sign` among the records' writers, the stubs, an agent never
  committing as a person, the owner's checkout setting no tool or model, and the provenance and process checks.
- The owner's checkout, once this is committed: `clear.tool` and `clear.model` come out of its
  `.git/config.worktree`, so the owner's own commits say `Tool: none` and `Model: none`, and an agent passes its
  role, tool and model with `git -c`.
- No new command version: no report's verdict can change, and no fingerprint or hand-check key holds a process file
  but `clear/VERSION`, which this leaves as it is. `check-pr`'s verdict can change, as PROC-13's could.

Where this departs from CLEAR 0.5:
- 0.5 checks the process owner's approval in `clear/approvals`. Here `clear/process` does, as `clear/approvals` is
  still report-only for the spec gates (PROC-1). PROC-17, which moves this repository to 0.5, says what happens to
  both.
- 0.5 works out what an approval covers from the change, in a pull request. Here a change is commits on develop,
  with several process deltas in flight between releases, so the delta's `files:` line names what its record
  covers, and the owner sees the list before signing.
- 0.5 proves what a commit could do by its signature: each role's checkout has its own key, and a person driving an
  agent signs as themselves. No commit here has ever been signed, so `clear/provenance` takes the trailers as they
  are written. Signing with the owner's own key would prove who made a commit, not the role, which the trailer still
  says; whether to turn it on is the owner's.

Left for CV-16, the app's change for 0.5:
- CLEARView 1.4.2's Sign sheet (viewer-window#16.12) says "It signs the delta with your name, as git's user.name
  gives it, and today's date." Its action runs `clear sign`, which now records the approval and changes no file, so
  the words are wrong until CV-16 changes them. The README and the Guide don't say how a delta is signed.
- The Tasks demo in `docs/hand-checks.md` writes PROC-1 with an `approved_by` line. With this command its Sign PROC-1
  task has no Sign… action, as the line comes out before a delta is signed, so the demo loses the line with CV-16,
  before those hand checks are made again.

Compared on 10 December 2026: in a scratch clone of this repository with a copy of the records and no remote, so that
no real record was written, on the system's Python, 3.9.6. Every run went through a cap of 20 to 40 processes and
120 to 600 seconds: none reached it, and none left a process behind.
- The old command (8326154's) and the new, on the same tree with this change: `--version`, `status`, `tags`,
  `ids --base main`, `radius help`, `fingerprint viewer-window` and `ledger help` printed the same. `todo` differed
  in its two sign tasks only: the old one listed PROC-13 and PROC-14 as "Not signed: no approved_by", with no
  command, and the new one as "Not signed yet", each with `clear sign` and its action. `clear/todo.json`'s inputs
  gained `clear/process-baseline.json`.
- `sign` refused, and wrote nothing: a builder's checkout, no `user.name`, `clear/rules.md`, a spec's delta, a file
  that isn't there, a symlink, PROC-12 (its `approved_by` line), and a delta whose `files:` line named
  `units/help/src/HelpUnit.swift`. It signed PROC-14 with its five files and PROC-13 with none: each record held the
  hashes the files had, the working tree didn't change, and signing PROC-14 again was refused as already approved.
  `todo` then listed nothing.
- This change, committed under today's rule (person, with a model): the new copy with `--own` passed every check,
  provenance and process included, as its commit is judged by the rules before it. As you'd run it, main's copy
  judged it and reported both deltas as unsigned, as a report only; the old copy with `--own` did the same.
- Commits made after it, each judged by the new copy and the old. A toolsmith's change to `clear/environment.md`
  with a delta naming it failed `clear/process` until the delta was signed, then passed. A toolsmith's commit to
  `clear/rules.md` with no delta failed `clear/roles` and `clear/process`, and one touching
  `specs/help/requirements.md` failed `clear/roles`. A person's commit naming claude-opus-5-5, a builder's naming a
  model `clear/models.yaml` doesn't list, and a commit with no Session trailer failed `clear/provenance`. A role
  named wizard failed `clear/roles`. A person's commit with no model passed. PROC-5 edited failed `clear/process` as
  changed since it was kept as history, and `todo` listed it to sign once its `approved_by` line comes out. A signed
  delta edited, and a file it names edited after it was signed, each failed `clear/process`. A file added and then
  taken out passed once the delta naming it was signed after the removal. The old copy's `clear/roles` passed all
  of them but one, a drafter's change to a sandbox stub, which the new one passes; it has no `clear/provenance`, and
  its process lines are a report only.

Expected radius: the five files on the `files:` line, this delta, and PROC-13's delta, whose `approved_by` line comes
out. No spec, contract, evidence, code, record or user doc changes.

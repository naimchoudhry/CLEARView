---
kind: process
ticket: PROC-17
files: [clear/VERSION, clear/rules.md, clear/roles/auditor-evidence.md, clear/roles/builder.md, clear/roles/drafter.md, clear/roles/toolsmith.md]
---
Why: CLEAR 0.5 was published on 10 December 2026. PROC-14, PROC-15 and PROC-16 took its toolsmith and approval
records, its interface and time limits, and its observed checks. This delta moves `clear:` in `clear/VERSION` to 0.5.
As 0.5 asks of the delta that takes a version, it lists 0.5's interface against this command. It also brings the
rules and the role files into line where those three didn't: a trial build to settle a look before Gate 1, the
drafter's `Product checks:` line, a format number on what tools read, and a copy of the command that never starts
another. It is the last of the four process changes that take 0.5 here.

What this changes:
- `clear/VERSION`: `clear: 0.5`, `command: 0.5.0`. The command's code doesn't change: PROC-15 already checks 0.5's
  interface, and `clear/todo.json` already has format 1 and 0.5's eight task kinds. The command version moves because
  what the command records does: a report records `clear` 0.5 and `command` 0.5.0, and `--version` and `capabilities`
  say so. The environment fingerprint holds the file, so every report goes stale and is written again.
- `clear/rules.md`:
  - CLEARView follows CLEAR 0.5.
  - A clause about how something looks or feels is settled on a trial build before Gate 1. The trial is on a branch
    `trial/<ticket>`, installed beside the released app under a name and bundle ID of its own, and nothing in it
    counts.
  - `capabilities` and `clear/todo.json` have format 1: a new field keeps the number, and a change that would break a
    reader takes a new one.
  - The interface is CLEAR's, and the delta that moves the version takes that version's interface with it.
  - The base's copy of the command runs the checks itself and never starts another (PROC-13).
  - The command keeps what 0.5 asks. `approve`, `handcheck`, `sign` and `todo` write as 0.5 has a command do where
    there is no CI, so they are no longer listed as departures. The departures from 0.5 are listed below.
- `clear/roles/drafter.md`:
  - The front matter says `clear: 0.5`, taken from `clear/VERSION` when the delta is written, where it said 0.3.
  - A clause about a look is a proposal until the owner has seen it on a trial build.
  - A section on checks on the built product: the `Product checks:` line, an entry point in the contract where a
    clause would otherwise need a hand, and unplanned checks at Gate 2. PROC-16 made the line required and left this
    file as it was.
- `clear/roles/builder.md`: a section on trial builds, and "Merge a trial branch" under Must not.
- `clear/roles/auditor-evidence.md`:
  - A `clear-needs: app` stub says how its clause is checked on the built product, by a person or by the observing
    auditor, for someone who has never read the code.
  - The report says whether the delta's Product checks line names each clause that could only be covered on the built
    product.
- `clear/roles/toolsmith.md`: a delta that moves `clear:` lists that version's interface.
- The builder's part, in a commit of its own after this one, as the toolsmith touches no Derived file:
  - README's "Built under CLEAR" says CLEAR 0.5, lists `observed/`, and says who checks the clauses that the evidence
    can't run.
  - `docs/hand-checks.md` says the same since PROC-16, and that its list is 1.4.2's.

CLEAR 0.5's interface, and this command:
- Required, all present: `status`, `fingerprint`, `ids`, `evidence`, `report`, `check-pr`, `capabilities` and
  `selftest`. The last two came with PROC-15.
- Named, seven present: `radius`, `worktree auditor`, `ledger`, `todo` (PROC-9), `sign` (PROC-14), `approve` and
  `handcheck`.
- Named, three left out, as the owner chose on 10 December 2026. 0.5 lets a command leave out any named subcommand:
  - `examples` runs each Example through the spec's oracles and property tests, and lists any that another clause
    rejects. The specs here have oracles, but their Examples are prose, such as "`docs/a.md` → lists `docs`,
    `docs/a.md`", which no oracle can take. The drafter checks them against each other before Gate 1, and the
    auditor's tests take each one in, as 0.5 has the auditor do where a spec's Examples can't go through an oracle; a
    clash goes back to Gate 1.
  - `matrix` writes a release's traceability matrix, from each hazard or control to its clauses, evidence, results,
    units, commits and approvals, for regulated work. No spec here names a control. For a person who asks, `ledger`,
    the reports and the approval records hold the same chain.
  - `qualify` runs a candidate auditor model against the qualification set. There is no set yet (PROC-1,
    `clear/models.yaml`), and until there is one, 0.5 asks for a full re-audit with each new auditor model.
- The project's own: `tags`. `capabilities` lists it, and no tool outside the repository relies on it.

CLEAR 0.5's twelve required checks, and this command's:
- Present: `clear/ids`, `clear/deltas`, `clear/roles`, `clear/evidence`, `clear/provenance`, `clear/docs`,
  `clear/hygiene`, `clear/interface` and `clear/approvals`. `clear/approvals` is report-only.
- The project's own: `clear/tags` and `clear/process`.
- Left out: `clear/currency`, `clear/radius` and `clear/budgets`, as below.

Where this departs from CLEAR 0.5 (rules.md says each):
- No `clear/currency`. No CI writes a report at every change, so `clear/evidence` runs the evidence of the specs a
  change touches, on a fresh seed. Whether a report is current matters to `status`, `todo` and the release, not to
  `check-pr`: a change that makes every report stale, as this one does, still passes it. This was so before 0.5, and
  no delta had said it.
- No `clear/radius`. A delta gives its expected radius in words, not as a set the command can compare.
  `clear/bin/clear radius` shows a change's radius to the people at the gates. PROC-11 said the deltas name no
  expected set.
- No `clear/budgets`. No clause sets a budget (rules.md, Tags), and the check comes with the first one.
- `clear/approvals` stays report-only, as it has been since PROC-1, so a spec delta's missing approval fails nothing
  in `check-pr`. It shows there and in `todo`, and every release here has waited for it. The process owner's
  approvals, which 0.5 checks in `clear/approvals`, are checked by `clear/process`, which is required. PROC-14 left
  this delta to say what happens to the two checks: both stay as they are.
- Nothing checks that the evidence fails first. CLEAR 0.4 and 0.5 have CI run a delta's new tests against main's
  code, and flag for Gate 2 an Add or Supersede whose new tests all pass there; 0.5 shows it as the red step of
  test-driven development. Here the auditor's commits come before the builder's, so the order shows in the history,
  but no check reads it. This too was so before 0.5.
- Nothing marks a trial's commits, so only the role files and the gates keep a trial branch from being merged.
- `selftest` works in a clone (PROC-15). PROC-16's departures stand: an observation's key is worked out over the
  files git keeps, the observation file is named `1.4.2-10.md`, and captures are kept outside the repository.

For CLEAR 0.6:
- 0.5's `clear/currency` and fails-first check assume CI, which writes a report and runs the new tests on the base at
  every change. Without CI, `check-pr` can either fail until a person has written every report a change made stale,
  or leave currency to the release, as here. A rule for projects without CI would settle which.

Left for the owner to decide:
- Whether `clear/approvals` becomes required, so that `check-pr` fails while a spec delta waits for an approval.
  Every release here has had all of them, so it would make a habit a check.
- Whether `check-pr` should check currency when it runs against main, at a release, and whether it should check that
  a delta's new tests fail on the base's code. That would mean a second build of the evidence for each change.

Left for CV-16:
- The app's changes for 0.5, as PROC-14, PROC-15 and PROC-16 list them. CV-16 is the first release that goes through
  the new flow: the person checks the delta's clauses and the sample, and the auditor observes the rest.
- Its look is settled on a trial build first, under a name and bundle ID of its own. `install.sh` has no way to make
  one yet; that is the builder's part of CV-16.

Compared on 10 December 2026, in a scratch clone of this repository at develop (PROC-16, 1ae158b), with a copy of the
records and no remote, so that no real record was written:
- With the old `clear/VERSION` and with the new, the same clone gave the same output for `status`,
  `status viewer-window`, `ids --base main`, `tags`, `radius help`, `ledger help` and `todo`'s list. They differed
  only in `--version` ("clear 0.5.0 (CLEAR 0.5)"), the two versions `capabilities` prints, the environment
  fingerprint that `fingerprint viewer-window` gives, and `clear/todo.json`'s fingerprint of its inputs. Every report
  was already stale under command 0.4.1.
- `report view-options` with the new file: 21 clauses, each with the same result as the last real report, PASS, and
  only the environment fingerprint differed. The record says `clear` 0.5 and `command` 0.5.0, and `status` then gave
  view-options as CURRENT, release ready.
- `selftest`, on the trial branch below with `clear: 0.5`, passed all 24 steps in 240 seconds and left nothing
  running.
- This change, committed in the clone as the toolsmith, with Claude Code (desktop app) and claude-opus-5-5, on
  PROC-16: with `--own` against develop, `clear/process` failed on the delta and its six files until the delta was
  signed in the clone, and then every check passed. As you'd run it against develop, where the command is the same,
  every check passed. Against main, main's copy (8326154) judged it and passed every check, reporting only that
  PROC-13 to this delta have no `approved_by` line, as that copy is from before PROC-14.
- The builder's README and docs commit on top of it, as the builder: every check passed, with `--own` against develop
  and against main as you'd run it. The same README change committed as the toolsmith failed `clear/roles`, which is
  why it is a commit of its own.
- `todo` then listed a report for each spec but view-options, whose report the comparison had written.

Expected radius: the six files on the `files:` line and this delta, then the builder's `README.md` and
`docs/hand-checks.md`. No spec, contract, evidence, code or record changes. Every report goes stale by its
environment fingerprint and is written again.

---
kind: process
ticket: PROC-16
files: [clear/bin/clear, clear/VERSION, clear/rules.md, clear/roles/auditor-observe.md]
---
Why: CLEAR 0.5 splits the checks made on the built product, for the NOT RUN clauses that no runner here can test,
between a person and the auditor. A person checks the clauses that a release's deltas add or change, which is what
they came to see, and at Tier 2 one in ten of the rest, drawn by the command. The auditor, a fresh session driving
the same build, observes the rest and writes down what it saw. Until now a person checked every one: 99, 98, 110, 110
and 62 clauses for 1.2.2, 1.3, 1.4, 1.4.1 and 1.4.2, recorded in sittings of up to 110 checks in under a minute, none
of which ever failed. This is the third of four process changes that take 0.5 here.

What PROC-10, PROC-11 and PROC-15 left:
- Each NOT RUN clause needed a person's passing hand check, keyed to the clause, its tagged files, the untagged files
  of its units and the app, and the project's settings, and carried into at most 5 releases. `todo` listed a hand
  check for every one without a standing pass, and `status` said how many stood, by the build they were made on.
- A delta's Hand checks paragraph said which clauses its change would need checked by hand, as free text.

What this changes:
- Who checks. For each NOT RUN clause, a person checks by hand the ones that the release's spec deltas add or clarify
  (a supersede delta adds the clause that takes the old one's place): the delta files that HEAD holds and the release
  base doesn't, the base being the release tag (`v*`) of the highest version among those HEAD holds, leaving out a
  tag on HEAD itself. At Tier 0 and 1 a person checks every one; no spec here is below Tier 2. The auditor observes
  the rest, in the role `clear/roles/auditor-observe.md` sets out: a fresh session in a worktree of its own at the
  commit whose build it drives, reading the specs and the tests that cite each clause, never the code. The role is
  `auditor`, under the tool and model `clear/models.yaml` already approves for it.
- What an observation is. A section of `specs/<spec>/observed/<version>-<build>.md`, such as `1.4.2-10.md`, whose
  front matter names the build (`build: 1.4.2 (10)`): `## <clause> pass` or `fail`, then `Steps:`, `Seen:` (required:
  what was seen, quoting the text on screen where that settles it) and `Captures:`, each capture as its SHA-256 and
  its name, the image kept outside the repository. It counts once the auditor commits it (the commit's Role trailer
  says `auditor`), on a commit whose project file names that build. The commit that last changed its heading holds
  it, as `git blame` says. A later observation of the same clause takes the place of an earlier one.
- Its key. The command works it out at the commit that holds the observation, by the rule a hand check's key follows,
  over the files git keeps there; no one types it. It stands while that key is the clause's key in the working tree,
  worked out the same way over the files git sees, and lapses and is carried as a hand check is (5 releases).
  `observed/` is in no fingerprint and no key, so writing an observation makes no report stale and lapses nothing.
- How each clause stands, in this order: a person's failed hand check fails it; so does a failed observation, until
  the code changes, which lapses it, or a person's passing hand check made after it overrules it; a person's passing
  check stands for it; then, at Tier 2 and 3, for a clause no delta of the release adds or clarifies and that wasn't
  drawn, a passing observation stands for it. Otherwise it waits: for a person (a delta's clause, a drawn one, any at
  Tier 0 or 1) or for the auditor. A report's row says which: PASS "observed by the auditor in 1.4.2 (10)", FAIL
  "observed failing by the auditor in …: what was seen", or NOT RUN "needs app; waits for a person: …" or "waits for
  the auditor: …". Hand checks and their rows are as they were.
- The Tier 2 sample. Of a spec's clauses whose standing observation passed and was committed since the release base,
  the command draws one in ten for a person, never fewer than three, or all of them when there are three or fewer.
  The seed is the latest commit since the base that touches the spec's `observed/` folder; the draw is the clauses
  whose SHA-256 of `<seed> <spec>#<clause>` sorts first. A drawn clause needs a person's passing check made at or
  after the seed's commit. `handcheck` records the seed in the check (`sample`) when the clause was drawn; a failed
  one voids every observation of the spec that the seed or an earlier commit holds, and says so: the auditor makes
  them all again, and a new sample is drawn. Tier 3 has no sample.
- `status` says, after each spec's release line, `product checks N: by a person …, observed …, failed …, waiting …`,
  each by the build it was made on, in place of `hand checks N: …`; with a spec named, it lists each clause's state
  and the observations that don't count, with why. The release line names who each waiting clause waits for.
- `todo` lists a hand check only for the person's share (a delta's clause, a drawn one, a failed one) and a task of
  the new kind `observe`, for an agent, for each clause the auditor observes, with the file to write. The Gate 2 task
  of a Tier 2 delta names, as unplanned, each clause the delta adds or clarifies that its report leaves NOT RUN and
  its Product checks line doesn't name. `todo.json`'s `inputs` add the checkout's branch, since a commit on it, such
  as an observation, can change the list.
- `clear/deltas`: a spec delta that adds or clarifies clauses has a `Product checks:` line once it changes in a
  change: `<spec>#<id>` for each clause it expects to be checked on the built product, with why no test here can
  reach it, or `none`. It takes the place of the Hand checks paragraph; earlier deltas keep theirs.
- `clear/roles`: the auditor may write `specs/*/observed/`; no other agent may. An observation alone changes no
  spec's evidence, so `check-pr` runs no spec's tests for it.
- `selftest` has 24 steps: two more bad changes, the builder writing an observation (`clear/roles`) and a delta with
  no Product checks line (`clear/deltas`), and a step that follows one view-options clause tagged in an app file
  through an app change (waits for the auditor), an observation the builder commits (still waits), the auditor's pass
  (observed), its fail (failed), a person's pass (checked by a person) and another app change (waits again).
- `clear/rules.md`: the Zones table's Evidence row, the Tests section, the Product checks line in Deltas, the
  builder's paths in Commits, `todo`'s tasks, and the observing auditor in Auditing without CI.
- Command 0.4.1: a failed observation can block a release, and a passing one turns a NOT RUN row into PASS, so a
  verdict can change. Every report goes stale, as `clear/VERSION` is in each environment fingerprint; they are run
  again once, after PROC-17.

Where this departs from CLEAR 0.5:
- An observation's key is worked out over the files git keeps, not every file in the folder: the commit that holds it
  is all the command can read later. A hand check's key still reads the working tree, ignored files and all, as
  PROC-10 set it, since changing it would lapse every check. The two agree on a checkout without ignored files in the
  app or the units, as this one is: for every clause of every spec at develop and at the five release commits, the
  working tree's hand-check key, git's view of it and the key at HEAD were equal. Opening the project in Xcode can
  add ignored files under `CLEARView.xcodeproj/`, which lapse hand checks and not observations.
- 0.5 names the file `observed/{build}.md`. This project's build reads "1.4.2 (10)", so the file is `1.4.2-10.md`,
  and the build itself is in its front matter.
- 0.5 archives captures with the release record. Here the observation holds each capture's SHA-256 and the image
  stays outside the repository, as the owner chose on 10 December 2026 (text first); there is no release archive to
  hold it.

For CLEAR 0.6:
- The seed is the latest commit that touches the observations, as 0.5 says, so each commit there draws again: an
  auditor that has seen a draw can commit once more and get another. In the trial below, a commit adding one failed
  observation drew a new sample. Pinning the draw once a person has checked a drawn clause, or seeding it by the
  release's commit, would close that.

Left for PROC-17 and CV-16:
- PROC-17 takes the command to a new version again, so the reports are run once, after it.
- CLEARView 1.4.2 lists an `observe` task under Other, as a kind it doesn't know (evidence#6.1), with nothing to run.
  CV-16 gives the auditor's tasks a section with no action for the person, shows a drawn clause's observation beside
  its hand check, and says in Evidence, for each NOT RUN clause, whether a person checked it, the auditor observed
  it, or it waits.
- `docs/hand-checks.md` lists every check of 1.4.2 for a person. The next release's lists only the person's share.

The replay. In a scratch clone, at each release's commit (9281e51 for 1.4, whose tag later moved to cc006d1), with
the tags made before it, the hand checks recorded before that release's own and the reports it shipped with (each
taken as current, as it was at the release), the new command's `todo`, then a passing observation committed as the
auditor for each clause it gave the auditor, then `todo` again for the sample:

| Release | Checked by hand | A person, now | Of which a delta's | Of which drawn | Observed | Planned |
|---|---|---|---|---|---|---|
| 1.2.2 | 99 | 31 | 23 | 8 | 73 | 28 |
| 1.3 | 98 | 13 | 2 | 11 | 96 | 10 |
| 1.4 | 110 | 25 | 14 | 11 | 96 | 22 |
| 1.4.1 | 110 | 15 | 3 | 12 | 107 | 12 |
| 1.4.2 | 62 | 6 | 1 | 5 | 61 | 6 |

90 checks by a person instead of 479, and 433 observations. Each of the first four releases is 3 over the plan:
web-content-safety, in `specs/policies/`, is Tier 2 too, and its three NOT RUN clauses, observed in those releases,
are three or fewer, so all three are drawn. At 1.4.2 their checks carried, and none was observed. The plan counted
the samples of viewer-window and evidence only; with web-content-safety left out, the replay gives its figures
exactly. At 1.2.2 the person checked 99 clauses and the release needed 96: three of them, viewer-window 8.1, 11.1 and
12.1, were checked before CV-11 superseded them in the same release. Before 1.4.2, hand checks were keyed by spec,
which PROC-10 changed, so none of them stands under the clause keys at those releases; as then, every NOT RUN clause
needed a check.

Compared on 10 December 2026: in scratch clones of this repository with a copy of the records and no remote, so that
no real record was written, on the system's Python, 3.9.6, each run of a command under a cap of processes and time
that none reached:
- Keys: as above, the hand-check key, the observation key on the working tree and the observation key at HEAD were
  equal for all 254 clauses at develop (PROC-15, db59e4a), and for every clause at each of the five release commits.
- The old command (db59e4a's) and the new on the same tree, at command 0.4.0, where every report is current, and at
  0.4.1, where every one is stale: `--version`, `tags`, `ids --base main`, `radius help`,
  `fingerprint viewer-window`, `ledger help` and `todo` printed the same, and `todo` wrote the same tasks. `status`
  gave the same verdicts, release lines, counts and builds, as `product checks N: by a person N (…)` where the old
  one said `hand checks N: …`; with a spec named, the new one adds a line for each clause. `todo.json`'s `inputs` add
  the branch.
- `evidence` for every spec, with the old command and then the new, took 432 and 429 seconds and gave the same counts
  and verdicts. On one run of every spec's tests, evaluated by each command, every row, verdict and release line was
  the same, for all 254 clauses.
- `selftest` passed all 24 steps, in 265 seconds while other builds ran, and left nothing running; without `--keep`
  it left no clone. Its first run found a fault in this change: `evaluate()` gave `product_checks()` a count of tests
  where the list of clauses was meant, so `evidence`, `report` and `check-pr` stopped with a TypeError.
- On the good change and the 15 bad ones that `selftest` made, kept in its clone, and on a branch where the auditor
  commits an observation, the old command and the new, each with `--own` against the clone's main, gave every check
  the same state on every branch but two, as meant: the new `clear/deltas` rejected the delta with no Product checks
  line, which the old one passed; and the old `clear/roles` rejected the auditor's observation, which the new one
  passed. Both rejected the builder's observation.
- Tier 2's sample, at 1.4.2 in the replay's clone, on viewer-window: after the auditor's 50 observations, 45 stood as
  observed and 5 were drawn for a person, with the one delta clause. The person failed a drawn one: `handcheck` said
  it voided the observations, and the other 49 waited for the auditor again, with nothing drawn. Observed again, a
  new sample of 5 was drawn by the new commit. A failed observation of 1.1 blocked it until a person's pass overruled
  it, and the failed drawn clause stood failed until a person passed it.
- A Tier 2 delta clarifying two clauses that its report leaves NOT RUN, with a Product checks line naming one: the
  Gate 2 task named the other as unplanned; with `Product checks: none.`, both; with no line, `clear/deltas` rejected
  it and Gate 2 named none.
- This change, committed in the clone as the toolsmith, with Claude Code (desktop app) and claude-opus-5-5, on
  PROC-15: the new copy with `--own` against develop failed `clear/process` on the delta and its four files until the
  delta was signed in the clone, and then passed every check. As you'd run it against develop, develop's copy
  (PROC-15's) judged it and passed every check, and PROC-15's copy with `--own` did the same. Against main, main's
  copy (8326154) judged it and passed every check, with PROC-13 to this delta reported as having no `approved_by`
  line, a report only, as that copy is from before PROC-14. `todo` then listed a report for each of the seven specs,
  which command 0.4.1 makes stale.

Expected radius: the four files on the `files:` line and this delta. No spec, contract, evidence, code, record or
user doc changes.

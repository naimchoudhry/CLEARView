# CLEAR rules for CLEARView

CLEARView follows CLEAR 0.8 (Clause-anchored contracts, Ledgered change, Explicit local units, Audited
independently, Regenerable not repaired). Every agent except the auditor follows this file. The auditor follows
only its role file in `clear/roles/`, plus the platform facts in `clear/environment.md`, which every role may read.

Run `clear/bin/clear status` at the start of a session. If a spec is current, start from its `requirements.md`
instead of re-reading source.

## Zones

| Zone | Paths | Written by | Changed by |
|---|---|---|---|
| Source | `specs/*/requirements.md`, `specs/*/deltas/`, `units/*/contract/` | Drafter or a person | A delta that the spec owner approves |
| Evidence | `units/*/tests/audit/`, `specs/*/findings/`, `specs/*/observed/` | Auditor only | The auditor, from the spec and contracts alone, and on the built app for what it observes |
| Derived | `units/*/src/`, `units/*/tests/unit/`, `units/Package.swift`, `app/`, `Support/`, `CLEARView.xcodeproj/`, `install.sh`, `specs/*/design.md`, `specs/*/tasks.md`, and the user docs (`README.md`, `docs/`) | Builder or a person | Anything that passes the evidence |
| Process | `clear/`, `.githooks/`, `.gitignore`, `AGENTS.md`, `CLAUDE.md` | The toolsmith (`clear/roles/toolsmith.md`), or a person | A delta in `clear/deltas/` that the process owner approves with a record (`clear/bin/clear sign`) |
| Records | the `clear-records` branch | `clear/bin/clear report`, `approve`, `handcheck`, `renew` and `sign` only; `approve`, `handcheck`, `renew` and `sign` are a person's, never an agent's, in Terminal or in CLEARView | Never rewritten |

The auditor sandbox's stubs (`clear/sandbox/stubs/`) follow their contracts, so the drafter writes them with the
contract they follow, and `clear/process` doesn't count them as process files (PROC-14).

`vendor/` holds third-party code copied in unmodified. It changes only through an Add delta (or a supersede for a
major upgrade) and a matching entry in `clear/dependencies.yaml`. Nobody edits a vendored file in place.

The builder can read and run evidence, never edit it. A failing audit test means the code is wrong, or the
clause is: raise it, don't change the test.

## Layout

All units live in the Swift package `units/Package.swift`. One folder per unit, organised by feature:

```
units/<unit>/
├── contract/        <Module>Contract   types, protocols, entry point     // clear-contract: <spec>
├── src/             <Module>           the one implementation            // clear-implements: <spec>#<id>
└── tests/
    ├── audit/       <Module>Audit      evidence, auditor only            // clear-clause: <spec>#<id>
    │   ├── <spec>/  one folder per spec
    │   ├── oracles/
    │   └── fixtures/ synthetic data only
    └── unit/        <Module>UnitTests  builder tests, never evidence
```

- `app/` is the composition root: the `@main` app, its scene and menu commands, and the wiring that passes one
  unit's implementation to another through its contract. It holds no feature logic.
- A unit's implementation imports other units' **contracts** only, never their implementations. Only `app/` and
  audit targets import implementations.
- Each implementation target exposes one entry point, an `enum <Module>Unit` conforming to the entry-point
  protocol its contract names, which the evidence and `app/` call.

## Clauses

```
- [2.4] WHEN <trigger>, THE <Subject> SHALL <behaviour>.
  - Must not: <what must never happen>
  - Example: <concrete input> → <concrete result>
  - Decided: 2026-12-02. <why>
```

- IDs are written out and permanent once cited. Never renumber, reuse or insert; append the next free ID.
- A removed clause stays as a tombstone: `- [2.1] SUPERSEDED by 2.4 on <date> (delta <ticket>)`, `RETIRED`, or
  `MOVED to <spec>#<id>`.
- Every Tier 0, 1 and 2 clause has at least one Example. Tier 3 clauses should.
- Cross-spec references carry the spec: `project-files#2.6`.
- Quote IDs in YAML: `"2.10"`.
- Split a spec before it grows past about 40 live clauses, along a line a user would recognise, such as one window
  or one flow: Move deltas carry the clauses across, and each old ID stays as a tombstone that points to the new
  one. Reports, approvals and staleness are counted for a whole spec, so every change to a large spec is a large
  change. `viewer-window`, with 119 live clauses on 9 December 2026, is past it (PROC-11).

## Deltas

Every change to clauses is a file `specs/<spec>/deltas/<ticket>-<kind>.md`, kind one of add, supersede, clarify,
retire, move, fix. One ticket that changes two specs has a delta file in each, under the same key. Ticket keys are
`CV-<n>` (no tracker). A bug that shows a rule was missing is an Add whose regression test cites the new clause and
the violated one. A bug in code that breaks a clause as it is written is a Fix (CLEAR 0.6, PROC-25): `clauses: { fix:
[…] }` names the broken clauses and nothing else, a `Missed:` line says why the evidence didn't catch it, no clause's
text changes, and a test of the auditor's that the change adds or changes cites each one, failing on the old code.
`clear/deltas` checks all four. A change with no delta (a refactor) must pass the existing evidence unchanged. A revert takes its delta with it. New
third-party dependencies need a delta. A delta whose change users can see says `visible: true`, and the user
docs change with it (`clear/docs`). A delta that adds or clarifies clauses has a `Product checks:` line, which
`clear/deltas` requires once the delta changes: the clauses it expects to be checked on the built product, each as
`<spec>#<id>` with why no test here can reach it, such as `viewer-window#7.1 (needs app: a second window)`, or
`none`. It replaces the Hand checks paragraph of earlier deltas: a person checks the NOT RUN clauses the delta adds
or clarifies, so Gate 1 sees what the change will cost them. A clause the delta adds or clarifies that its report
leaves NOT RUN, and that the line doesn't name, shows on the Gate 2 task as unplanned (CLEAR 0.5, PROC-16).

Since CLEAR 0.8 (PROC-25) a delta also says:
- Each clause's check lane, after it on the Product checks line: `run` (evidence that runs on the built product),
  `observe` (the auditor's observation) or `eye` (only a person can judge it), as in
  `viewer-window#7.1 eye (needs app: how the second window looks)`. Gate 1's task counts them. A clause whose latest
  lane is `eye` is checked by a person, never observed. A clause with no lane is reported, not refused.
- An answer to each hazard in `clear/hazards.md`, under a `Hazards:` heading: `- H<n>: <the clauses it bears on and
  what they ask for there>`, or that it doesn't apply and why. `clear/approvals` reports a hazard with no answer, and
  Gate 1's task names it. An answer can't be checked for being right; the approver reads it.
- Anything that isn't intent under a `Notes:` heading, last in the file: an answer to a finding, what was tried, a
  correction to a reason. The intent fingerprint leaves Notes out, so writing one costs no approval.
- Its contract change, written before Gate 1: `clear/bin/clear approve` refuses Gate 1 for a delta whose Contract
  paragraph names, in backticks, a file that isn't there yet.

A Tier 2 or 3 change that changes no clause's behaviour has no delta when it is one of two kinds, named in each of its
commits with a `Kind:` line and a `Ticket:` line (CLEAR 0.8, PROC-25):
- `Kind: looks`: how something appears, where no clause describes it, such as a colour, a spacing or a font. The
  owner looks at the build before it merges.
- `Kind: upkeep`: version numbers, build settings, manifests, dependency updates inside the policy.

`clear/deltas` refuses such a commit when it changes a spec, a contract or a test, or a file tagged with a Tier 0 or 1
clause, or names another kind. Every report it makes stale runs again and passes. Where it changes a file tagged with
a clause, the backward check, `findings/<ticket>.md`, confirms that no clause's behaviour moved; `clear/approvals`
reports one that has none. A look that is changed back, argued over or broken later has shown that it matters: its
next change writes the clause, in a delta.

A clause about how something looks or feels, such as a layout, a colour or the wording of a message, is settled on a
trial build before Gate 1, as its intent is found by looking (CLEAR 0.5, PROC-17). The drafter writes the clause as a
proposal, the builder makes a trial of it on a branch `trial/<ticket>`, installed beside the released app under a
name and bundle ID of its own, and the owner looks and changes the clause, or has the drafter change it, until it is
right. Nothing in a trial counts: it has no approval, evidence, check, record or merge. Gate 1 then approves the
settled clause once. The auditor writes its evidence from that clause alone, never from the trial, and the builder
may keep whatever of the trial's code passes it. At Tier 0 and 1, which no spec here has, a trial is a prototype
outside the repository, and none of its code is kept.

## Tags

- Contract files start with `// clear-contract: <spec>[, <spec>…]`.
- Implementation files (Swift, JavaScript, HTML, CSS) list the clauses they implement near the top, **one
  clause per line**, in ID order: `// clear-implements: <spec>#<id>`. Every file in `src/` and `app/` carries at
  least one. (Two branches adding clauses to one shared tag line would conflict.)
- Each audit test is preceded by `// clear-clause: <spec>#<id>[, …]` and its name starts `<spec>#<id>:`.
- A test that needs something a runner may lack says so on the line after its clause tag:
  `// clear-needs: display`. See Tests.
- Code shaped by a performance budget carries `// clear-budget: <spec>#<id>`. There are no budgets, so there is
  no optimised code: readable first.

## Tests

- Evidence uses Swift Testing. Results are PASS, FAIL, NOT RUN (a declared need the runner lacks, with the reason;
  blocks the release until it passes elsewhere or is checked on the built product) and BACKLOG (no evidence yet;
  Tier 3 only, and never for Tier 0 or 1).
- A NOT RUN clause is checked on the built product, on the build that will ship (CLEAR 0.5, PROC-16). A person
  checks by hand the ones that the release's spec deltas add or clarify: the delta files that the release base
  doesn't have, the base being the release tag of the highest version among those HEAD holds, other than one on
  HEAD itself. The auditor observes the rest (`clear/roles/auditor-observe.md`). At Tier 2 the command then draws
  one observed clause in ten for a person to check by hand, never fewer than three, or all of them when three or
  fewer were observed: from the observations committed since the base, seeded by the latest commit since then that
  touches the spec's `observed/` folder, so the auditor can't know the draw before it commits, and every run draws
  the same. At Tier 3 there is no sample, and at Tier 0 and 1 a person checks every one. `clear/bin/clear todo`
  lists the person's hand checks and the auditor's observations, and `status` says of each such clause whether a
  person checked it, the auditor observed it, or it waits, and for whom. A report's row for each such clause says
  the same, for a tool to show, in `product_check`: `by`, whose check its result rests on, `person` or `auditor`, or
  null while it waits; `waits`, whom it waits for, or null; and `observation`, the file that holds the auditor's
  standing observation of it, or null. `todo`'s hand check of the clause names that file as its `path`, so the
  person can see what the auditor did and saw (PROC-18).
- An observation is a section of `specs/<spec>/observed/<version>-<build>.md`, whose front matter names the build
  (`build: 1.4.2 (10)`): `## <clause> pass` or `fail`, the steps taken, what was seen (the text on screen where
  that settles it), and the SHA-256 of any capture, which is kept outside the repository. It counts once the
  auditor commits it, on a commit whose project file names that build. The command works its key out at the commit
  that last changed its heading, by the hand-check rule below, over the files git keeps; no one types a key. It
  lapses and is carried as a hand check is. `observed/` is in no fingerprint and no key, so writing it makes no
  report stale.
- A failed observation blocks the release until the code changes, which lapses it, or a person's passing hand
  check made after it overrules it; the records keep both. A person's failed check of a clause drawn from the
  observations voids every observation of that spec held by its seed or an earlier commit: the auditor makes them
  all again, and a new sample is drawn. `clear/bin/clear handcheck` records the seed of the draw it answers.
- A hand check belongs to one clause (PROC-10). It lapses when the clause's text changes, when a file tagged
  `clear-implements` with that clause changes, when a file with no tag changes in the spec's units or in the app
  shell, or when the Xcode project's settings change apart from its two version numbers. So tag every source file,
  and keep each file to few clauses: a file tagged with many clauses lapses them all. `clear status <spec>` and
  `clear todo` say for each lapsed check which of these changed, and which files, worked out from the commit it was
  recorded on (PROC-24).
- At Tier 2 and 3 a check that lapsed only through a file with no tag, or the project's settings, can be renewed
  instead of made again (CLEAR 0.8, PROC-24). The backward check of the change says, for each such clause, whether
  its behaviour could have moved: a line `- CLEARS <spec>#<id>: <why not>` for each one it clears, and `- HOLDS
  <spec>#<id>: <why>` for one it can't. The person renews the cleared ones with `clear/bin/clear renew <spec>
  --finding <file>`, one record for them all, and makes the others again. A renewed check is still carried from the
  build it was made on. The command refuses a finding the auditor didn't commit, and any clause whose text or tagged
  files changed too.
- A hand check's note says what the person did and what they saw, in their own words: `handcheck` refuses a blank
  note and the placeholder `todo` shows. A tool that shows a check gives `--shown` and `--answered`, the times in UTC
  when the clause was put in front of the person and when they answered; `clear status` counts, for the build, the
  checks answered within 5 seconds of being shown and those recorded within 5 seconds of the one before, and for
  each spec the hand checks and approvals that repeat one made before (CLEAR 0.8, PROC-24).
- A hand check records the build it was made on. One that hasn't lapsed is carried into the next release, and
  `clear status` and the reports say so, with that build. It is done again once 5 releases of later versions than
  that build have been tagged (PROC-11). Sign one clause at a time, on the build that will ship: dozens signed in
  one minute were confirmed, not done, and say that the rules ask for more checks than a person can make.
- Each hand check is a debt, paid at every change that reaches its clause. `clear status` counts each spec's. Keep
  each test's `clear-needs` line accurate, move a clause to evidence that runs as soon as a runner can provide what
  it needs, and say in the test when only an eye can judge a clause, such as how a layout looks.
- Needs the runner can provide: `display` (a logged-in macOS session with a window server: WebKit and AppKit
  views), `network`, `app` (the built app running). `clear/bin/clear` sets `CLEAR_PROVIDES` to what this runner
  has; tests read it through their fixtures.
- Every test has a time limit: `time_limit` (seconds) in the spec's front matter, unless the test sets a shorter
  one. A test past its limit is a FAIL that names the test and the limit.
- A test that measures (pixels, timing, colours) first measures a known reference in the same run, and fails as
  an instrument fault if the reference reads wrong.
- Property tests take their seed from `CLEAR_SEED` and print it on failure. A failure on a new seed is triaged by
  the auditor first: a wrong generator or oracle is fixed in the evidence, a code fault becomes a regression test
  with that seed.
- Keep shared helpers and fixtures small; anything one spec needs lives in its own folder.

## Code

- Swift 6, default actor isolation MainActor, structured concurrency (async/await, `Task`, actors). No completion
  handlers, Combine or GCD in new code. `NavigationSplitView`/`NavigationStack`, never `NavigationView`.
- No global mutable state, no reflection-based dispatch. Pass dependencies in (scanners, readers, link openers).
- Use unique, greppable names. Duplication inside a unit beats a shared abstraction across units.
- Readable first; comments say why, briefly.

## Commits

- Commit only when the owner asks. Role settings belong to one checkout, never the shared config: with
  `extensions.worktreeConfig` on, run `git config --worktree core.hooksPath .githooks`,
  `git config --worktree clear.role <person|drafter|builder|auditor|toolsmith>`, `git config --worktree clear.tool …`
  and `git config --worktree clear.model …`. Never set `clear.*` or `core.hooksPath` without `--worktree`.
- An agent never commits as a person (CLEAR 0.5, PROC-14). The person role is for what the owner does themselves,
  such as a Decided line, and a person's commit names no model: the owner's checkout sets `clear.role person` and no
  `clear.tool` or `clear.model`, so the hook writes `Tool: none` and `Model: none`. An agent commits in the role it
  worked in, with a tool and model that `clear/models.yaml` approves for it:
  `git -c clear.role=… -c clear.tool=… -c clear.model=… commit`.
- One role per commit. `.githooks/prepare-commit-msg` writes the Role, Tool, Model and Session trailers from those
  settings; nobody types them. The builder never commits under `tests/audit/`, `findings/` or `observed/`.
- `git worktree add` copies the role settings of the checkout it runs in, so a worktree made from the owner's
  checkout starts as `person`, with no model, and the roles check lets `person` write anything. Before a new
  worktree's first commit, set its own `clear.role`, `clear.tool` and `clear.model`, or give all three with each
  commit: `git -c clear.role=… -c clear.tool=… -c clear.model=… commit`.

## Checks

`clear/bin/clear check-pr` runs every check locally, in the order `clear/bin/clear capabilities` lists them: ids,
deltas, tags, roles, provenance, docs, hygiene, interface, evidence and process, and approvals (report-only for now).
There is no CI, so run it before every merge. Only reports written by `clear/bin/clear report` to `clear-records`
count, and only approvals written there by a person running `clear/bin/clear approve`. An approval in a chat is not a
gate. A person holding two roles approves in each capacity, and at Tier 2 and 3 one approval may name several
(`--as spec,product`); the record lists each. A small change may take Gate 1 and Gate 2 in one sitting at the end,
with the delta, the evidence and the report side by side: five clauses or fewer, no contract change, and a change to
no units but those its spec lists, as the deltas name no other expected set. Anything larger takes the gates in order
(CLEAR 0.4, PROC-11).

Each commit made since PROC-14 has the Role, Tool, Model and Session trailers, a person's commit names no model, and
an agent's tool and model are approved for its role in `clear/models.yaml` (`clear/provenance`). A commit is judged
by the rules it was made under. Every process delta is approved by a record as it is now, and every process file a
change touches is, as it is now, named on the `files:` line of a delta whose record holds it (`clear/process`). A
correction to a signed delta, or to a file it names, waits for a new signature. PROC-1 to PROC-12 were approved with
an `approved_by` line, before an approval was a record: each stands as history while it is as
`clear/process-baseline.json` holds it, and an edit to one needs a record like any other (CLEAR 0.5, PROC-14).

`clear/bin/clear capabilities` says what the command offers, as JSON with a format number: the CLEAR and command
versions, its subcommands and its checks. Tools outside the repository, CLEARView among them, use only what it lists.
`clear/interface` runs the change's copy of the command, whichever copy runs the checks, and fails when its
`capabilities` leaves out a subcommand the CLEAR version in `clear/VERSION` requires, lists one that doesn't run, or
leaves out one that runs (CLEAR 0.5, PROC-15). `capabilities` and `clear/todo.json` both have format 1: a new field keeps the number, as a
reader ignores the fields it doesn't know, and a change that would break a reader takes a new one. The interface is
CLEAR's: of this command's subcommands only `tags` is the project's own, and no tool outside the repository relies on
it. A report's `product_check` is the project's own too (PROC-18): a tool may show it where a report has it, and
works without it. The delta that moves `clear:` in `clear/VERSION` takes that version's interface with it: it lists
each of its subcommands as present or left out, with the reason for each one left out, and the command's list of
required ones changes to match. Of those CLEAR 0.8 names, this command leaves out `examples`, `matrix` and `qualify`,
for the reasons PROC-17 gives, and has the rest, `renew` among them (CLEAR 0.8, PROC-26).

The checks come from the base: when a change edits `clear/bin/clear`, `check-pr` runs the base's copy, so a change
can't choose the checks that judge it, and `--own` tries the change's own copy. The base's copy finds that it is the
copy and runs the checks itself, so it never starts another, and `check-pr` refuses a base's copy from before
PROC-13, which would start copies of itself without end (CLEAR 0.5, PROC-13). Each report run adds a record of its
own, filed under the spec's five fingerprints and the run, so no run writes over another, and a run whose evidence
doesn't build writes none, as it judged nothing. A spec is current when the latest report for its fingerprints is
PASS and no run on the same fingerprints failed a test: a failure can't be re-run until it passes, only fixed in the
code or the evidence. A failed hand check isn't a run: it stands until a person records a passing one (CLEAR 0.3,
PROC-12).

`clear/bin/clear todo` lists what remains to be done, worked out as `status` and `check-pr` work it out: the person's
tasks (approvals, hand checks, process deltas to sign) and an agent's (reports, findings to answer, observations for
the auditor, backlog), each with the `clear/bin/clear` arguments that carry it out, where the command carries it out.
It prints the list and writes it to `clear/todo.json`, which isn't committed, for CLEARView's Tasks section. Run it
again after a change; the app says when the list may be out of date. A spec's hand checks and observations are listed
while its report is current, and also while the report is blocked not by a failed test but by checks on the built
product or by clauses without evidence, so that a person sees the hand check that overrules a failed observation.
Such a report is offered to run again only once a new one wouldn't be blocked (PROC-19).
`clear/bin/clear sign <delta>` records the process owner's approval of a process delta on `clear-records`: their git
`user.name`, the time, and the hash of the delta and of each file its `files:` line names. It edits no file, and a
delta carries no `approved_by` line (CLEAR 0.5, PROC-14).

CLEARView runs `clear/bin/clear` for the person, only in a project they allow: `todo`, to bring the list up to
date, and a task's action once they have confirmed its command. An agent never approves, records a hand check or
signs a process delta, in Terminal or in CLEARView: those steps are the person's.

## The command

`clear/bin/clear` keeps what CLEAR 0.8 asks of a clear command. It calls no model and needs no network: the same
files, seed and environment give the same verdict. It works the fingerprints out again from the files in front of
it at every run. Agents and the person run the same subcommands and get the same lines. A failed check exits
non-zero and names the clause, file or commit at fault. A name that isn't a spec, an argument it doesn't know or a
`--base` that names no commit stops it before anything is built or written. Reports and approvals have a fixed
shape, each spec is judged on its own units' evidence, and it needs only git, Python's standard library and the
Swift toolchain. Its version is pinned in `clear/VERSION`.

Every run has a time limit: two hours for `evidence`, `report`, `check-pr` and `selftest`, ten minutes for the rest,
or `CLEAR_TIME_LIMIT` seconds. When a run ends, by finishing, failing, passing its limit or being stopped (SIGTERM,
SIGINT or SIGHUP, sent to it or to its process group, as Ctrl-C in Terminal and CLEARView's Stop send them), every
process it started ends with it, the test runner's helpers included, and a run that is stopped fails, says why, and
writes no record. Its long runs, such as `swift build`, `swift test` and a base copy's `check-pr`, start in a session
of their own, so that a signal to its group reaches the command alone, which ends them. A run killed outright, with
SIGKILL, can't end what it started, so stop one with Ctrl-C or SIGTERM (CLEAR 0.5, PROC-15, PROC-20).

Every run also keeps within two ceilings: at most 64 processes running under it at once, and at most 4 GB of disk
filled while it runs, or `CLEAR_MAX_PROCESSES` and `CLEAR_MAX_DISK_GB`. A cold build of the units reaches 23
processes and 0.45 GB. A run that reaches a ceiling stops as one past its time limit does, says which, and writes no
record. A run that writes a record or builds and runs the evidence (`evidence`, `report`, `check-pr`, `selftest`,
`approve`, `handcheck`, `renew`, `sign`, `worktree`) takes the checkout's lock: a second one in the same folder waits
up to a minute (`CLEAR_LOCK_WAIT`) and then refuses, naming the run that holds it. The runs it starts itself, such
as main's copy under `check-pr`, share its lock, and the lock is per worktree. The read-only subcommands and `todo`
run beside it. Every run gets a temporary folder of its own, which the programs it starts get as `TMPDIR`, so the
tests' settings, caches and files go there, and it is removed when the run ends. `report` writes no record, and
`check-pr` fails `clear/evidence`, when the files it judged changed while it ran (CLEAR 0.8, PROC-26).

There is no CI, so `approve`, `handcheck`, `renew` and `sign` write a person's records, and `todo` writes `clear/todo.json`,
which git ignores, for CLEARView's Tasks section, as CLEAR 0.5 has a command do where there is no CI (PROC-9,
PROC-14). `clear/bin/clear selftest` tests the command like code that matters: each check passes a good change and
rejects a bad one, each subcommand `capabilities` lists runs, and a run past its time limit, runs stopped while it
builds and while the tests run, and `check-pr` against a copy of itself leave nothing running. Every change to the
command is the toolsmith's, with a process delta that says what was compared: the old and new command run on the same
inputs, in a copy of the repository, so that the trial writes no real record, and `selftest` passing on the new
command. A change that could alter a verdict takes a new command version, which makes every report stale.

Where it departs from CLEAR 0.8, and why (PROC-17, PROC-26):

- `selftest` works in a clone that it makes and then removes, not in the real repository, as its good change needs a
  Gate 1 approval and a signed process delta, which may be written only in a clone (PROC-15).
- `check-pr` runs nine of CLEAR 0.5's twelve required checks, and two of its own, `clear/tags` and `clear/process`.
  It has no `clear/currency`: no CI writes a report at every change, so `clear/evidence` runs the evidence of the
  specs a change touches on a fresh seed, and nothing is released until each spec's latest report matches its
  fingerprints and passes, as `status` shows. It has no `clear/radius`: a delta gives its expected radius in words,
  not as a set the command can compare, so `clear/bin/clear radius` shows a change's radius to the people at the
  gates. It has no `clear/budgets`: no clause sets a budget, and the check comes with the first one.
- `clear/approvals` is still report-only, as it has been since PROC-1: a missing Gate 1 or Gate 2 approval shows in
  `check-pr` and `todo`, and fails nothing. The process owner's approval of a process change, which CLEAR 0.5 checks
  in `clear/approvals`, is checked by `clear/process`, which is required (PROC-14).
- Nothing checks that the evidence fails first. CLEAR 0.5 runs a delta's new tests against the base's code and flags
  for Gate 2 an Add or Supersede whose new tests all pass there. Here the auditor's commits come before the
  builder's, so the order shows in the history, but no check reads it.
- The command is a script in `clear/bin/`, not an installed and pinned package, and the project's facts (the app's
  folder, the release tags, the base branch) are in it. CLEAR 0.8 prefers one command installed in each project; the
  owner chose to keep this one until such a package exists (PROC-26).
- `check-pr` and `report` build and run in the checkout, not in a copy made for the run: a copy would rebuild the
  units from nothing at every run. Instead they compare the files at the start and the end, and a run whose files
  changed records nothing and fails, so an edit made while it runs is never judged as if it had been there (PROC-26).
- The disk ceiling counts the free space of the checkout's volume, so another program filling the disk while a run
  goes counts against it too (PROC-26).
- The context budgets are reported by `status`, and nothing fails on them. Three units are over the unit budget
  (PROC-26 gives the counts); splitting each is a Move delta of its own.

## Context budgets

`clear/models.yaml` sets two budgets in tokens, counted as characters divided by four (CLEAR 0.8, PROC-26). The unit
budget is one unit's clauses, contract and evidence, loaded in one pass. The regeneration budget is one file with
the clauses it implements, its unit's contract and the evidence files that cite those clauses. `clear/bin/clear
status` gives the units over the first, which are to be split by clauses, and the files over the second, which are
patched and never regenerated; `status <spec>` lists each of the spec's files over it. A role loads the files its
role file names and nothing else, rules and contracts first.

## Auditing without CI

The auditor works in a sandbox made by `clear/bin/clear worktree auditor <spec…> --export <dir>`: role files,
`clear/environment.md`, the specs and deltas, the contracts and the existing evidence, never the implementation.
It may compile its tests there against stub implementations that only satisfy the contracts. A coordinating agent
copies the evidence back, runs it, and returns only the results. The backward check is a fresh auditor session on
a full, read-only checkout. The observing auditor is a fresh session in a worktree of its own, at the commit whose
build it drives; it reads the specs and the tests that cite each clause, never the code (PROC-16).

## Project docs

User-visible changes update the user docs in the same change: `README.md`, and the app version
(`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION` in `CLEARView.xcodeproj/project.pbxproj`, both configurations).

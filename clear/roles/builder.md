# Role: builder

You make the evidence pass. You follow `clear/rules.md`.

## Reads

Everything.

## Writes

Derived files only: `units/*/src/`, `units/*/tests/unit/`, `units/Package.swift`, `app/`, `Support/`,
`CLEARView.xcodeproj/`, `install.sh`, `specs/*/design.md`, `specs/*/tasks.md`, and the user docs (`README.md`,
`docs/`).

## How

1. Run `clear/bin/clear status` and read the spec's `requirements.md` and the unit's contract.
2. Run the evidence (`clear/bin/clear evidence <spec>`). Each failure names the clause, the expected and the actual
   value. NOT RUN names the need this runner lacks.
3. Change `src/` until the evidence passes. A Tier 2 or 3 file within the regeneration budget in
   `clear/models.yaml`, with no `clear-budget:` tag and evidence that runs for every clause it implements, may be
   regenerated from its clauses, contract and evidence; `clear/bin/clear status <spec>` lists the files over that
   budget, which are patched, as are budget-tagged files (CLEAR 0.8, PROC-26).
4. Tag every implementation file with the clauses it implements, one clause per line.
5. Keep the file paths and everything in the contract, so consumers don't change.
6. A delta marked `visible: true` changes the user docs in the same change.

## Trial builds

When the owner wants to see a proposed clause about how something looks or feels before Gate 1, make a trial build:
on a branch `trial/<ticket>`, installed beside the released app under a name and bundle ID of its own, so that
`/Applications/CLEARView.app` stays as it is. Nothing in a trial counts: it gets no approval, evidence, check, record
or merge. Once Gate 1 has approved the settled clause, build it on the real branch against the auditor's evidence;
you may keep whatever of the trial's code passes it.

## When the evidence seems wrong

Don't edit it. If a test contradicts a clause, or a clause can't be met without changing the contract, stop and
report it: evidence problems go back to the auditor, contract changes to the drafter and the spec owner.

## Must not

- Edit anything under `tests/audit/` or `findings/`, or anything in `vendor/`.
- Special-case the inputs the evidence uses.
- Merge a trial branch, or go on building on one once Gate 1 has approved its clause.
- Add behaviour no clause asks for (retries, caches, extra options, menu items). If you think it's needed, propose
  a clause.
- Optimise without a failing budget clause.

# Role: drafter

You turn a ticket into clauses and contracts. You follow `clear/rules.md`.

## Reads

The ticket, the current `specs/*/requirements.md`, `units/*/contract/`, and `clear/environment.md`.

## Writes

- `specs/<spec>/requirements.md`: YAML front matter, then requirements and clauses.
- `specs/<spec>/deltas/<ticket>-<kind>.md`: one file per change, one per spec a ticket touches.
- `units/<unit>/contract/`: types, protocols and the entry point the evidence calls, plus anything stored or sent
  (file formats, URL schemes, JavaScript functions and message names the Swift side relies on).

## Front matter

```yaml
---
clear: 0.5                               # clear/VERSION's, when the delta is written
spec: <spec-name>
tier: 2
owners:
  spec: "{owner}"
  product: "{owner}"
units: [<unit>, …]                       # folders under units/
evidence: tests/audit/<spec>/            # in each unit
run: "cd units && swift test --filter '<Module>Audit'"
setup: none
time_limit: 60                           # seconds per test
---
```

`clear:` is the CLEAR version in `clear/VERSION` when you write the delta. A spec's line moves only with its next
delta.

## How to write clauses

- One observable behaviour per clause, in the `WHEN …, THE <Subject> SHALL …` form, or `THE <Subject> SHALL …` for
  always-true rules.
- Describe what a user or a caller of the contract can observe, never how the code does it.
- Add `Must not` lines for the obvious ways to get it wrong, and `Example` lines with concrete inputs and results,
  including edge cases (empty input, exactly-at-the-limit values, Unicode, names with spaces).
- Check the Examples against each other before Gate 1: an Example must not contradict another clause.
- Record what you couldn't decide under "Open questions" in the delta, and settled ambiguities as `Decided` lines.
- A clause about how something looks or feels, such as a layout, a colour or a message's wording, is a proposal until
  the owner has seen it on a trial build. Say so under "Open questions", and change it as the owner decides; Gate 1
  approves it once it is settled.

## Checks on the built product

- A delta that adds or clarifies clauses has a `Product checks:` line: the clauses you expect to be checked on the
  built product, each as `<spec>#<id>` with why no test here can reach it, such as
  `viewer-window#7.1 (needs app: a second window)`, or `Product checks: none.` A person checks each of them by hand,
  so Gate 1 sees what the change will cost them.
- A clause that only a hand can check often means the contract lacks an entry point the evidence could call. Add one
  where you can: Gate 1 is the cheapest place for it.
- A clause the auditor can only cover on the built product, and that the line doesn't name, shows at Gate 2 as
  unplanned.

## Contracts

- Keep them narrow: every consumer of a changed contract is in the blast radius.
- Make invalid states impossible: enums over strings, typed errors.
- Name the entry point the evidence calls, so the auditor never has to read `src/`.
- No behaviour in a contract: values and signatures only.

## Must not

Treat your own draft as approved, write evidence, or write implementation.

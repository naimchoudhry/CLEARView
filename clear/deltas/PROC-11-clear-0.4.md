---
kind: process
ticket: PROC-11
approved_by: Naim Choudhry 2026-12-09
---
Why: CLEAR 0.4 was published on 9 December 2026, and the owner asked the same day for CLEARView to adopt it. PROC-10
already keys a hand check to its clause and limits how long one is carried. This delta takes the rest of 0.4: the
build a hand check was made on, a measure of hand checks, approvals that name several capacities, one sitting for a
small change, a size at which to split a spec, and what the command must guarantee. It also gives the command a new
version, as PROC-10 changed which hand checks stand.

What this changes:
- `clear/VERSION`: `clear: 0.4`, `command: 0.3.0`. CLEAR 0.4 gives a change that could alter a verdict a new
  command version, and PROC-10 was one: a hand check now stands for longer. The command reads both versions from
  this file, and a report records `clear: 0.4` where it wrote `0.3`. The environment fingerprint holds the file, so
  every report goes stale and is written again.
- Hand checks (`clear/bin/clear`): a new record holds `build`, the app's version and build from the project file,
  such as "1.4.1 (9)". A check stands while fewer than 5 releases have been tagged since it, counted as `v*` tags of
  versions later than its build. PROC-10 counted the `v*` tags made after the check, which counted a tag moved or
  made again for an earlier release, and the release the check was made for. By the new count none of the 5 is used
  yet, where PROC-10 said two were: v1.4 was moved after the checks, to add the README's demo video, and v1.4.1 is
  the build they were made on. `clear/handcheck-baseline.json` gains `build: 1.4.1 (9)`, as the earlier keys hashed
  the whole project file, version numbers and all, so every check recorded under them was made on that build. A
  check that names no build and isn't under the baseline's keys is counted as PROC-10 counted it.
- The measure: `clear status` gives each spec's count of clauses checked by hand, and for the checks that stand, the
  build each was made on, or that it is carried from that build and how many of its 5 releases have passed:
  "release: ready  hand checks 81: 81 made on 1.4.1 (9)". A report's note says the same: "checked by hand by … on
  2026-12-09 in 1.4.1 (9) (needs app)", or ", carried from 1.4.1 (9)". CLEARView shows a note as it is and reads
  nothing from it (evidence#2.3, viewer-window#15.3).
- Approvals: at Tier 2 and 3, `--as spec,product` records one approval in both capacities, with `roles` listing each
  and the file named `gate1-spec+product-<time>.json`. The approvals check and `todo` count each capacity. Several
  capacities at Tier 0 or 1 are refused. `todo` still lists one task for each capacity, so CLEARView's Tasks list
  doesn't change, and CLEARView reads only Gate 2's `gate2-evidence-` files, whose names don't change.
- `--base` (`ids`, `check-pr`, `todo`): one that names no commit is refused before anything runs. Before, `todo
  --base nosuchref` wrote 72 tasks to `clear/todo.json`, and `check-pr --base nosuchref` started the evidence. The
  default, `main`, works as before.
- `clear/rules.md`: CLEAR 0.4; a spec split at about 40 live clauses; a hand check's build and carrying, signing one
  clause at a time, and each hand check as a debt; several capacities in one approval, and one sitting for a small
  change; and a section on what the command guarantees and where it departs.
- The builder's part, in the same change: README's "How it's built" says CLEAR 0.4, and `docs/hand-checks.md` says
  when a hand check lapses and how long one is carried.

Where this departs from CLEAR 0.4:
- One sitting needs "a blast radius that matches the delta's expected set". CLEARView's deltas name no expected set,
  so the units the spec lists stand in for it.
- The command writes more than 0.4's "only clear report and CI's approval step". There is no CI, so `approve` and
  `handcheck` write a person's records, and `todo` and `sign` write for CLEARView's Tasks section (PROC-9).
- There is no `clear selftest`. This delta was tested by comparison instead, as below.
- PROC-10's departure stands: the contract is not in a hand check's key.

Left for the owner to decide:
- `viewer-window` has 119 live clauses, about three times 0.4's 40. Splitting it takes Move deltas, each with its
  Gate 1, and the hand check of every clause that moves would lapse once. The other specs have 17 to 36.
- `clear selftest`.
- `todo` could list one Gate 1 task for both capacities. It is left as it is, so that the Tasks list doesn't change
  here.

Compared on 9 December 2026: the old command (0.2.0) and the new one, on two clones of develop at 6fe3f47 with the
same records. The new one kept the old `clear/VERSION` there, so that only its logic differed.
- `status`: the same lines, apart from the measure. `todo` and `clear/todo.json`, `ids` and `tags`: the same.
- Three tags of later versions: the old command lapsed all 110 hand checks, as it also counted v1.4, moved after the
  checks, and v1.4.1, their own release. The new one kept them. Five: both lapsed them all.
- v1.1's tag made again: the new command counted no release.
- The project file at 1.4.2 (10): all 110 carried from 1.4.1 (9), 0 of 5 releases since.
- A hand check recorded by the new command: `build` "1.4.2 (10)", counted apart from the 80 carried.
- `--as spec,evidence` at Gate 1, `--as nosuch`, and `--as spec,product` for help (Tier 3): refused, nothing
  written. `--as product,spec`: one record, `gate1-spec+product-…`. With CV-14's delta edited so that the earlier
  approvals were stale, that one approval cleared both of the approvals check's lines and both `todo` tasks.
- In this checkout afterwards: `--version` says "clear 0.3.0 (CLEAR 0.4)", every report is stale by its environment
  fingerprint alone, `tags` and `ids` pass, and an unknown `--base` is refused.

---
kind: process
ticket: PROC-10
approved_by: Naim Choudhry 2026-12-09
---
Why: a hand check was keyed to its whole spec: the spec, contract and units fingerprints and the app shell, with the
Xcode project file in it. Any change to any of those lapsed every hand check of the spec, and every release changes
the project file's two version numbers, which lapsed every hand check of every spec. CV-14 (9 December 2026) added
five clauses and 110 hand checks were recorded after it, 81 of them in viewer-window, whose 81 were signed three
times that morning. CLEAR 0.4 (9 December 2026) keys a hand check to its clause. The owner asked for that here, and
chose (9 December 2026) to leave the contract out of the key.

What this changes:
- `clear/bin/clear`: each live clause has its own hand-check key, made from the clause's text, the files tagged
  `clear-implements` with that clause, the files with no such tag in the spec's units and in the app shell, and
  the Xcode project file with `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` blanked. `clear handcheck` files
  its record under that key and lists the tagged files in it. `status`, `report`, `check-pr` and `todo` count a
  hand check only while it stands.
- A hand check stops standing after 5 releases, counted as `v*` tags made after it (CLEAR 0.4's starting value).
- `clear/handcheck-baseline.json` (new): each clause's key at 56d358a, and each spec's key under the earlier
  rule. A hand check recorded under the earlier key stands while its clause's key is still the one in this file.
  So none of the 110 hand checks had to be signed again, and no record was rewritten.
- `clear/rules.md`: the Tests section says when a hand check lapses.

Where this departs from CLEAR 0.4: the reference says a changed contract lapses every hand check in each unit that
depends on it. Here the contract is not in the key. A contract change counts only through the tagged source that
changes with it. A value changed in a contract with no source change lapses nothing, and the 5-release limit is the
only backstop for that.

What it saves, measured on this repository's history before it was built:
- CV-14 (cc006d1 to 56d358a): 77 of the hand-checked clauses would lapse, against 110 under the earlier rule. With
  the contract in the key, as the reference has it, 106 would.
- CV-12: all 116 would lapse either way, because it changed `Support/CLEARView.entitlements`, which has no tag.
- The saving is small because of file size: `ViewerModel.swift` (1,825 lines) is tagged with 78 clauses, and four
  more files carry 18 to 33 each. Splitting them is what makes this rule pay.

Left as they are:
- `clear/VERSION` and the command's version, 0.2.0, so no report goes stale. A later verdict can differ from the
  one the earlier command would give, since a hand check now stands for longer. The owner may want the version
  moved for that reason.
- The records. Earlier hand checks keep their file names and contents.
- Clauses, contracts, evidence, approvals and the fingerprints of reports.

Tested on 9 December 2026:
- Here, before and after: `clear status` gave the same lines, `clear todo` wrote the same list, the same 110 hand
  checks stood (1, 13, 2, 10, 81 and 3 by spec), and `check-pr` passed.
- In a scratch clone, counting the hand checks left standing out of 110:
  - the two version numbers changed: 110. Another project setting changed: 0.
  - a line added to `MarkdownStudioEditor.swift` (5 clauses): 107. To `ViewerModel.swift`: 66.
  - a line added to a contract: 110.
  - a line added to the entitlements: 0. A new untagged file in view-options: 100, with view-options at 0.
  - viewer-window#16.16 reworded: 109. Checked again with `clear handcheck`: 110, under a `clause-` key.
  - three more `v*` tags, making five since the checks: 0.

Not done:
- The real evidence was not run through the changed command. The path from a test's result to a clause's row is
  unchanged; only which hand checks count has changed.
- Two of the five releases are already used: v1.4 and v1.4.1 were tagged after the hand checks of 9 December, so
  all 110 fall due three releases from now.
- `docs/hand-checks.md` still describes the checks release by release. It is the builder's to update.

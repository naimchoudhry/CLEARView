---
kind: add
clauses: { add: ["1.1", "1.2", "1.3", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "4.1", "5.1"] }
ticket: CV-11
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: part of CLEARView 1.2.2, as the owner chose (2026-12-08). The owner proposed (2026-12-08) a read-only view of a
CLEAR project's audit evidence, clause first and code second, for Gate 2, where the person asks of each clause: does
a test really test it? CLEARView shows the clauses but not the tests, and Xcode the tests but not the clauses, so the
person matches clause IDs by hand between the two. This new spec is what the view reads (viewer-window
CV-11-supersede shows it): the clauses, the tests tagged with them, the newest report's results, and whether the
newest Gate 2 approval still matches the evidence fingerprint. It is Tier 2, as viewer-window is: a wrong "current"
would mislead a Gate 2 decision.

Contract: new, `EvidenceContract` (`units/evidence/contract/EvidenceContract.swift`): `EvidenceReading`, with
`index(of:)` and `file(_:in:)`; the values `EvidenceIndex`, `EvidenceRecords`, `EvidenceSpec`, `EvidenceClause`,
`EvidenceTest`, `EvidenceReport`, `EvidenceResult`, `EvidenceOutcome`, `EvidenceApproval`, `EvidenceGate2` and
`EvidenceFile`; the error `EvidenceError`; and the entry point `EvidenceEntryPoint.makeReader()`.

Expected radius: a new unit, `units/evidence/` (contract, src, and tests/audit/evidence/ with its oracles and
fixtures); `units/Package.swift`, for its targets; `app/`, which passes its reader to each window's model;
`CLEARView.xcodeproj` if the app target needs the new library. Its records format is the one `clear/bin/clear` (CLEAR
0.3, command 0.2.0) writes; its fingerprint is that command's `evidence` fingerprint.

Open questions for Gate 1:
- 1.1: tombstones are left out, as they have no tests to show; a clause's statement is its text up to its first
  sub-item, so the list can show its start.
- 1.2: tests are found exactly as `clear/bin/clear` finds them, so the view and `clear tags` agree. That includes a
  test in another spec's folder of the same unit, which cites this spec (1.2's second Example), and leaves out
  `tests/unit/`, which is the builder's and in no gate.
- 1.3: a test's name is its `@Test` string, which in this project already says what the test checks. Its comment is
  the line just above its tag. Almost no test here has one, so the view will rarely show it. Should it be the test
  file's first comment line instead? No: the owner kept the line above the tag (2026-12-08).
- 2.1, 2.2: the sandboxed app can't run git, so it reads git's own files: loose and packed refs and objects, and
  deltas by offset and by name. That's a sizeable piece of the unit. SHA-256 repositories are reported unreadable;
  the reftable ref format isn't read, and shows as "no records branch".
- 2.3, 2.4: "newest" is by the records' own times (`written_at`, `at`). The Gate 2 approval is the spec's newest of
  any ticket, not each delta's, as `clear/bin/clear check-pr` reports them: the view answers "has the evidence
  changed since the last Gate 2?".
- 3.1: the fingerprint copies `clear/bin/clear`'s rule. If CLEAR changes that rule, this clause changes with it.
- 4.1: "uses" is found by names: a whole-word match anywhere in the file, comments included, of a name declared at
  the start of a line in its unit's `oracles` or `fixtures`. Simple and exact, though a name mentioned only in a
  comment links too.
- Not shown, as the proposal didn't ask: whether the report is current. The app can tell whether the evidence
  changed since the report, but not the environment fingerprint, which needs Swift's and Xcode's versions.

Gate 1 again: the approvals of 2026-12-08 11:49 were given before `units/Package.swift` declared `EvidenceContract`,
so their intent fingerprints held no contract ("empty"); with the package wired, and with viewer-window's clause
changes below, both specs' Gate 1 is given again.

Backward check (`findings/CV-11.md`), answered (2026-12-08):
- Flag, untagged (`Records.swift` for 2.2, `EvidenceReader.swift` for 2.3, `ProjectFolder.swift` for 1.2 and 4.1):
  taken. Each file now carries those tags.
- Flag, untagged (`clear-clause:` lines citing two clauses in `FuzzTests.swift` and `TagTests.swift`): not a flag
  here. One clause per line is the rule for `clear-implements:` lines (`clear/bin/clear`'s tags check); a test's
  `clear-clause:` line may cite several, as 1.2 reads them and as across the project.
- Flag, evidence weaker than clause (1.2's order across units): taken. The auditor adds a case whose `units` are
  listed out of path order, expecting path order.
- Flag, evidence weaker than clause (5.1, a `git` on `PATH`): taken, in part. The hand check stands for the running
  app, and the auditor adds what it can check mechanically. The installed app imports none of `posix_spawn`,
  `fork`, `exec` or `NSTask` (`nm -u`, 2026-12-08).
- Flag, no clause (a leading byte-order mark removed): removed. A file's text is given as it is (4.1).
- Flag, no clause (`objects/info/alternates`, `ref:` symbolic refs): removed. The reader looks in the repository's
  own `objects` folder only, and a branch file that doesn't hold a commit's name makes the records unreadable, with
  that reason (2.2).
- Flag, no clause (a clause ID twice, two spec folders of one name): not changed. `clear/bin/clear check-pr`
  reports a clause ID given twice ("appears twice"), so no checked spec has one; for two spec folders of one name,
  the reader keeps the later in path order, as `clear/bin/clear`'s `spec_dirs` does, so the view and the command
  agree (1.1).
- Flag, no clause (record ties and missing fields): not changed. A tie needs some rule: the reader takes the first in
  the branch's name order. `clear report` and `clear approve` write every field, and stamp times to the second, so
  a tie or a missing field means a record written by hand; the reader then shows what the record holds rather than
  failing the index.
- Flag, no clause (the scans' `.build`, `xcuserdata`, `.DS_Store` and link rules for 1.2 and 4.1): covered by 1.2's
  "found as `clear/bin/clear` finds them", whose `audit_test_sources` lists files with `files_under`, the listing
  3.1 states; the reader uses that one listing for 4.1 too, so a fixture inside a `.build` folder is never one.
- Flag, no clause (backtick-quoted names): removed. A function's or declaration's name is read as letters, digits
  and `_` only; a test whose `func` name is in backticks has no function, so the view shows its file from the top
  (viewer-window#15.6).
- Flag, no clause (an object over 256 MiB reads as damaged): accepted as a safety bound: a damaged or hostile pack
  can't make the app inflate without end. No record comes near it.
- Open, tests of one name: the reader lists each test, as 1.2 says. `clear/bin/clear` keys tests by name, so two of
  one name count once there. The project's 1,180 audit test names are all different (2026-12-08).
- Open, a tab-indented clause line: the reader follows 1.1 (spaces only); the command's pattern also takes a tab.
  No spec here indents a clause with a tab. Aligning 1.1 with the command, and its tombstone word boundary, could
  be a later delta, if the owner wants it.
- Open, one unreadable file fails the index: meant. An index that silently left a spec out would mislead at Gate 2;
  the section says why it can't read the evidence (viewer-window#15.1), naming the file.
- Open, a linked worktree in the sandboxed app: the audit tests aren't sandboxed. In the app, a worktree's
  `commondir` is outside the opened folder, which the sandbox may refuse; the records then read as unreadable, and
  the view shows "No report". Not yet tried in the app; noted for the owner.
- Open, why records are missing: not shown, as viewer-window#15.2 and #15.3 don't ask. Proposed to the owner as a
  later ticket.
- Open, a Markdown file in `tests/audit/`: it is evidence; see viewer-window CV-11-supersede, 15.13.

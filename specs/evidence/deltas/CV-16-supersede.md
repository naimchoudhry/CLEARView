---
kind: supersede
clauses: { supersede: ["6.1"], add: ["1.5", "2.5", "6.5", "8.1"] }
ticket: CV-16
tier: 2
emergency: false
visible: false
---
Why: CLEARView 1.5 (11) brings the app to CLEAR 0.5, as the owner's brief asked (2026-12-10): it asks a project's
command what it can do, shows the auditor's observations and how each NOT RUN clause stands on the built product, and
shows a hand check's steps (viewer-window CV-16-supersede). The reader gives what the viewer needs for that:
- 1.5: a disabled test's steps, the rest of its `.disabled("NOT RUN: needs <needs>: <steps>")` string, the form the
  auditor writes a NOT RUN test in (`clear/roles/auditor-evidence.md`), which the sheet of a hand check shows
  (viewer-window#16.19).
- 2.5: a report row's `product_check` (PROC-18): who checked the clause on the built product, whom it waits for, and
  the file of the auditor's observation; none in a report from before PROC-18.
- 6.5, in place of 6.1: the kind `observe` (PROC-16), and the fields the reader doesn't know, in the file, a task or
  an action, left out, as CLEAR 0.5 has a reader do. Otherwise as 6.1.
- 8.1, in a new Requirement 8: what `clear/bin/clear capabilities` printed, read as format 1: the subcommands it
  lists; nothing, when it didn't succeed, as for a command from before CLEAR 0.5; or why it can't be read.

The spec's front matter moves to `clear: 0.5`, and its preamble's "CLEAR 0.3's command" to 0.5's: 0.5's command finds
the tests (1.2), works out the evidence fingerprint (3.1) and writes the list's inputs (6.2) as 0.3's did (checked on
2026-12-10: 3.1 gives the command's evidence fingerprint for evidence, viewer-window and help).

Contract: `EvidenceTest.steps` (1.5); `EvidenceResult.productCheck`, with `EvidenceProductCheck` and
`EvidenceChecker` (2.5); `EvidenceTaskKind.observe` (6.5); `EvidenceCapabilities`, and
`EvidenceReading.capabilities(status:output:)` (8.1). The new initialiser parameters default to nil, so that existing
callers build as they are; a switch over `EvidenceTaskKind` needs the new case, and a type that conforms to
`EvidenceReading` the new function.

Expected radius: the evidence unit's reader (the tests' steps, the report rows, the task list and the capabilities);
its contract; the auditor's tests for 1.5, 2.5, 6.5 and 8.1, with 6.1's moving to 6.5; and viewer-window, which reads
them (its CV-16 delta), with the fake readers of its evidence, which gain `capabilities(status:output:)`.

Product checks: none.

Backward check (`findings/CV-16.md`), answered (2026-12-10): no flags.
- Open, 8.1's `format` read as a number: it is the number 1 when JSON's number reads as 1, as `clear/todo.json`'s has
  been since 1.4 (6.5, before it 6.1); `1.0000000000000000001` is past what a JSON reader keeps apart from 1 (RFC
  8259, section 6). No change.
- Open, `.disabled(` in a test's name: the steps are found where `isDisabled` finds the test disabled (1.3), and a
  name holding that text would mislead both; no test's name does, and a later change can make both skip the name. No
  change, a call the owner may veto.
- Open, a backslash before a line break: Swift ends a one-line string literal there with an error, so a test that
  builds has none; the reader then gives no steps. No change.

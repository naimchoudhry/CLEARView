---
kind: supersede
clauses: { supersede: ["4.2"], add: ["4.4"] }
ticket: CV-6
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.1.2 (viewer-window CV-6-add) is a release, so Version History lists it first. 4.2's Examples
named 1.1 as the newest release. 4.4 is 4.2 with Examples for 1.1.2; the rule itself is unchanged. The front
matter moves to `clear: 0.3` (PROC-2).

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.4 instead of 4.2.

Expected radius: help's Version History text, and the Guide's lines on the sidebar's shortcut menu, which now name
Show in Finder.

Open questions for Gate 1:
- 4.4 names the newest release in its Examples, as 4.2 did, so each release supersedes it again. Examples that
  name only earlier releases would stay true from one release to the next.

Backward check (`findings/CV-6.md`), answered (2026-12-07):
- Flag, tombstone (the contract's doc comment cited 4.2): it cites 4.4 now.
- Flag, evidence weaker than clause (nothing holds the release's text or the Guide's line): accepted. The release
  notes and the Guide's wording are content, as for 1.1; 4.4 fixes the page's layout and order.
- Flag, no clause (the Guide and the release describe Show in Finder): noted only; viewer-window#5.13 is the clause.
- Open, help's 13 hand checks: they are stale for two reasons, the version and the help unit's own change (the
  Version History and the Guide), since any change to a spec's unit stales its hand checks.

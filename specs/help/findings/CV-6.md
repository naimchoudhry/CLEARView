# Findings: CV-6 · 2026-12-07
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `help` (CV-6 supersedes 4.2 with 4.4). Read: the spec, `deltas/CV-6-supersede.md`, the viewer-window delta and 5.13 (for the Guide and Version History text about Show in Finder), `units/help/src/{GuideContent,HelpUnit,VersionHistory}.swift`, `units/help/contract/HelpContract.swift`, `units/help/tests/audit/help/VersionHistoryTests.swift`, `app/AppServices.swift` (the help tags), and the user docs in the diff. Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `specs/help/requirements.md` | `clear: 1.3` becomes `0.3`; 4.2 becomes a tombstone line; 4.4 added, equal to 4.2's rule with Examples for 1.1.2 | the delta (PROC-2) |
| `units/help/src/VersionHistory.swift:32-35` | A new first release, "## 1.1.2 — December 2026", with one bullet on Show in Finder; 1.1 and 1.0 follow | help#4.4 |
| `units/help/src/VersionHistory.swift:1-3`, `HelpUnit.swift:1-9` | Tags change from help#4.2 to help#4.4 (4.3 kept) | help#4.4 |
| `units/help/src/GuideContent.swift:103` | Guide line (Moving around the files): Control-click a file or folder and choose Show in Finder to see it in Finder, selected in the folder that holds it | viewer-window#5.13 (guide prose is content, help#2.5; the delta's radius names it) |
| `app/AppServices.swift` (tags) | `help#4.2` tag replaced by `help#4.4`; the page is still built from the bundle's version | help#4.4, #4.3 |
| `units/help/tests/audit/help/VersionHistoryTests.swift` | Tests retitled and retagged 4.4; the start and heading tests now expect 1.1.2 first, then 1.1, 1.0 | help#4.4 |
| `README.md` | "What's new 1.1.2" entry and a Files-sidebar bullet on Show in Finder | viewer-window#5.13, the delta's `visible: true` |
| `docs/hand-checks.md` | 13 help checks still counted among the 76 | help hand-checks (version change makes them stale) |
| `CLEARView.xcodeproj/project.pbxproj` | Version 1.1.2 (3): the number help#4.3 reads, and the "1.1.2 (3)" of 4.4's Examples | none that sets the number (viewer-window findings, FLAG 2) |

## Flags
- FLAG (tombstone) `units/help/contract/HelpContract.swift:117`: the doc comment on `versionHistoryMarkdown(currentVersion:)` still cites "(help#4.2)", which is superseded. The change updated the tags in `HelpUnit.swift`, `VersionHistory.swift` and `app/AppServices.swift` and the tests, but not this comment. Suggest: cite help#4.4. (The delta says "Contract: unchanged"; a comment edit would not change the contract's meaning.)
- FLAG (evidence weaker than clause) `units/help/tests/audit/help/VersionHistoryTests.swift` (`versionHeadingsWellFormedAndOrdered`, `versionReleasesHaveContent`, `versionLayoutProperty`): 4.4 says "each listing what the release brought" and each release is "## <version> — <Month Year>", newest first. The first two checks pass for any non-empty body, so the 1.1.2 section's text about Show in Finder (and the Guide line at `GuideContent.swift:103`) is held by no test; that is as for earlier releases, but it means the delta's "Guide names Show in Finder" and the release's own text are unprotected. The Example "1.1.2 (3)" prefix and the first three headings are held exactly. Suggest: accept (prose is content, spec line 17) or add an Example that fixes the release's bullet.
- FLAG (no clause) `units/help/src/GuideContent.swift:103` and `VersionHistory.swift:34`: these say what the app does ("Control-click a file or folder and choose Show in Finder ... selected in the folder that holds it"). They match viewer-window#5.13 (menu, file or folder, selected in the holding folder), so the behaviour has a clause, but help's own spec has no clause on the Guide's wording by design. Noted only; no action suggested.

No FLAG (untagged): `HelpUnit.swift` and `VersionHistory.swift` carry one-clause tag lines for help#4.3 and #4.4; `GuideContent.swift`'s tags (2.3, 2.5, 2.6, 2.7) are unchanged and apply. The test file's tag lines each hold one clause, and its header comment cites #4.1, #4.3, #4.4.
No FLAG (outside radius): the help files changed are the Version History text and the Guide line, as the delta's radius says.
Tombstone beyond the flag: no help test cites 4.2; the only remaining "4.2" in help's tests, tags and sandbox is the one comment above (the other `4.2` hit, `markdown-view#4.2` in help's spec at line 105, is a different clause).

## Open
- 4.4: the delta's own question stands. 4.4's Examples name the newest release ("1.1.2 (3)", "1.1.2 first"), so every release supersedes it again; Examples naming only earlier releases would last. Not re-judged here.
- 4.4: the Example "`versionHistoryMarkdown(currentVersion: "1.1.2 (3)")` starts with ..." and the tests hard-code 1.1.2 as newest, while the spec's rule ("newest first") would hold for any release added later. When 1.1.3 comes, tests and Examples both go stale together; the rule itself would not break.
- 4.4: the 1.1.2 release bullet's wording ("Show in Finder:") follows the 1.1 entries' style; the clause fixes the heading layout only, so the wording is content.
- Hand checks: `docs/hand-checks.md` lists 13 help checks under the 1.1.2 title, though the change did not alter any help clause that needs the app; the version change alone makes them stale (the doc says so). Confirm this reading.

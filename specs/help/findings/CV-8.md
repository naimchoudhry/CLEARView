# Findings: CV-8 · 2026-12-08
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `help` (delta `CV-8-supersede.md`: 4.5 superseded by 4.6). Read: the spec, both CV-8 deltas, `CHANGE.diff`, `units/help/src/{GuideContent,HelpUnit,VersionHistory}.swift`, `units/help/contract/HelpContract.swift`, `units/help/tests/audit/help/VersionHistoryTests.swift`, `app/AppServices.swift` (the help tags). Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `specs/help/requirements.md:156-165` | 4.5 becomes a tombstone; 4.6 is 4.5 with Examples for 1.2.1 (5) | the delta |
| `units/help/src/VersionHistory.swift:32-34` | a new first release "## 1.2.1 — December 2026", one bullet (Edit in Markdown Studio / Edit All Files from the sidebar); 1.2 and earlier follow | help#4.6 |
| `VersionHistory.swift:1-3`, `HelpUnit.swift:9`, `app/AppServices.swift:4` | tags move from help#4.5 to help#4.6 (4.3 kept) | help#4.6 |
| `units/help/contract/HelpContract.swift:117` | doc comment cites help#4.6 | help#4.6 |
| `units/help/src/GuideContent.swift:43` | Welcome: the edit sentence adds "or from its shortcut menu in the sidebar" | viewer-window#8.5 (prose is content, help#2.5) |
| `GuideContent.swift:104` | Sidebar section: new bullet naming the two menu items | viewer-window#8.5-8.7 (prose is content) |
| `GuideContent.swift:307-314` | Editing section: a sidebar list (file, folder, own files only, sidebar order, folder of folders offers nothing), a sentence on Markdown Studio's Open Documents In setting, and the button/menu hidden-while-not-installed line | viewer-window#8.5-8.7 (prose is content) |
| `units/help/tests/audit/help/VersionHistoryTests.swift` | retagged 4.6; start and heading tests expect 1.2.1 (5) and 1.2.1, 1.2, 1.1.2, 1.1, 1.0 | help#4.6 |
| `CLEARView.xcodeproj/project.pbxproj`, `README.md`, `docs/hand-checks.md` | version 1.2.1 (5), What's new, hand checks | the delta (radius names the project file) and `visible: true` |

## Flags
- FLAG (no clause) `units/help/src/GuideContent.swift:43,104,307-314`: new Guide lines about the sidebar's shortcut menu and editing. help#2.5 fixes sections (ids, titles, symbols), not their lines, so none has a help clause; the behaviours they describe have clauses in viewer-window (8.5-8.7). The delta's radius names these lines. As in CV-6 and CV-7, prose is content; no action beyond confirming that.
- FLAG (evidence weaker than clause) `VersionHistoryTests.swift:19-24,28-35,50-68` and `GuideContent.swift:43,104,307-314`: the 1.2.1 bullet and the new Guide text are held by no test: replacing the bullet with any single non-blank line, or deleting the Guide lines, passes every test. 4.6 asks only for "each listing what the release brought". Same as CV-6 and CV-7; suggest accept, or an Example that fixes the 1.2.1 bullet.
No FLAG (untagged): `HelpUnit.swift`, `VersionHistory.swift` and `app/AppServices.swift` carry one-clause tag lines (4.3 and 4.6); `GuideContent.swift`'s tags (2.3, 2.5, 2.6, 2.7) are unchanged and apply; the test file's tag lines each name one clause.
No FLAG (tombstone): no tag, test or contract comment under `app/` or `units/help/` cites help#4.5 any more.
No FLAG (outside radius): help files changed are Version History, the Guide's lines and tags, as the delta lists.

## Open
- 4.6 names the newest release in its Examples, so each release supersedes it again (the delta's own question; not re-judged).
- The Guide's sentence "Markdown Studio puts each file it opens in a new tab or a new window, as its File ▸ Open Documents In setting says" (`GuideContent.swift:311`) states Markdown Studio's behaviour, which viewer-window#8.7's Example mentions but no help clause holds; it goes stale if Markdown Studio changes.
- The Guide's "A folder whose files are all in its subfolders doesn't offer it" and the 1.2.1 bullet state 8.5's must-not as user documentation before Gate 1 has settled the delta's open question about dimmed versus left out.
- Hand checks: `docs/hand-checks.md:3-5` counts 13 help checks; this change sets the version, which makes all stale. Confirm.

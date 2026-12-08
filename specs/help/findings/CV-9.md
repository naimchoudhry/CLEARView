# Findings: CV-9 · 2026-12-08
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `help` (delta `CV-9-supersede.md`: 4.6 superseded by 4.7). Read: the spec, both CV-9 deltas, `CHANGE.diff`, `units/help/src/{GuideContent,HelpUnit,VersionHistory}.swift`, `units/help/contract/HelpContract.swift`, `units/help/tests/audit/help/VersionHistoryTests.swift`, `app/AppServices.swift` (the tag). Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `specs/help/requirements.md` | 4.6 becomes a tombstone; 4.7 is 4.6 with Examples for 1.2.2 (6) | the delta |
| `units/help/src/VersionHistory.swift:32-34` | new first release "## 1.2.2 — December 2026", one bullet (move tabs, a menu for each tab); 1.2.1 and earlier follow | help#4.7 |
| `VersionHistory.swift:3`, `HelpUnit.swift:9`, `app/AppServices.swift:4` | tags move from help#4.6 to help#4.7 (4.3 kept) | help#4.7 |
| `units/help/contract/HelpContract.swift:117` | doc comment cites help#4.7 | help#4.7 |
| `units/help/src/GuideContent.swift:152-155` | Tabs section: new "Putting tabs in order" (drag a tab; the others move aside; it doesn't become current; it stays in its window's bar; Move Tab to New Window gives it a window) | viewer-window#10.12 (prose is content, help#2.5) |
| `GuideContent.swift:159-168` | Tabs section: new "A tab's shortcut menu" (the three items, the new window opens the same folder or file, page from the top, find bar hidden, dimmed with one tab) | viewer-window#10.13, #10.14 (prose is content) |
| `GuideContent.swift:183` | Windows section: new bullet on Move Tab to New Window | viewer-window#10.14 (prose is content) |
| `units/help/tests/audit/help/VersionHistoryTests.swift` | retagged 4.7; start and heading tests expect 1.2.2 (6) and 1.2.2, 1.2.1, 1.2, 1.1.2, 1.1, 1.0 | help#4.7 |
| `CLEARView.xcodeproj/project.pbxproj`, `README.md`, `docs/hand-checks.md` | version 1.2.2 (6), What's new, hand checks | the delta (radius names the project file) and `visible: true` |

## Flags
- FLAG (no clause) `units/help/src/GuideContent.swift:152-155,159-168,183`: new Guide lines on dragging tabs, the tab menu and Move Tab to New Window. help#2.5 fixes sections (ids, titles, symbols), not their lines, so none has a help clause; the behaviours they describe have clauses in viewer-window (10.12-10.14). The delta's radius names "the Guide's lines on tabs". As in CV-6 to CV-8, prose is content; no action beyond confirming that.
- FLAG (evidence weaker than clause) `VersionHistoryTests.swift:19-35,54-68` and `GuideContent.swift:152-168,183`: the 1.2.2 bullet and the new Guide text are held by no test: replacing the bullet with any single non-blank line, or deleting the Guide lines, passes every test. 4.7 asks only for "each listing what the release brought". Same as CV-6 to CV-8; suggest accept, or an Example that fixes the 1.2.2 bullet.
No FLAG (untagged): `HelpUnit.swift`, `VersionHistory.swift` and `app/AppServices.swift` carry one-clause tag lines (4.3 and 4.7); `GuideContent.swift`'s tags are unchanged and apply; the test file's tag lines each name one clause.
No FLAG (tombstone): no tag, test or contract comment under `app/` or `units/help/` cites help#4.6 any more.
No FLAG (outside radius): help files changed are Version History, the Guide's lines and tags, as the delta lists (one Guide line is in the Windows section; see Open).

## Open
- The Guide's Windows bullet (`GuideContent.swift:183`) is outside "the Guide's lines on tabs" if read strictly; it is a one-line pointer to the Tabs section. Accept as inside the radius?
- The Guide says Move Tab to New Window's page shows "from the top, with its find bar hidden", which viewer-window 10.14 holds only in its `Decided` note, not its SHALL text (see the viewer-window findings).

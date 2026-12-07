# Findings: CV-7 · 2026-12-07
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `help` (delta `CV-7-supersede.md`: 4.4 superseded by 4.5). Read: the spec, the three CV-7 deltas, `CHANGE.diff`, `units/help/src/{GuideContent,HelpUnit,VersionHistory}.swift`, `units/help/contract/HelpContract.swift`, `units/help/tests/audit/help/VersionHistoryTests.swift`, `app/AppServices.swift` (the help tags), and the user docs in the diff. Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `specs/help/requirements.md:156-165` | 4.4 becomes a tombstone; 4.5 is 4.4 with Examples for 1.2 (4) | the delta |
| `units/help/src/VersionHistory.swift:32-35` | A new first release, "## 1.2 — December 2026", with two bullets (front matter panel; folder page summaries pass over front matter); 1.1.2, 1.1, 1.0 follow | help#4.5 |
| `units/help/src/VersionHistory.swift:1-3`, `HelpUnit.swift:1-9`, `app/AppServices.swift:1-5` | tags move from help#4.4 to help#4.5 (4.3 kept) | help#4.5 |
| `units/help/contract/HelpContract.swift:117` | doc comment cites help#4.5 | help#4.5 |
| `units/help/src/GuideContent.swift:234` | "What's searched": each name and value in front matter is a line of its own for the find bar | markdown-view#6.2 (guide prose is content, help#2.5) |
| `units/help/src/GuideContent.swift:362` | CLEAR Projects: the front matter of each spec and delta shows as a panel of fields | markdown-view#1.11 (prose is content) |
| `units/help/src/GuideContent.swift:431` | Limitations: a project search for `kind: add` finds the line, the find bar does not | viewer-window#12.6, markdown-view#6.2 (prose is content) |
| `units/help/src/GuideContent.swift:476-489` | A new "Front matter" heading in the Syntax Overview section, with an example in a `~~~markdown` fence | markdown-view#1.11 (prose is content) |
| `units/help/tests/audit/help/VersionHistoryTests.swift` | Retagged 4.5; the start and heading tests now expect 1.2 (4) and 1.2, 1.1.2, 1.1, 1.0 | help#4.5 |
| `CLEARView.xcodeproj/project.pbxproj:210,220,239,249` | version 1.2, build 4: the number help#4.3 reads and 4.5's Example "1.2 (4)" | none (see Flags) |
| `README.md`, `docs/hand-checks.md:1-10,563-595` | "What's new 1.2" and front matter entries; hand-checks retitled 1.2 and the approval steps name CV-7 | the delta's `visible: true` |

## Flags
- FLAG (no clause) `CLEARView.xcodeproj/project.pbxproj:210,220,239,249`: version and build become 1.2 (4). help#4.3 only says how the running version is read, and 4.5's Example hard-codes "1.2 (4)", so the evidence (`VersionHistoryTests.swift:19-24`) holds the project file and the clause together, though no clause sets the number. The delta's radius (Version History text and Guide lines) does not name the project file. Flagged in CV-6 too. Suggest: add the project file to the radius, or a clause that fixes the shipped version.
- FLAG (outside radius) `README.md:26-29,119-123,211,257` and `docs/hand-checks.md:1-10,563-595`: the delta's "Expected radius" lists only "help's Version History text, and the Guide's lines on how a document is shown". The README and hand-checks edits are covered by `visible: true` (user docs change in the same change) and by the markdown-view delta's radius, which names the README. `docs/hand-checks.md` is named by neither. Suggest: name it in a delta's radius.
- FLAG (evidence weaker than clause) `units/help/tests/audit/help/VersionHistoryTests.swift:50-68` (`versionReleasesHaveContent`) and `:28-35` (`versionReleaseHeadings`): the 1.2 section's two bullets, and the Guide's new text (`GuideContent.swift:234,362,431,476-489`) are held by no test: replacing both bullets with a single non-blank line, or deleting the Guide's front matter text, passes every test. 4.5 asks for "each listing what the release brought", which the first check accepts for any non-blank body. As in CV-6, prose is content. Suggest: accept, or add an Example that fixes 1.2's bullets.
- FLAG (no clause) `units/help/src/GuideContent.swift:476-489`: a new "Front matter" subsection of the Syntax Overview, and three one-line statements (`:234,:362,:431`) about front matter and search. help#2.5 fixes the sections (ids, titles, symbols), not their lines, so none of these has a help clause; the behaviours they describe have clauses in markdown-view (1.11, 6.2) and viewer-window (12.6). Noted as in CV-6; no action suggested beyond confirming prose is content.

No FLAG (untagged): `HelpUnit.swift`, `VersionHistory.swift` and `app/AppServices.swift` carry one-clause tag lines for help#4.3 and #4.5; `GuideContent.swift`'s tags (2.3, 2.5, 2.6, 2.7) are unchanged and apply; the test file's tag lines and its header comment each name one clause (4.1, 4.3, 4.5).
No FLAG (tombstone): no tag, test or comment under `app/` or `units/help/` cites help#4.4 any more (the other "4.4" hits are view-options' own clause); the contract comment at `HelpContract.swift:117` was updated, which CV-6's finding had asked for.
The Guide's front matter example is inside a `~~~markdown` fence, so the Guide window shows it as source rather than as a panel: consistent with 2.3 and 1.11.

## Open
- 4.5: the delta's own question stands. 4.5's Examples name the newest release ("1.2 (4)", "1.2 first"), so each release supersedes it again; Examples naming only earlier releases would last. Not re-judged.
- 4.5: the 1.2 bullets' wording ("Front matter:", "Folder pages:") follows earlier entries; the clause fixes the heading layout only, so the wording is content. The "Folder pages" bullet says a summary passes over front matter "exactly as the file's page does", while viewer-window#14.6's rule covers front matter only in that clause's text; whether that sentence over-claims (the summary's other block rules are not the page's) is for the people.
- Hand checks: `docs/hand-checks.md:3-5` still counts 13 help checks, none changed by 4.5; the version change alone makes them stale. Confirm this reading, as in CV-6.
- The Guide line at `GuideContent.swift:431` says a search for `kind: add` finds the project search's line and not the page's. That is the markdown-view delta's open question, restated as user documentation before the people have answered it at Gate 1. If they choose otherwise, the Guide line and the 1.2 text change.

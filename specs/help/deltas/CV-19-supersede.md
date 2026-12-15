---
kind: supersede
clauses: { supersede: ["4.13"], add: ["2.10", "4.14"] }
ticket: CV-19
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: File ▸ Open Worktree (viewer-window CV-19-supersede) is a new way to open a folder, so the Guide says so, and
it comes in a new release, which Version History lists first. 2.10: the Guide's Windows section says what File ▸
Open Worktree lists and does, and that a worktree that isn't a CLEAR project lists its main checkout's Evidence and
Tasks, for reading (viewer-window#18.6, #18.8). 4.14 is 4.13 with Examples for the new release, the rule unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.14 instead of 4.13, as will the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: the Guide's Windows section (`GuideContent.swift`); Version History's text, with an entry for the
release (`VersionHistory.swift`); the tags in `HelpUnit.swift` and `app/AppServices.swift`; and the auditor's tests
for 2.10 and 4.14, which follow those of 4.13. Open Worktree has no keyboard shortcut, so the Keyboard Shortcuts
section (2.6) doesn't change.

Product checks: none.

Version: 4.14's Examples read CLEARView 1.5.2 (13), which the owner chose on 2026-12-15 over 1.6 (viewer-window
CV-19-supersede).

Open questions for Gate 1:
- As in CV-15 to CV-18, the new tags lapse the checks of every clause tagged in the files that hold them
  (`HelpUnit.swift`, `VersionHistory.swift`, `GuideContent.swift` and `app/AppServices.swift`), across help,
  view-options and viewer-window.

Backward check (`findings/CV-19.md`), answered (2026-12-15): the three FLAGs. `GuideContent.swift` now carries
the 2.10 tag. The two tests weaker than 2.10 were reworked by the auditor: each now needs its words in the list
item that tells of the worktrees, not anywhere in the Windows section. Open, the Guide's bullet also telling of
the sidebar's branch line and the subtitle: kept, as it is true of viewer-window#18.5 and #6.4 and 2.10 sets
what the section says at least. Open, the 1.5.2 entry's wording: by the owner's reading, as for earlier entries.

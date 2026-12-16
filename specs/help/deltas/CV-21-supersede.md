---
kind: supersede
clauses: { supersede: ["4.14"], add: ["4.15"] }
ticket: CV-21
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: 1.5.3 (14) is a new release (markdown-view CV-21-add), which Version History lists first. 4.15 is 4.14 with
Examples for the new release, the rule unchanged.

Contract: the doc comment of `versionHistoryMarkdown(currentVersion:)` cites 4.15 instead of 4.14, as do the
`clear-implements` tags of the help unit and of `app/AppServices.swift`, which builds the page.

Expected radius: Version History's text, with an entry for the release (`VersionHistory.swift`); the tags in
`HelpUnit.swift` and `app/AppServices.swift`; and the auditor's tests for 4.15, which follow those of 4.14.

Product checks: none.

Version: CLEARView 1.5.3 (14) (markdown-view CV-21-add).

Open questions for Gate 1:
- As in CV-15 to CV-19, the new tags lapse the checks of every clause tagged in the files that hold them
  (`HelpUnit.swift`, `VersionHistory.swift` and `app/AppServices.swift`), across help, view-options and viewer-window.
- A clarify would have left `HelpUnit.swift` and `app/AppServices.swift` alone, but `clear/ids` fails a live clause
  whose text changed whatever its delta, though its message says that a clarify is enough. That fault in
  `clear/bin/clear` needs a process delta of its own; until then each release supersedes this clause.
- `draft/CV-20` supersedes 4.14 by a 4.15 of its own, with 1.5.3 (14) as a placeholder. It takes the next free ID and
  the next version when it is drafted again.

Backward check (`findings/CV-21.md`), answered (2026-12-16): no flags. Open, the 1.5.3 entry's wording: by the
owner's reading, as for earlier entries. Open, the lapsed checks and `clear/ids`: the questions above. Open, the
version in `project.pbxproj`: release housekeeping, named in markdown-view CV-21-add's radius.

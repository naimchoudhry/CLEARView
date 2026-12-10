---
kind: add
clauses: { add: ["12.13"] }
ticket: CV-15
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.4.2 (10), a fix, as the owner chose (2026-12-09). Markdown Studio's MS-3 stops a regular-expression
search that runs for 5 seconds and says so, and the owner asked (2026-12-09) for a draft porting it to the project
search (project-files CV-15-add). Today a search stuck in a runaway match never ends: the results of the search before
it stay, with no word of what happened, and the search holds a processor until the app quits. 12.13: when the searcher
stops a search for running too long (project-files#8.10), the sidebar says "Search took too long" in red in place of
the summary, as it says "Invalid regular expression" for an invalid one (12.5), in the words of Markdown Studio's find
bar (its find-replace#4.7). A newer search's results still win (12.4). The spec's front matter moves to `clear: 0.4`
(PROC-11).

Contract: no change. The model's `projectSearchError` already carries the text that 12.5 shows.

Expected radius: viewer-window (the model's project search, `ViewerModel+ProjectSearch.swift`, which shows the new
error; the auditor's tests for 12.13, with the fake searcher in the evidence fixtures able to throw `.tooSlow`);
project-files (8.10 and 8.11, project-files CV-15-add); help (Version History's 1.4.2 entry and the Guide's Find in
Project section, help CV-15-supersede); README (What's new, and How it's built, which says how the project search
runs); the app's version; and `docs/hand-checks.md`, for 12.13's hand check.

Hand checks: by PROC-10's key, a change to `ViewerModel+ProjectSearch.swift` lapses the hand checks of the clauses it
is tagged with, 10.4, 12.2, 12.3, 12.5 and 15.6, and help's new tag in `app/AppServices.swift` lapses those of 5.8,
5.13, 11.2, 15.1, 15.9, 15.16 and 16.8 (help CV-15-supersede). With 12.13's own, 13 of viewer-window's are to be
made, and 11 of help's and view-options', 24 in all.

Backward check (`findings/CV-15.md`), answered (2026-12-09): no FLAG.
- Open, "in red", drawn by `ViewerSidebar.swift`, which isn't tagged 12.13: 12.5's tag is enough. The sidebar shows
  any `projectSearchError` in red in place of the summary, as 12.5 asks; 12.13 gives it a new message, set in the
  model, which is tagged 12.13. A change to the sidebar lapses 12.5's hand check, which looks at that red line; a
  12.13 tag there would lapse 11 more hand checks with no change in behaviour.
- Open, no "No matches" line with the error: 12.13's hand check in `docs/hand-checks.md` now says to look for it.

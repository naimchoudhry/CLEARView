---
kind: add
clauses: { add: ["1.12"] }
ticket: CV-27
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner found, trying 1.5.5 (16) (2026-12-23), that `clear/bin/clear`, which CV-27 lists and shows coloured
as Python (viewer-window#5.17), took a while to show, the previous file staying on screen in the meantime. A late
fault, so a clause: 1.12 covers the page with an empty pane, a spinner and "Loading <name>…" when another document
hasn't shown within 0.2 seconds. viewer-window's CV-27 delta answered H8 (a very large file) without trying one;
this answers it.

Contract: `MarkdownViewConfiguration` gains `loadingDelay` (0.2 seconds by default) and `onLoading`, which hears the
loading text and then nil (1.12); nothing else changes.

Expected radius: `units/markdown-view/src/MarkdownPage.swift` (the cover and its timing) and
`MarkdownPageView.swift` (the view shows the page's cover with its web view); the auditor's tests for 1.12; the
Guide and Version History's 1.5.5 entry.

Product checks: markdown-view#1.12 eye (needs app: the empty page, spinner and "Loading clear…" on choosing `clear/bin/clear`, and none on a quick file)

Hazards:
- H1: 1.12: each page has its own cover, so two tabs or windows each cover and uncover their own.
- H2: doesn't apply, the page doesn't depend on the folder being a CLEAR project or a git repository.
- H3: doesn't apply, no menu item or shortcut changes.
- H4: doesn't apply, the cover is a native view over the page, not page text.
- H5: 1.12: the cover takes no focus and no clicks of its own, so a search's focus and the find bar stay as they were.
- H6: doesn't apply, nothing runs `clear/bin/clear`.
- H7: 1.12: a file that changes while shown is the same document again (1.9), which isn't covered, so the reader keeps their place.
- H8: 1.12 is this hazard: a very large file, such as `clear/bin/clear`.
- H9: 1.12: documents asked for one after another show in order (6.11); the cover stays until the last of them has shown, its text naming each in turn.
- H10: 1.12: the cover is AppKit's own text and progress indicator, which VoiceOver reads; at the largest zoom the page is covered as at any other.

Version: CLEARView 1.5.5 (16), as the owner chose (2026-12-23), in CV-27.

Open questions for Gate 1:
- The cover is drawn by the app over the page, so it shows even while the page is busy colouring; quick documents
  never show it.
- The first document a page shows is covered too, after the same delay.

Changed after the auditor's round (2026-12-23): 1.12 names the page's first document in its WHEN, as its Example
did, and says the cover stays until the last document asked for has shown, with an Example, as H9 said.

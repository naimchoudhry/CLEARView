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

Answers to the backward check (`findings/CV-27.md`, 2026-12-23):

- FLAG (no clause), clicks reaching the hidden page: the code was wrong; the cover now takes the clicks and scrolls
  over it, and 1.12's Must not says so. The page's own tests can't see the cover, so the hand check does.
- FLAG (evidence weaker than clause), twice: the auditor adds a check that a slowed document is covered while `show`
  is still running, at least the delay after it was asked for, and the Example of a document asked for again
  (b, c, b). That the cover is drawn is checked by hand (Product checks line).
- Open, the cover coming down early when a document is asked for again: fixed; the cover stays until the last
  request has shown, counted by request, not by document, with an Example in 1.12.
- Open, the delay counted from when rendering starts: fixed; it counts from when the document was asked for, as
  1.12 now says.
- Open, "Loading <digits>.md…" on Help pages: the Guide and Version History are short and show within the delay,
  so they are never covered; their made-up paths stay as they are.
- Open, the 100 ms wait for drawing: in a window, WebKit draws within a frame or two, well under it; the limit is
  for a page outside a window, which draws nothing. The hand check looks for the old page flashing back.


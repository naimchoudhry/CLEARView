---
kind: fix
clauses: { fix: ["1.12"] }
ticket: CV-29
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner found on 1.5.5 (16) (2026-12-23) that opening `clear/bin/clear` from the sidebar leaves the previous
page on screen for over two seconds, with no cover, which 1.12 rules out ("show the previous document once the delay
has passed"). A sample of the app showed its main thread idle throughout: the page's script takes the document and
returns well within the 0.2-second delay, and the page stops the cover's timer then. WebKit spends the next two
seconds drawing the page, whose code block carries thousands of syntax-colouring highlights, and shows the previous
page meanwhile. The owner chose to fix it as CV-29 in 1.5.6 (17) (2026-12-23).

Missed: 1.12's tests time the cover against the page's script, with documents that WebKit draws at once; no test or
check had a document that takes longer to draw than to take in. The check of such a document is the person's, in the
app: `clear/bin/clear` asked for after `clear/VERSION`.

Departure, input for CLEAR 0.9: a Fix delta's evidence is a test that fails on the old code, and this one has none
that runs here. The auditor's test of a document slow to draw (a large Python block, timed by animation frames) never
judged anything on this runner: a window the test process puts on screen is drawn, but AppKit never reports it as
visible to that process, with or without Stage Manager, so WebKit gives the page no animation frames. The owner chose
(2026-12-23) to make the person's hand check of 1.12 the evidence, with the auditor's test NOT RUN (needs app).

Contract: none changes.

Expected radius: `units/markdown-view/src/MarkdownPage.swift` (the cover's timer runs until the page has drawn the
document, not only until its script has taken it); the auditor's tests for 1.12; Version History's 1.5.6 entry, the
README's What's new, `docs/hand-checks.md`, and the version in the project file.

Product checks: markdown-view#1.12 eye (needs app: clear/bin/clear opened after a short file)

Hazards:
- H1: 1.12: each page has its own cover and timer, so another tab or window is unaffected.
- H2: doesn't apply, the cover is the same in any folder.
- H3: 1.12: a page that draws within the delay is still never covered; a web view outside a window, which draws
  nothing, is still uncovered after a moment.
- H4: doesn't apply, the cover's text is as before.
- H5: doesn't apply, focus is as before.
- H6: 1.12: `clear/bin/clear` is the file that shows it, read as text and never run.
- H7: doesn't apply, the file is read as before.
- H8: 1.12: the time to draw grows with the document and the window's size; the cover stays up for as long as it
  takes.
- H9: 1.12: with documents asked for one after another, the cover stays until the last has been drawn, as before.
- H10: 1.12: VoiceOver reads the cover's text while it is up, as before.

Version: CLEARView 1.5.6 (17), as the owner chose (2026-12-23).

Open questions for Gate 1:
- None; the departure above is the owner's choice.

---
kind: add
clauses: { add: ["1.1", "1.2", "1.3", "1.4", "1.5", "2.1", "2.2", "2.3", "2.4", "2.5", "2.6", "3.1", "3.2", "3.3", "3.4", "3.5", "4.1", "4.2", "4.3", "4.4", "4.5"] }
ticket: CV-5
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.1. The owner asked (2026-12-05) for zoom buttons on the top bar as in Markdown Studio, pinch to
zoom, and Dark Mode buttons as in Markdown Studio. This new spec takes Markdown Studio's view-options clauses,
adapted to CLEARView: one kind of pane (the page) instead of two, and no linked scrolling.

Contract: new, `units/view-options/contract/ViewOptionsContract.swift`.

Expected radius: the new view-options unit, its sandbox stub, its targets in `units/Package.swift`, and app/ (the
toolbar items, the View menu, the pinch, and the zoom passed to every page). markdown-view applies the zoom
(markdown-view#2.4) and follows the appearance (markdown-view#2.5). The release also sets the app's version, 1.1
(build 2), in `CLEARView.xcodeproj/project.pbxproj`.

Open questions for Gate 1:
- 1.1: CLEARView stores its zoom and appearance in its own defaults, apart from Markdown Studio's: each app keeps
  its own.
- From the audit:
  - 3.4: exactly 0.04 from 100% has no evidence, as floating point can't land on it; 0.9601 and 1.0399 snap, 0.959
    and 1.041 don't.
  - 3.2 and 3.5: an event other than `.began` that comes after a pinch has ended, while `isPinching` is still true,
    carries on that pinch rather than starting a new one.
  - 1.3 and 2.1: what Zoom In and Zoom Out do from a stored zoom outside 70–300%, written by something else, has no
    Example.
  - 3.5: the evidence checked the half second with some slack. Since the backward check it allows none.
  - 3.2: a magnification of -1 or less would take the factor to 0 or below; the clamp holds the zoom at 70%.
  - 1.2: a tiny positive zoom written by something else, such as 0.0001, is kept, and the pages show at it until
    the next Zoom In.

Backward check (`findings/CV-5.md`), as answered in this change:
- Flag 1 (untagged): `ViewOptionsUnit.swift` now cites only 2.5 and 2.6, which it implements. Its factories are
  wiring; each clause they reach is tagged where it is implemented.
- Flag 2 (no clause): the clipping is now put back when the pinch ends. 3.3 now says each page is scaled within its
  own frame, and 3.4 that each web view is left as it was before the pinch.
- Flag 3 (3.5): the evidence auditor tightened the two tests: `isPinching` must still be true once the end has
  been handled, and false within the half second.
- Flag 4 (2.5 and 4.5): the evidence auditor added a test that sends ⌘=, ⌘+, ⌘- and ⌘0 to the zoom menu items as a
  key press arrives, and recorded a contract gap: the evidence runner can't read the items' order, number and
  state through the contract. Those, the Dark Mode submenu and what the menu bar shows stay hand checks.
- Open 1 (the View menu's first items): a hand check (2.5).
- Open 2 (one `Task.yield`): WebKit gives no signal that a page has been laid out at its new zoom. The hand check
  for 3.4 looks for a jump when the magnification goes. Left as it is, for Gate 1.
- Open 3: 3.3 now says what a pinch that isn't over a page is scaled about.
- Open 4: the extra 100 ms is within 3.5's half second.
- Open 5 (3.1): as the clause says, a pinch in any of the app's windows zooms every page.
- Open 6 (2.5): ⌘= is taken in every window, a text field included, as 2.5 reads. Left for Gate 1.
- Open 7 and 9: hand checks, in `docs/hand-checks.md`.
- Open 8 (a `.changed` event within 100 ms of a pinch's end): as listed above, for Gate 1. A trackpad pinch starts
  with `.began`, which always starts a new pinch.
- The evidence passes with the evidence auditor's new tests (2026-12-05).

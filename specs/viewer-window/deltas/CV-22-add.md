---
kind: add
clauses: { add: ["9.11"] }
ticket: CV-22
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: a bug. The observing auditor saw (2026-12-16, 1.5.3 (14) at 9c7e789) that an empty window showing its open panel,
brought back to the front from a CLEAR project's window, left CLEAR Command Help in the Help menu and that project's
name on the CLEAR Command window until the panel was cancelled. The clauses violated are 9.4, as `frontModel` stayed
the other window's, and through it help#5.1 and help#5.2, which the auditor failed. The fault is older than 1.5.3: no
viewer-window source has changed since `v1.5.2`.

Cause: a window tells the window set that it came to the front when SwiftUI's `appearsActive` turns true
(`ViewerWindowView.swift`). With a sheet on the window, macOS makes the sheet the key window, and `appearsActive` stays
false for the window under it. A test program with two windows showed it (2026-12-16, macOS 27) for the open panel and
for a sheet alike. The window did become the main window both times, and AppKit said so at once. Every menu command
that acts on the window in front (9.4) is hit, not only the Help menu.

The fix: each viewer window also tells the window set when it becomes the main window. What goes by the key window is
left as it is: Close Tab and Close Window (9.5, 10.9), and the refreshes of 15.11, 16.10 and 18.1.

Contract: no change.

Expected radius: viewer-window (a new file for the view that follows the window, and the line in
`ViewerWindowView.swift` that puts it there); the auditor's evidence for 9.11; README (What's new), Version History
and `docs/hand-checks.md`.

Product checks: viewer-window#9.11 (needs app: two windows, one with a sheet up, switched in the running app).

Trial: none was made. 9.11 sets no new look.

Version: part of CLEARView 1.5.3 (14), not yet released, as the owner chose (2026-12-16), with CV-21 and CV-20.

Open questions for Gate 1:
- `ViewerWindowView.swift` is tagged with 34 clauses, so the line added to it lapses their checks on the built app.
  The window set alone (`ViewerWindows.swift`, 8 clauses) can't make the fix: it doesn't know which window shows which
  model, and a new window's panel can be up before the window has ever been the key window.

Backward check (`findings/CV-22.md`), answered (2026-12-16). It found no wrong moment at which the new view can call
the window set.
- Flag, evidence weaker than clause (the test passes if the view follows every window): the auditor added steps with
  real windows, in which one that holds no viewer, and then the other viewer window, come to the front.
- Flag, evidence weaker than clause (a stand-in for macOS's message): a test process isn't the active app, so macOS
  makes none of its windows the main one. That macOS sends the message for a window with a sheet was seen in the test
  program, and 9.11's check in the running app covers it, with real clicks.
- Flag, no clause (the NOT RUN check of New Tab and Find): they are the menu commands of 9.4, which act on
  `frontModel`. The check stays, as one more thing for whoever checks 9.11 to see.
- Flag, a surplus tag: 9.4's is gone from `ViewerWindowFront.swift`.
- Open, a Help window closing: the viewer window that macOS then brings to the front is the one the menus act on, as
  9.4 says.

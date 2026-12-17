---
kind: add
clauses: { add: ["12.16"] }
ticket: CV-23
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: a bug. The observing auditor saw (2026-12-17, 1.5.3 (14) at 4d0faf9, on macOS 27.3) that with the sidebar hidden,
⇧⌘F and Edit ▸ Find ▸ Find in Project… show the sidebar on its Search section, but give its field no keyboard focus, so
what is typed goes nowhere. The clause violated is 12.2, whose Example reads the model alone, which was right. The
fault is older than 1.5.3: the code that gives the field focus hasn't changed since `v1.5.2`.

Cause: the section asks for focus as soon as the command is given (`ViewerSidebar.swift`). The sidebar is still hidden
at that moment, and macOS gives a hidden field no focus, or takes it away again, and nothing asks a second time. A test
program showed it (2026-12-17) for a sidebar that was on Search when it was hidden; in the app, the auditor saw it for
one on Files too.

The fix: the request for focus waits until the field is on screen, which macOS tells a view that follows the field,
and is then carried out once. In the test program, 16 of 16 tries then typed into the field, from Files and from
Search, with the sidebar hidden and shown.

Contract: no change.

Expected radius: viewer-window (a new file for the view that follows the field, and the section in `ViewerSidebar.swift`
that waits for it); the auditor's evidence for 12.16; README (What's new), Version History and `docs/hand-checks.md`.

Product checks: viewer-window#12.16 (needs app: typing after ⇧⌘F with the sidebar hidden, in the running app).

Trial: none was made. 12.16 sets no new look.

Version: part of CLEARView 1.5.3 (14), not yet released, as the owner chose (2026-12-17), with CV-20, CV-21 and CV-22.

In the app: with the fix built and CLEARView in front (2026-12-17), what was typed after ⇧⌘F went into the field from
Files, from Search, with no pause before the typing, and with the sidebar shown; ⌘F still gave the find bar's field the
focus.

Answers to the backward check (`findings/CV-23.md`, 2026-12-17):
- Flag 1, the first report depends on an order of calls: the report is now set when the view is made, before it can
  enter a window. The auditor added tests for 12.2 with the sidebar shown, from Files and from Search.
- Flag 2, weaker evidence: the auditor added a request made at once after the sidebar is told to hide, and hiding and
  asking twice. ⌘F or Files chosen while a request waits stays untested: the wait lasts only until the sidebar shows.
- Flag 3: the model-only test now cites 12.2.
- Flag 4, a request never carried out stays pending: left as it was before this change. The command itself shows the
  sidebar, so the field comes on screen.
- Flag 5, whether "xyz" takes the place of "abc": it does, as seen in the app.

Open questions for Gate 1:
- `ViewerSidebar.swift` is tagged with 20 clauses, 17 of which are checked in the running app, so the change lapses
  those checks.

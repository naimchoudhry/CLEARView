---
kind: add
clauses: { add: ["9.12"] }
ticket: CV-24
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: a bug. After CLEARView ends without quitting, as after a crash or a force quit, its next launch opens no window at
all; and if a Help window was open, that window comes back alone, with no viewer window. The launch after that one is
right again. The clause violated is 9.8: "THE App SHALL restore no windows from an earlier launch", and the open panel
in the window opened at launch. It came to light on 2026-12-17, on macOS 27.3, through an observation of help#4.1 in
which Version History opened at 480 × 432: it was a window that had come back, not one that had been opened. The code
is older than 1.5.3: these lines are the same in `v1.5.2`.

Cause: macOS keeps a list of an app's open windows, to bring back after such an end. The viewer windows opt out
(`restorationBehavior(.disabled)`), but the three Help windows don't, so they come back. And when macOS has such a list,
SwiftUI opens no launch window of its own, even when nothing on the list comes back.

The fix, in `app/`: the Help windows opt out too; and once launched, the app opens a viewer window itself whenever no
window is showing, where it did so only with items waiting. In a copy of the app with a bundle ID of its own,
force-quit after over a minute (2026-12-17), the next launch showed one viewer window with the open panel, with Help
windows open before and without, and the folder's window when launched with a folder. Four normal launches, one with a
folder, were as before, with one window each.

Contract: no change.

Expected radius: `app/CLEARViewApp.swift` and `app/CLEARViewAppDelegate.swift`; the auditor's evidence for 9.12; README
(What's new), Version History and `docs/hand-checks.md`.

Product checks: viewer-window#9.12 (needs app: force-quitting and launching the running app again).

Trial: none was made. 9.12 sets no new look.

Version: part of CLEARView 1.5.3 (14), not yet released, as the owner chose (2026-12-17, "Fix it first").

In the app: with the fix installed (2026-12-17), CLEARView was force-quit after over a minute, with CLEARView Guide and
Version History open, with only a viewer window, and with a folder to open at the next launch. Each time one viewer
window opened, as 9.12 says, and no Help window.

Answers to the backward check (`findings/CV-24.md`, 2026-12-17):
- Flag 1, a second window if SwiftUI's own came late: none came late in any launch tried here or by the auditor, where
  SwiftUI's window was showing before the app looked. A slow launch and one at login weren't tried.
- Flag 2, a hidden launch (`open -j`): CLEARView quits at once, as it did before; left as it is.
- Flag 3, no automated evidence: the fault is in the app target, which the tests don't build, so the running app is
  what proves it.
- Flag 4: 9.12 has an Example for launching with a folder, and `docs/hand-checks.md` its step.
- Flag 5: `git diff v1.5.2 -- app` showed only two changed tags before this change.

Open questions for Gate 1:
- The two files are tagged with clauses that are checked in the running app, so the change lapses those checks.

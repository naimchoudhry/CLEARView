import Testing

// Clause 9.12: the launch after a crash or a force quit. Carried by the app target, which the unit tests don't build,
// so the checks are made in the running app. The model-level behaviour near it (the open panel in the window opened
// at launch, items waiting, items handed over with no window open) is already covered by the 9.2, 9.3 and 9.8 tests
// in WindowsTests.swift; none of them can show that the app opens a window when macOS has a list of earlier windows.

// clear-clause: viewer-window#9.12
// clear-needs: app
@Test("viewer-window#9.12: Example: in the running app, force-quitting CLEARView with the CLEARView Guide and Version History open, and launching it again, shows one viewer window with the open panel and no Help window",
      .disabled("NOT RUN: needs app: launch CLEARView and wait for its first window; choose Help ▸ CLEARView Guide and Help ▸ Version History so both Help windows are open next to the viewer window; leave all of them open for over a minute (macOS saves the window list only after a while); force-quit CLEARView (Activity Monitor ▸ Quit ▸ Force Quit, or ⌥⌘⎋ ▸ Force Quit, or `killall -9 CLEARView` in Terminal), without using ⌘Q; launch CLEARView again: exactly one window opens, a viewer window showing the open panel over \"No Folder Open\"; neither the CLEARView Guide nor Version History is on screen (check the Window menu lists no Help window), and no other window of the earlier launch is back. Quit with ⌘Q and launch once more: again one viewer window with the open panel"))
func forceQuitWithHelpWindows() {}

// clear-clause: viewer-window#9.12
// clear-needs: app
@Test("viewer-window#9.12: Example: in the running app, force-quitting CLEARView with only a viewer window open, and launching it again, shows one viewer window with the open panel",
      .disabled("NOT RUN: needs app: launch CLEARView, close any Help window, open a folder in the one viewer window (so it shows files, not the open panel) and leave it for over a minute; force-quit CLEARView without ⌘Q; launch it again: exactly one viewer window opens, showing the open panel over \"No Folder Open\", not the folder of the earlier launch, and no second window appears. Repeat once with two viewer windows open on different folders before the force quit: still exactly one window after the launch"))
func forceQuitWithViewerWindowOnly() {}

// clear-clause: viewer-window#9.12
// clear-needs: app
@Test("viewer-window#9.12: Must: in the running app, launching with a folder to open after a force quit opens one viewer window showing that folder, with no open panel and no window from the earlier launch",
      .disabled("NOT RUN: needs app: open the CLEARView Guide and a viewer window on one folder, and leave both open for over a minute; force-quit CLEARView without ⌘Q; then run `open -a CLEARView <another folder>` (or drop that folder on CLEARView's Dock icon): exactly one viewer window opens, showing the other folder with no open panel, and neither the Guide nor the first folder's window comes back. Repeat with Version History instead of the Guide"))
func forceQuitThenLaunchWithFolder() {}

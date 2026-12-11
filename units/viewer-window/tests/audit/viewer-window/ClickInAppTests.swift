import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract

// Requirement 12 (12.14) and Requirement 16 (16.22): what the sidebar draws, and what a click on a row does, are decided
// in the views, which no test through the contract reaches. They are checked on the built app, by a person or by the
// observing auditor.

// clear-clause: viewer-window#12.14
// clear-needs: app
@Test("viewer-window#12.14: example: in the running app, in a CLEAR project with no specs, choosing Evidence shows the pill at the top of the sidebar, as choosing Files or Tasks does, and No Specs in the middle of the space under it",
      .disabled("NOT RUN: needs app: open a demo CLEAR project (its folder lists clear/rules.md) that has no specs folder or none with a spec in it, and choose Files in the sidebar: the pill with its icons shows across the top of the sidebar, the file tree under it; choose Tasks: the pill is at the same place, at the top; choose Evidence: the pill is still at the very top of the sidebar, at the same place as before, not in the middle, and \"No Specs\" shows in the middle of the empty space under the pill, centred across the sidebar's width and halfway between the pill and the bottom of the sidebar; make the window taller and shorter: the pill stays at the top and the message stays in the middle of the space under it; choose Files and then Evidence again: the pill hasn't moved; open a project that has specs: Evidence shows its list under the pill, as before"))
func noSpecsMessageUnderControlInApp() {}

// clear-clause: viewer-window#16.22
// clear-needs: app
@Test("viewer-window#16.22: example: in the running app, selecting a task with Down and then clicking its title shows what it is about in the current tab; once another file is shown, clicking the still selected task's title shows it again; a click on one of its buttons shows nothing",
      .disabled("NOT RUN: needs app: open a demo CLEAR project, allowed to run its clear/bin/clear, whose Tasks list holds at least two tasks, the first of them with a path or a spec and clause that the folder lists, and choose Tasks in the sidebar; click the first task's title: the current tab shows what it is about; press Down: the second task is selected (tinted) and the tab still shows what it did; press Up: the first task is selected again; now click the title of that selected task: the current tab shows what the first task is about, again (the click leaves the selection on it); click a file in the Files list, then Tasks again, and click the title of the still selected task: its file shows again in the current tab; do the same clicking the task's text elsewhere than the title, or its symbol: the tab shows the task as well; then, in a state where another file is shown and a task is selected with Down or Up, click each button of that task (Passed…, Failed…, Approve…, Run…, Sign…, or the eye, whichever it has): the button does only what it does (a sheet or the observation of 16.21 shows), and the current tab shows no task's file because of the click; ⌘-click on the selected task's title shows it in a new tab"))
func clickSelectedTaskInApp() {}

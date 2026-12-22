# Hazards

The situations that have produced late faults in CLEARView: faults found after the evidence passed, by a person, the
auditor's observation or the owner using the app. Every spec delta answers each one under a `Hazards:` heading, with
a line `- H<n>: <the clauses it bears on and what they ask for there>`, or `- H<n>: doesn't apply, <why>` (CLEAR 0.8,
PROC-25). Keep it to about ten lines. A late fault of a new kind adds a line, and a line that has caught nothing for a
long time goes; the toolsmith changes it with a process delta.

- H1: A second window or tab on the same folder, or the same file open twice (CV-5's windows and tabs; CV-9's tab drag).
- H2: A folder that isn't a CLEAR project, isn't a git repository, or is a worktree of one (CV-14's Tasks loop with no `.git`; CV-19's worktrees).
- H3: A menu item or shortcut the system reserves or changes, such as ⌘? in the Help menu (CV-20).
- H4: Text WebKit renders outside an element of its own, which highlights and finds skip (CV-21).
- H5: Focus and selection left by a search, a sheet, a popover or another window (the search field's focus, 12.2 and 12.16).
- H6: A run of `clear/bin/clear` that is stopped, times out, fails, or starts more of itself (PROC-13's base copy, PROC-20's process groups).
- H7: Files or records that change on disk while they are shown, or while a list is being read (`todo.json` out of date, a record written meanwhile).
- H8: A very large folder, file, list or search, or a slow pattern (CV-15's 5 s regex limit).
- H9: Many actions in a row, queued while one runs (CV-25).
- H10: The largest text size, VoiceOver, the keyboard alone and reduced motion: how a new screen is read, worked and moved through without a mouse or eyes.

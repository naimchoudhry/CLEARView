---
kind: supersede
clauses: { supersede: ["7.6", "12.11"], retire: ["2.5"], add: ["7.7", "12.12", "16.1", "16.2", "16.3", "16.4", "16.5", "16.6", "16.7", "16.8", "16.9", "16.10", "16.11", "16.12", "16.13"] }
ticket: CV-12
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.4 (8), as the owner chose (2026-12-08). The owner proposed (2026-12-08) a Remaining tasks view for
the person's main question, "what is waiting on me?", whose answer is spread today across `clear status`, `check-pr`
and the `clear-records` branch. The owner chose (2026-12-08) a sidebar section, Tasks, after Evidence, over a page
in a tab or a window of its own; and that `clear/bin/clear todo` works the list out and writes it, and the app shows
it (evidence CV-12-add, PROC-9). Having tried the list, the owner asked (2026-12-08) for it to work as a to-do list
they can check off, by running a task's command or marking it done. Inside the App Sandbox, the app can't run
`clear`: git, python3 and swift refuse to start there ("xcrun: error: cannot be used within an App Sandbox", tried on
2026-12-08). So the owner chose (2026-12-08) to turn the sandbox off, after asking how that would go for teammates
without admin rights (it needs none), over a runner started in Terminal, an unsandboxed helper, or Terminal run
through Automation; and to fold it all into 1.4 (8):
- 7.7, in place of 7.6: no App Sandbox, and no entitlement; and 2.5 retires, as an opened item needs no security
  scope outside the sandbox. The app's settings move with it, from the sandbox's container to
  `~/Library/Preferences`, so the zoom and appearance start from their defaults once, after the update.
- 12.12, in place of 12.11: the pill gains Tasks, a checklist, after Evidence, only in a CLEAR project.
- 16.1–16.3: the list in a section for each kind, Gate 1, Gate 2, Hand checks, To sign, Reports, Findings, Backlog
  and Other; each task with its kind's symbol, its subject, why and command; and one line above them saying whether
  the list is up to date, out of date or not written yet, with a Refresh button.
- 16.4: copy buttons, which show a checkmark for a moment once they've copied, and Copy Command in a task's
  shortcut menu, to run a command elsewhere.
- 16.5: a click shows what a task is about: its clause, its file or, for a Gate 2 or report task, its spec in the
  Evidence list, as the proposal asked.
- 16.6: the list is read when Tasks is chosen and when the window becomes key, and again when `clear/todo.json`
  changes; then, in an allowed project, brought up to date when it is out of date.
- 16.7: Up and Down select a task, and Return shows it; the selected task is marked by a light tint.
- 16.8: the app runs no program but the project's own `clear/bin/clear`, only to refresh the list or carry out a
  confirmed action, and only in an allowed project; it writes nothing itself.
- 16.9: Refresh runs `clear/bin/clear todo`, then reads the list again.
- 16.10: the first run in a project asks whether to allow its `clear/bin/clear`, a script in the project; Allow is
  remembered, and the line's shortcut menu takes it back.
- 16.11: buttons under a task for the actions the list gives it (evidence#6.3): Approve… and Passed… in green,
  Failed… in red, Sign… in the accent colour, and Run…, also in its shortcut menu.

- 16.12: each asks first, in a sheet showing the exact command; a hand check's sheet holds its note.
- 16.13: the app runs it, one `clear/bin/clear` at a time, showing Running… or Waiting… with Stop; then refreshes
  the list, which drops the task, or shows why it failed.

Contract: `ViewerSidebarMode` gains `.tasks`, after `.evidence`; `ViewerTasks` is what the section shows,
`ViewerTaskGroup` one of its sections, and `ViewerTaskConfirmation` what a sheet asks. The model gains `tasks`,
`showTask(_:)`, `openTaskInNewTab(_:)`, `openTaskInNewTabFromDoubleClick(_:)`, `isRefreshingTasks`, `runningTask`,
`waitingTasks`, `refreshTasks()`, `perform(_:of:note:)`, `stopRunningTask()`, `clearPermissionQuestion`,
`answerClearPermissionQuestion(allow:)`, `isClearAllowed` and `setClearAllowed(_:)`; the comments of
`windowDidBecomeKey()`, `windowDidClose()`, the model's `open(_:)`, `alert`, `sidebarMode` and `sidebarModes` cite
16.6, 16.9, 16.13 and 12.12. The entry point gains `taskGroups(_:)`, `taskSymbol(_:)`, `taskTitle(_:)`,
`tasksListNote(_:)`, `copyCommand(_:to:)`, for which the contract imports AppKit, `taskActionTitle(_:)`,
`taskConfirmation(_:of:inFolder:)` and `clearCommandLine(_:)`, and a `makeModel` that takes a `clear:` runner as
well; the one without it gets a runner that allows no folder. `ViewerEvidenceLabel` and `ViewerEvidenceTone` also
serve 16.3's line, and `makeModel`'s comments say that `evidence` also reads the list.

Expected radius: viewer-window (the contract; the model, for the section, its reading, its watch of
`clear/todo.json`, its clicks, its queue of runs, its question and its alerts; the sidebar's pill and a new Tasks
list view, with the Refresh button, the action buttons and menu items, the sheets, and the running and waiting
rows; the removal of the security scope that 2.5 kept; and the tests that cite 12.11, 7.6 and 2.5, which the
auditor moves to 12.12 and 7.7, or retires); the auditor sandbox's viewer-window stub, which needs the entry
point's new members (PROC-9); evidence (CV-12-add); help (help CV-12-supersede: Version History's 1.4 entry, the
Guide's Keyboard Shortcuts for the Tasks list's keys, and its CLEAR Projects section for the Tasks section, Refresh,
allowing a project and checking tasks off); README (Features, What's new, Keyboard shortcuts and How it's built,
which says the app is sandboxed); `docs/hand-checks.md`; `Support/CLEARView.entitlements`; `app/AppServices.swift`,
which gives the model the clear runner; `install.sh`, which installs into `~/Applications` instead of asking for
`sudo` when the account isn't an administrator, so that a teammate without admin rights can install the app, and
README's install section with it; and the version, 1.4 (8), in `CLEARView.xcodeproj`, which makes every hand check
stale.

Open questions for Gate 1:
- 7.7: with no sandbox, the app can read and write anything the person's account can, as Terminal can. It runs
  only a project's own `clear/bin/clear`, and only once the person allows the project (16.10); the reader still
  only reads (evidence#5.1), and nothing else writes (project-files#7.1, markdown-view#5.1). macOS may ask once
  for a project in Documents, Desktop or Downloads; anyone can answer that, admin or not.
- 16.5 and 16.7: a Gate 2 or report task shows its spec in the Evidence list, as the proposal asked, which leaves
  the Tasks list; so Up and Down only select a task, and Return shows it, unlike the other lists. The alternative:
  such a task shows its spec's `requirements.md` and the sidebar stays on Tasks, with the keys as the Files list
  has them.
- 16.2: a task's what and why are the command's words, so that Terminal and the app say the same; only the symbols
  are the app's.
- 16.3: the line gives the time the list was written, as the command writes it (UTC), in its help tag only.
- 16.6: the list is brought up to date when Tasks is chosen, the project opened or the window made key, not each
  time a file changes: other apps' edits are seen when the person comes back to the window. A list read after a
  refresh isn't refreshed again, even if it is still out of date, so that nothing runs in a loop.
- 16.10: Allow is kept by folder path (evidence#7.1): a project moved, or opened through another path, asks again.
  The sheet's default is Cancel, so that Return doesn't allow a project.
- 16.11: the actions are those the list gives (evidence#6.3), as each project's own `clear` writes them, so the app
  knows no command line of its own. Findings and backlog have none: they are an agent's writing. A report is an
  agent's task, but running it is safe for anyone, and it is the step after the hand checks.
- 16.12: every action asks first, a hand check's Passed… too, with its note ready, so that Return records it. The
  alternative: Passed… records at once, without a sheet, as the hand checks are many (106 for 1.4).
- 16.12: Sign… runs `clear/bin/clear sign`, which sets the delta's `approved_by` as PROC-6 says, with git's user
  name and the date (PROC-9). The app never writes the delta itself.
- 16.13: one run at a time per window, so that two records are never written at once; a report can take minutes,
  and actions confirmed meanwhile wait their turn. Closing the window, or opening another folder or file in it,
  stops its run, as nothing would show it any more.
- Left out: a count on the pill of the tasks that need the person, the list outside a CLEAR project, checking off
  several tasks at once, showing a run's whole output (only a failure's last 20 lines show), and a setting that
  lists the allowed projects.

Backward check (`findings/CV-12.md`), answered (2026-12-08):
- Flag, untagged (`ViewerWindowView.swift` shows 16.10's sheet): taken; the file now carries 16.10's tag.
- Flag, no clause (opening a folder or file stops the run and drops what waits): taken. 16.13 now says it, with an
  Example: once another folder is open, nothing shows the run's task or its Stop. The contract's comment on
  `open(_:)` cites it.
- Flag, no clause (a refresh asked for while one runs or waits joins it): taken. 16.9 now says so, with an Example,
  as 16.6 says of the refresh the window starts. While one is under way, the line shows "Updating…" in the button's
  place (16.3), so a click can't ask for another, and the one that waits runs after what was asked before it.
- Flag, no clause (`perform` with no note runs the list's own note): taken, the other way. For an action with a
  note, `perform` now runs nothing with no note, or one that 16.12's button doesn't take; 16.13 says so, with an
  Example, and the model and the sheet share the rule.
- Flag, no clause ("Refresh to list what remains to be done" with no list): taken; 16.1 now says it.
- Flag, no clause (the presentation of the line and the rows): the Refresh button's symbol and help tag, and
  "Updating…"'s help tag, are now in 16.3, the latter reworded, as it also shows while the refresh waits its turn;
  "Reading the list…" is in 16.1. The rest is accepted as presentation, as CV-13 answered for 15.15's line: the
  line's symbol follows what it says, a checkmark for Up to date, an info circle for No list yet and a warning
  triangle for Out of date; the copy button's help tag names its command; a what and a why wrap to two and three
  lines. The hand checks name the symbols.
- Flag, no clause (the confirmation of an action of another kind): taken. 16.12 now gives it: such an action is
  never offered (16.11), but `taskConfirmation` takes any action. An Example gives it; the auditor adds a test.
- Flag, evidence weaker than clause (a run that couldn't start, then no refresh): taken; the auditor checks that
  only the action ran.
- Flag, evidence weaker than clause (the refresh after a stopped run): taken; the auditor checks that `todo` ran
  after Stop, and that Stop didn't stop it.
- Flag, evidence weaker than clause ("Running…" until the list has been read): taken; the auditor holds the
  refresh after an action, and checks that `runningTask` is still the task.
- Flag, evidence weaker than clause (16.7, the note rule, and the view parts of 16.1 to 16.4 and 16.11 are hand
  checks): the note rule is now the model's too (16.13), so the auditor tests it through `perform`. The rest is
  accepted, as CV-10 and CV-11 answered for the other lists: keyboard focus and the rows are the view's, which the
  contract doesn't expose, and `docs/hand-checks.md` lists their checks.
- Flag, evidence weaker than clause (7.7 reads only the entitlements file): taken; the auditor also reads
  `CODE_SIGN_ENTITLEMENTS` and `ENABLE_APP_SANDBOX` in `CLEARView.xcodeproj/project.pbxproj`.
- Open, 16.5's own search for a spec's `requirements.md`: the same set as evidence#1.1's, any `<spec>` folder under
  `specs`, used only until the evidence index has been read; of two folders with the spec's name it takes the
  later, folder by folder, as the reader does (CV-13's answer to evidence#1.1's Open). No project here has two.
- Open, one run at a time per window: as Gate 1 took it (the 16.13 question above). Two windows on one project can
  run two at once, but they can't both record: `clear/bin/clear` moves `clear-records` with `git update-ref` from
  the commit it read, so a second write at the same moment fails, and its alert shows why.
- Open, Don't Run This Project's clear with runs queued: taken. 16.10 now stops what runs and drops what waits, as
  opening another folder does, so no alert follows for a task confirmed before; an Example says so.
- Open, a note of spaces only: taken. 16.12's button now takes no note of nothing but white space, and 16.13 runs
  none.
- Open, "Waiting…" once for each action: 16.13 now says that `waitingTasks` holds a task once for each of its
  actions that waits; the row shows "Waiting…" once, and while one waits the task offers no other (16.11).
- Open, a second reading after Refresh writes `clear/todo.json`: meant. The watcher's report reads the list again
  (16.6), which runs nothing.
- Open, comments left from the sandbox: `FinderRevealer.swift`'s no longer names it. `MarkdownStudioEditor.swift`'s
  is about Markdown Studio's own sandbox, which stays. No other viewer-window clause names the sandbox.

Gate 1 again: these answers change 16.1, 16.3, 16.9, 16.10, 16.12 and 16.13, and the delta, so Gate 1 is given
again.

The owner's review of 1.4 (8), answered (2026-12-09):
- The selected task, in the accent colour with its text and buttons in white on it, didn't look good: taken. 16.7
  now marks it with a light tint of the accent colour, grey while the list doesn't have keyboard focus, which the
  owner chose over an outline or a grey highlight. The table keeps its own selection, for clicks and keys, but
  doesn't draw it.
- Colour for the buttons, Approve… and Passed… green and Failed… red: taken, in 16.11; 16.12's confirming button
  takes its button's colour.
- Why the buttons' titles end in …: they open a sheet that asks first, and Apple's guidelines give such a button the
  …. Kept, as the owner chose.
- A section for each kind, each row naming only what its task is about, without "Gate 1 for" or "Hand check of":
  taken. 16.1 now lists Gate 1, Gate 2, Hand checks, To sign, Reports, Findings, Backlog and Other in place of Needs
  you and Needs an agent, which the owner chose over the kinds inside those two groups, or only the person's tasks
  split by kind. 16.2's row shows the task's `subject`, which `clear todo` now writes (evidence#6.1, PROC-9), or its
  `what` when it has none, as in a list written before.
- Sign… in colour too, asked once PROC-9 was signed: taken. 16.11 fills Sign… with the accent colour, the app's
  tint, which the owner chose: signing is neither a yes nor a no, and the sheet's Sign, its default button, is in
  that colour already. Run… stays plain, as it records nothing of the person's. This came after the owner's Gate 1,
  Gate 2 and hand checks of viewer-window for 1.4 (8), which it makes stale.
- A sign that a click on the copy button copied the command: taken. 16.4's button now shows a green checkmark, with
  the help tag "Copied", for 1.5 seconds, and VoiceOver says "Copied". Copy Command, in the shortcut menu, shows
  none, as its menu closes.

The auditor's fourth round asked (2026-12-09):
- The sheet's title is the task's `what` (16.12), while its row shows its `subject` (16.2): meant. The sheet stands
  alone, so its title also names the kind, such as "Gate 1 for CV-12 (evidence), as spec".
- Which white space 16.2 means: Unicode's, a space, a tab, a line break, a no-break space and the like, as the
  auditor read it. 16.2 now says so, for 16.12's note as well.
- 16.3 still put its line "above its groups": now above its sections.

Radius of these answers: viewer-window (16.1, 16.2, 16.3, 16.4, 16.7, 16.11, 16.12; the contract's new
`taskTitle(_:)` and `ViewerTaskGroup`'s comment; the Tasks list view), evidence (6.1 and the reader, evidence
CV-12-add), help (the Guide's CLEAR Projects section and Version History's 1.4 entry), README,
`docs/hand-checks.md`, `clear/bin/clear` and PROC-9.

Gate 1 again: these answers change 16.1, 16.2, 16.3, 16.4, 16.7, 16.11 and 16.12, the contract and the delta, so
Gate 1 is given again.

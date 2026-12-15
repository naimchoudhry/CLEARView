---
kind: supersede
clauses: { supersede: ["5.1", "6.1", "6.3", "12.12"], add: ["5.15", "6.4", "6.5", "12.15", "18.1", "18.2", "18.3", "18.4", "18.5", "18.6", "18.7", "18.8"] }
ticket: CV-19
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner is converting another app to CLEAR, with agents that work in linked git worktrees under
`.claude/worktrees/<name>`, each on a branch of its own, while the main checkout stays on `develop`. They want
(2026-12-15) to watch each one's hand checks and approvals in CLEARView. A linked worktree already reads correctly
once its folder is open (evidence#2.1, #6.4), and the app takes a folder from the open panel, the Dock or
`open -a CLEARView <folder>`. The gap is finding it: the open panel hides `.claude`, the folder names are made up,
and nothing in the app says which worktrees a repository has, or which branch a window shows. A new Requirement 18,
and the subtitle:
- 18.1: the window's model holds the worktrees of the opened folder's repository (evidence#9.1), read when the
  folder opens and again each time the window becomes the key window, whatever the sidebar shows, as agents add and
  remove worktrees and change branch while the app is open.
- 18.2: how a worktree is named: its label, a branch's name or "detached at <commit>", and its title in a menu, its
  folder's name, the label, and "(missing)" when its folder is gone.
- 18.3: File ▸ Open Worktree, a submenu after Open… listing them, the one the window shows ticked, a missing one
  dimmed.
- 18.4: choosing one opens its folder in a new window, as Finder handing the app that folder would (9.3); the
  ticked one and a missing one open nothing.
- 18.5: the same list as a menu at the foot of the sidebar, on a line that names the branch.
- 6.4, in place of 6.3: the subtitle starts with the label of what the opened folder has checked out, so that two
  windows on two worktrees of one repository, which have the same title (6.1), can be told apart. A folder that
  holds no repository keeps 6.3's subtitle, so 6.3's Examples still hold where the reader gives no worktrees.

On the trial build the owner then found (2026-12-15) that "none of the worktrees are showing the test and to do
sections": an agent's worktree made from a commit before the project adopted CLEAR holds no `clear/rules.md`, so
12.12 gives it neither Evidence nor Tasks. Asked whether such a worktree should stay without them, the owner chose
"Show main's instead":
- 18.6: a linked worktree that isn't a CLEAR project shows its main checkout's Evidence and Tasks, when the main
  checkout is one (evidence#9.3). A worktree that is a CLEAR project shows its own, as now.
- 18.7: each of the two sections then starts with a line saying whose they are, "From days — develop", with an
  Open button that opens the main checkout.
- 18.8: there they are for reading: rows open and close, but nothing opens in a tab, the tasks have no buttons,
  and no `clear/bin/clear` runs. The documents in a window stay its own folder's, and the main checkout's command
  runs only from the main checkout's window, one click away.
- 12.15, in place of 12.12: the sidebar has the two sections then too, and leaves them when the window stops
  showing its main checkout's. The rest of 12.12, the pill and its symbols, is unchanged, and its Examples hold
  where the reader gives no worktrees.

Contract: `ViewerModeling` gains `worktrees`, and its `windowDidBecomeKey()` reads them too;
`ViewerWindowsModeling` gains `openWorktree(_:)`; `ViewerWindowEntryPoint` gains `worktreeLabel(_:)` and
`worktreeTitle(_:)`, and its `makeFileMenuItems(windows:)` makes the new submenu. No `makeModel` changes: the model
asks the evidence reader it already has (evidence CV-19-add), and a model made without one holds no worktrees. The
sandbox stub of the entry point gains the two functions. `ViewerModeling` also gains `sectionsCheckout`, the main
checkout whose Evidence and Tasks the window shows, or nil; its `sidebarModes` offers the two sections then too.
The tags citing 6.3 cite 6.4, and those citing 12.12 cite 12.15.

Expected radius: viewer-window: the model (`ViewerModel.swift`, the property; `ViewerModel+Sidebar.swift`, which
holds `windowDidBecomeKey()`; `ViewerModel+Window.swift`, the subtitle; the reading at an open, in
`ViewerModel+Opening.swift` or a new file), the window set (`ViewerWindows.swift`), the File menu
(`ViewerMenuItems.swift`), the sidebar's foot (`ViewerSidebar.swift` or `ViewerWindowView.swift`, with a new file
for the line), `ViewerWindowView.swift`, whose tag cites 6.3, and the entry point (`ViewerWindowUnit.swift`); the
evidence unit, which reads the list (evidence CV-19-add); the auditor's evidence for 6.4 and 18.1 to 18.5, 6.3's
tests moving to 6.4; help (the Guide's Windows
section and Version History, help CV-19-supersede); README (Features, What's new); the app's version; and
`docs/hand-checks.md`. `app/` doesn't change but for the tag that cites help#4.13. For 12.15 and 18.6 to 18.8: the
files whose tags cite 12.12 (`ViewerModel.swift`, `ViewerModel+Sidebar.swift`, `ViewerModel+Opening.swift` and
`ViewerSidebar.swift`, which also shows 18.7's line); where the index and the list are read
(`ViewerModel+Evidence.swift`, `ViewerModel+Tasks.swift`); the Tasks list's view (`ViewerTasksList.swift`), for
18.8's missing buttons; and the auditor's evidence, 12.12's ten citations in `EvidenceSidebarTests.swift` and
`ProjectSearchTests.swift` moving to 12.15.

Product checks: viewer-window#5.15 (needs app: the sidebar's heading, as 5.1), viewer-window#12.15 (needs app: the sidebar's pill, as 12.12), viewer-window#18.3 (needs app: the running File menu), viewer-window#18.5 (needs app: the sidebar's foot and its menu), viewer-window#18.7 (needs app: the line that starts the two sections), viewer-window#18.8 (needs app: the sections' rows and the Tasks list's buttons).

Trial: made on `trial/CV-19` (PROC-17) on 2026-12-15, installed beside the released app as CLEARView Trial CV-19,
and settled the same day in three looks. The owner's first look led to 18.6 to 18.8, which the trial then had. The
second: "it's good now", but 18.5's line lay over the list, whose rows showed through it; 18.5 now has the list
end above the line, and the trial does so. The third: "Settled". So 18.2's wording, 18.3's menu, 18.5's line,
18.7's line, 18.8's Tasks list and 6.4's subtitle are as the owner saw them, and Gate 1 can approve them. As
settled, 18.5's line is grey and shows no arrow to say that it is a menu. Nothing of the trial counts: its code is
not the builder's, and the trial app, its worktree and its branch go once Gate 1 is given.

Version: CLEARView 1.5.2 (13), after 1.5.1 (12), which is released (tag `v1.5.1`). 1.6 (13) was proposed, as a new
feature; the owner chose 1.5.2 (13) on 2026-12-15, and help#4.14's Examples read so.

Open questions for Gate 1:
- Where the list shows in the window, besides the File menu. Proposed (18.5): one line at the foot of the sidebar,
  the branch symbol and the branch, which is a menu of the worktrees, shown under every section. Other places to try
  on the trial build: a menu on the window's title in the title bar; a toolbar button; or the File menu alone, with
  18.5 struck. No clause places anything at the sidebar's foot today.
- Where the branch shows. Proposed: the subtitle (6.4), and 18.5's line. The Window menu lists a window with its
  subtitle, as "Days (clear-batch-3 — README.md)" (seen on the trial build, 2026-12-15), so two windows on two
  worktrees can be told apart there too. The title itself could name the branch, by superseding 6.1; not proposed,
  as every window's title would change.
- A worktree that another window already shows: 18.4 opens a second window on it, as opening any folder twice does
  today. Bringing the window that shows it to the front would need the window set to reach the windows themselves,
  which it doesn't today. Say at Gate 1 if that is wanted.
- The ticked worktree: 18.4 has it open nothing. It could be dimmed too; a ticked, dimmed item reads oddly, so it
  isn't proposed.
- A repository with no linked worktree: 18.3 and 18.5 then list its one checkout, ticked, so that the branch
  always shows. The menu and the line could show only once there is a linked worktree.
- 18.1 reads the list when the folder opens and when the window becomes the key window. A worktree made, or a
  branch changed, while the window stays the key window shows only after the app is left and come back to, or the
  folder is opened again. Watching the repository's `HEAD` and `worktrees` folder would show it at once; not
  proposed, as the watcher watches a file, not a folder (project-files, Requirement 6), and the reader would have
  to say which of git's files to watch.
- What a row or a task does in a worktree that shows its main checkout's (18.8). Proposed: nothing, with 18.7's
  Open button one click away. It could instead show the row or the task in the main checkout's own window,
  opening one or bringing forward one that is open; that needs the window set to reach the windows themselves, as
  for a worktree another window already shows, above. Showing the main checkout's document in the worktree's own
  window isn't proposed: its subtitle, links, Show in Finder and Edit in Markdown Studio would all speak of a file
  the window's folder doesn't hold.
- Whether the tasks there keep their buttons (18.8). Proposed: no, as the buttons run the main checkout's
  `clear/bin/clear`, which a person allows folder by folder (16.10), and a hand check recorded from a worktree's
  window would be about the main checkout's build. The copy button stays.
- 15.6, 15.7, 16.5 and 16.9 say what a click does without saying whose project the section shows, as until now it
  could only be the opened one. 18.8 says what a click does when it is the main checkout's. If each of them
  should say so itself, they are superseded too, and their checks on the built product lapse with them. Proposed:
  leave them.
- A worktree that isn't a CLEAR project, of a main checkout that isn't one either, still has no Evidence or Tasks;
  and 18.6 never shows another linked worktree's, even one that is a CLEAR project.
- Cost. Every change to a tagged file lapses its clauses' checks on the built product (PROC-10). The files that 18.1
  to 18.4 change (`ViewerModel.swift`, `ViewerModel+Sidebar.swift`, `ViewerWindows.swift`, `ViewerMenuItems.swift`
  and `ViewerWindowUnit.swift`) are tagged with 43 of this spec's clauses, 38 of them among the 89 checked on the
  built product. 6.4 adds `ViewerModel+Window.swift` and `ViewerWindowView.swift`, whose tags cite 6.3: 65 clauses,
  50 of them checked. Superseding 12.12 adds `ViewerSidebar.swift` and `ViewerModel+Opening.swift`, whose tags
  cite it: 95 clauses, 68 of them checked; and 12.12's own hand check, the pill, is made again as 12.15's. 18.6 to
  18.8 add `ViewerModel+Evidence.swift`, `ViewerModel+Tasks.swift` and `ViewerTasksList.swift`: 103 clauses, 75 of
  them checked, which is most of the 89. The auditor observes the lapsed ones again, a person checks one in ten of
  those, and 12.15, 18.3, 18.5, 18.7 and 18.8 by hand. Leaving 6.3 as it is, with the branch on 18.5's line only,
  keeps `ViewerModel+Window.swift` out, but not `ViewerWindowView.swift`, which would show the line. Without 18.6
  to 18.8 and 12.15, the cost is the 65 and 50 above.
- Size. With these, this spec has 138 live clauses, far past the 40 that `clear/rules.md` asks a spec to split
  before (PROC-11). Requirement 18 could be a spec of its own, `worktrees`, on the same unit; not proposed here, as
  Requirements 15 to 17 were added to this one.

Added on 2026-12-15, after the build's first install, on the owner's word: the installed app titled `days` and its
worktrees "README", the heading of that project's `README.md` (project-files#4.1), and the owner asked for "the
project name if the folder is from a clear project", choosing the folder's name. 6.5, in place of 6.1: a CLEAR
project's window is titled with its folder's own name, and a linked worktree's, where it or its main checkout is a
CLEAR project, with the main checkout's folder's name, so that every window of one project has one title and the
subtitle's branch (6.4) tells them apart; any other folder keeps the scanner's name. 5.15, in place of 5.1: the
sidebar's heading shows that title. project-files doesn't change: the scanner names the tree as before, and the
Viewer chooses what to show. Radius: `ViewerModel+Window.swift` (`windowTitle`), `ViewerSidebar.swift` (the
heading), the contract's line for `windowTitle`, 5.1's and 6.1's tags and tests moving to 5.15 and 6.5, and README's
Features. Open: a linked worktree's title changes from the scanner's name to the main checkout's once the worktrees
are read (18.1), a moment after it opens; a CLEAR project inside a folder that isn't its repository's main checkout
(a project in a subfolder of a repository) is titled with its own folder's name.

Backward check (`findings/CV-19.md`), answered (2026-12-15): the two FLAGs. The branch line's menu now hides its
arrow in the code (`.menuIndicator(.hidden)`), as the trial settled it. `ViewerModel+RunningClear.swift`, whose
guards make 18.8's "runs no `clear/bin/clear`" true, now carries the 18.8 tag, and `ViewerWorktrees.swift` the
18.4 tag for the choosing its items do. Open, Refresh also hidden where the list couldn't be read: follows from
18.8, as Refresh runs the command. Open, no test of which `todo.json` is watched: left, as 16.16's watch has
none either; the hand check of 18.8 covers what shows. Open, the looks no clause sets (truncation, padding,
fonts): as the trial settled them.

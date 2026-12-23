# CLEARView 1.5.6: hand checks

The release is held until a person records the checks below in the installed app, `/Applications/CLEARView.app`, on
the build that will ship, 1.5.6 (17). Install it first with `./install.sh`.

Since CLEAR 0.5 (PROC-16), a person checks by hand only the clauses that a release's spec deltas add or clarify, and,
in the Tier 2 specs (evidence, project-files, viewer-window and web-content-safety), one in ten of the clauses the
auditor observed, three at least, which `clear/bin/clear` draws once the observations are committed. The auditor
observes the rest in the installed app, and writes down what it did and saw in `specs/<spec>/observed/1.5-11.md`. If
a drawn clause fails your check, that spec's observations no longer count, and the auditor makes them all again.
`clear/bin/clear todo` and CLEARView's Tasks section list your checks and the auditor's, each of yours with its
steps, and `clear/bin/clear status <spec>` says of each clause whether a person checked it, the auditor observed it,
or it waits. A check that hasn't lapsed is carried into the next release, for 5 releases at most (PROC-10 and
PROC-11).

CV-16 (1.5) brings CLEAR 0.5 to the app. Before each run, CLEARView asks the project's `clear/bin/clear` what it can
do, with `clear capabilities` (evidence#8.1), and runs only what it lists: a command with no `todo` shows "No todo",
one that lacks what a task runs gets an alert that says so, and one from before CLEAR 0.5 runs as before, with a note
(viewer-window#16.17). The Tasks list gains Observations, the clauses the auditor has still to observe, each with an
eye (#16.18 and #16.20, in place of #16.2 and #16.14); a hand check drawn from the auditor's observations shows an
eye that opens the observation (#16.21); and a hand check's sheet shows its steps, and Sign… what signing records
(#16.19, in place of #16.12, with evidence#1.5). In the Evidence list, a clause checked on the built app says who
checked it, or whom it waits for, and Observed opens the observation (#15.19 and #15.20, with evidence#2.5). The
evidence unit reads the new parts of `clear/todo.json` (evidence#6.5, in place of #6.1), and Version History gains
1.5 (help#4.12, in place of #4.11). Two faults the auditor found in 1.5 (11) are fixed in it: the sidebar keeps its
pill at the top whatever its section shows (#12.14), and a click on the selected task shows it (#16.22).

CV-17 (1.5.1) marks the Evidence list's selected row with a light tint of the accent colour, as the Tasks list marks
its selected task, so that its labels keep their colours (viewer-window#15.21), and Version History gains 1.5.1
(help#4.13, in place of #4.12). Your new check for 1.5.1 is #15.21's, which "CV-17: new in 1.5.1" below gives. The
change to Version History and to the app's help tags lapses the checks of the clauses tagged in the files it touches,
which `clear/bin/clear todo` lists, each with its steps.

CV-19 (1.5.2) lists the worktrees of the opened folder's git repository, read from git's files (evidence#9.1 to
#9.3), in File ▸ Open Worktree and at the foot of the sidebar, and opens the one chosen in a new window
(viewer-window#18.1 to #18.5); the window's subtitle starts with its branch (#6.4, in place of #6.3). A worktree that
isn't a CLEAR project shows its main checkout's Evidence and Tasks, for reading, under a line saying whose they are
(#18.6 to #18.8, and #12.15 in place of #12.12). A CLEAR project's window, and its sidebar's heading, are titled
with its folder's name, and a linked worktree of one with its main checkout's folder's name (#6.5 and #5.15, in
place of #6.1 and #5.1). The Guide's Windows section says so (help#2.10), and Version History
gains 1.5.2 (help#4.14, in place of #4.13). Your new checks for 1.5.2 are the six that "CV-19: new in 1.5.2" below
gives. The change to the model, the sidebar, the menus and the help unit lapses the checks of the clauses tagged in
the files it touches, which `clear/bin/clear todo` lists, each with its steps.

CV-21 (1.5.3) paints the yellow behind every match, also in a list item's text above a nested list, where WebKit
painted none (markdown-view#6.12), and Version History gains 1.5.3 (help#4.15, in place of #4.14). It brings no new
check for you. CV-22 makes a window that comes to the front with a sheet on it, such as the open panel, the one the
menus act on (viewer-window#9.11), and CV-20 takes ⌘? off CLEARView Guide in the Help menu and out of the Guide
(help#1.5 and #2.11, in place of #1.4 and #2.6). CV-23 gives the project search's field the cursor when ⇧⌘F shows a
hidden sidebar (viewer-window#12.16). CV-24 gives CLEARView its window back on the launch after a crash or a force
quit (viewer-window#9.12). Your new checks for 1.5.3 are the five that "CV-20 and CV-22 to CV-24: new in 1.5.3" below
gives. The changes lapse the checks of the clauses tagged in the files they touch, which `clear/bin/clear todo` lists,
each with its steps.

Your checks for 1.5 were CV-16's nine, which "CV-16: new in 1.5" below lists, and the sample that `clear/bin/clear
todo` drew from the auditor's observations: each shows its steps in its sheet, and the sections after it hold the
steps of every check made by hand up to 1.4.2, under its clause.

## One-time setup

Run these in your checkout of the repository. They set your role in that checkout only (see "Commits" in
`clear/rules.md`). Skip them if `git config --worktree clear.role` already prints `person`.

In a fresh clone, first turn on per-checkout settings:

```bash
git config extensions.worktreeConfig true
```

```bash
git config --worktree core.hooksPath .githooks
```

```bash
git config --worktree clear.role person
```

## Recording a check

Record one check per clause. Where a heading names several clauses, record each of them. Use `--result fail` and
say what you saw if a check fails:

```bash
clear/bin/clear handcheck viewer-window#9.2 --result pass --note "⌘N opened a window showing the open panel"
```

Or record it in CLEARView: open this folder, choose Tasks, and click the check's Passed… or Failed…. The sheet shows
the steps to take, under Steps, then the command, with your note after it, and runs it when you click Record Pass or
Record Failure, adding when the sheet appeared and when you clicked (#16.26, #16.27). A renewal's Renew… renews,
with one record, the checks the auditor's finding clears. The first time, it asks whether to let CLEARView run this project's `clear/bin/clear`.

Each check is keyed to its clause: the clause's text, the files tagged `clear-implements` with it, the files with no
tag in its spec's units and in the app shell, and the project's settings apart from the two version numbers. A
change to any of those makes the check lapse, and a change anywhere else leaves it standing. It records the build it
was made on, and is done again once 5 later versions have been released. Check one clause at a time, on the build
that will ship.

## The checks

"Seen" is what Claude saw while testing the installed 1.1 (build 2) on 2026-12-05, or 1.0, 1.1.2 (build 3), 1.2
(build 4), 1.2.1 (build 5), 1.2.2 (build 6), 1.3 (build 7), 1.4 (build 8), 1.4.1 (build 9) or the trial build of 1.5
(build 11), installed beside the app under a name of its own, where it says so. It is not a record: only your own
check counts.

### CV-20 and CV-22 to CV-24: new in 1.5.3

**viewer-window#9.12: the launch after a force quit**
- Check: open CLEARView Guide and Version History from the Help menu and leave them open for over a minute; then choose
  Apple menu ▸ Force Quit…, select CLEARView and press Force Quit. Open CLEARView again: one viewer window opens with
  the open panel, and no Help window.
- Check: the same with only a viewer window open when you force-quit.
- Check: force-quit after over a minute once more, then drag a folder onto CLEARView's icon: one viewer window opens,
  with that folder and no open panel.

**viewer-window#9.11: the menus follow a window with a sheet**
- Check: open this project in one window, then press ⌘N and leave the new window's open panel up. Click the project's
  window, then the new one, and open the Help menu: CLEAR Command Help isn't in it. Click the project's window: it is.
- Check: have a copy of this project that CLEARView isn't allowed to run open in one window, and a new window beside
  it. In the copy's window, choose Tasks, then Refresh: the question whether to run its command shows. Click the new
  window, then the copy's, with the question still up: the Help menu holds CLEAR Command Help. Click Cancel.

**viewer-window#12.16: Find in Project… with the sidebar hidden**
- Check: with the sidebar on Files, hide it with the toolbar's button, press ⇧⌘F and type abc at once: the sidebar
  shows its Search section with abc in the field.
- Check: hide the sidebar again, now on Search, press ⇧⌘F and type xyz: xyz takes abc's place in the field.

**help#1.5 (was #1.4): the Help menu**
- Check: as help#1.5 under Help below.

**help#2.11 (was #2.6): every shortcut listed**
- Check: as help#2.11 under Help below.

### CV-19: new in 1.5.2

For these, make a clone of this project with three linked worktrees: two on branches of their own, one of them
under `.claude/worktrees`, and one made from the clone's newest commit with `clear/rules.md` then removed, so that it
isn't a CLEAR project (delete `~/Desktop/WorktreeDemo*` afterwards, and in `~/Desktop/WorktreeDemo` run
`git worktree prune`):

```bash
git clone -q "$PWD" ~/Desktop/WorktreeDemo && cd ~/Desktop/WorktreeDemo && git worktree add -q ../WorktreeDemo-fix -b fix && git worktree add -q .claude/worktrees/agent-1a2b -b claude/agent-1a2b && git worktree add -q --detach ../WorktreeDemo-old && rm ../WorktreeDemo-old/clear/rules.md && cd -
```

**viewer-window#18.3: File ▸ Open Worktree**
- Check: open `~/Desktop/WorktreeDemo`. File ▸ Open Worktree, after Open…, lists "WorktreeDemo — develop"
  (the branch this checkout had checked out), ticked; a line; then "WorktreeDemo-fix — fix",
  "WorktreeDemo-old — detached at" its commit and "agent-1a2b — claude/agent-1a2b", in the order of their paths. Each item's help tag is its folder's path.
- Check: choose "WorktreeDemo-fix — fix": a new window opens on that folder, its subtitle starting "fix", and the
  first window is as it was. Choosing the ticked item opens nothing.
- Check: in Terminal, `git -C ~/Desktop/WorktreeDemo worktree add -q ../WorktreeDemo-new -b new`, then come back to
  the window: the submenu lists "WorktreeDemo-new — new" too. Move `~/Desktop/WorktreeDemo-new` to the Trash and come
  back: its item is dimmed and ends "(missing)", and choosing it opens nothing.
- Check: open a folder that holds no `.git`, such as `docs`, or a single file: Open Worktree is dimmed.

**viewer-window#18.5: the line at the foot of the sidebar**
- Check: in `~/Desktop/WorktreeDemo`'s window, the sidebar ends with a hairline and a line holding a branch symbol and
  the clone's branch, in grey, under Files, Evidence, Tasks and Search alike; its help tag is "Open a worktree of
  this repository". Click it: it lists the same worktrees as File ▸ Open Worktree, the clone's ticked; choose
  "WorktreeDemo-fix — fix": a new window opens, whose line says "fix".
- Check: open enough folders in Files that the list is longer than the sidebar, and scroll it to any place: no row
  shows on or behind the line, and the arrow keys never select it.
- Check: with `docs` open, the sidebar ends with its list, and shows no such line.

**viewer-window#18.7: whose Evidence and Tasks a worktree shows**
- Check: choose "WorktreeDemo-old — detached at …" in Open Worktree. Its pill holds four symbols. Choose Evidence,
  then Tasks: each starts with "From WorktreeDemo — develop" (its branch), in grey, cut in the middle when
  the sidebar is narrow, and an Open button whose help tag is the clone's path, above the clone's specs and tasks.
  Click Open: a window on `~/Desktop/WorktreeDemo` opens, with no such line.
- Check: open `.claude/worktrees/agent-1a2b` (made from the clone's newest commit, so a CLEAR project): its own
  Evidence and Tasks show, with no such line.

**viewer-window#18.8: they are for reading**
- Check: in `WorktreeDemo-old`'s window, click a spec, a clause and a test in Evidence, ⌘-click and double-click
  one, and select one with the arrow keys and Return: rows open, close and are selected, but nothing changes in the
  tab. In Tasks, click a task, ⌘-click it, double-click it and Control-click it: nothing changes in the tab, and no
  shortcut menu shows.
- Check: Tasks' line says how current the list is, with no Refresh button. No task shows Approve…, Passed…,
  Failed…, Sign…, Run… or an eye; a task with a command keeps its copy button. CLEARView never asks to let it run the
  project's `clear`. Without a list in the clone, the section says "Open the main checkout to list what remains to
  be done".
- Check: in the clone's own window, opened with Open, each of these works as before.

**viewer-window#5.15: the sidebar's heading**
- Check: as viewer-window#5.15 under "The sidebar and the project search" below, with `~/Desktop/WorktreeDemo` and
  its worktrees: each window's title and sidebar heading read "WorktreeDemo", and the subtitle starts with its
  branch.

**viewer-window#12.15: Files, Evidence, Tasks and Search**
- Check: as viewer-window#12.15 under the sidebar below, and in `WorktreeDemo-old`'s window: choose Tasks, then in
  Terminal `rm ~/Desktop/WorktreeDemo/clear/rules.md` and come back to the window: the pill holds two symbols again,
  and the sidebar shows Files. Restore the file with `git -C ~/Desktop/WorktreeDemo checkout clear/rules.md`.

### CV-18: new in 1.5.1

**help#5.1: CLEAR Command Help shows only for a CLEAR project**
- Check: with this project open in the window in front, the Help menu holds CLEAR Command Help between What is
  CLEAR? and Version History. Choose File ▸ New Window, with no folder open, and open the Help menu again: it isn't
  there. Open a folder that isn't a CLEAR project, such as `docs`: it isn't there either.
- Check: back in this project's window, choose CLEAR Command Help twice, also with its window behind others: one
  window, brought to the front.
- Seen: in the trial build of 1.5.1 on 2026-12-13, installed as CLEARView Trial CV-18, the item showed with this
  project in front and was missing with an empty New Window in front. A folder that isn't a CLEAR project was not
  tried.

**help#5.2: the CLEAR Command window**
- Check: its title is "CLEAR Command — CLEARView", or the project's folder name. With the project not allowed, its
  status line says the project's command isn't allowed and every command is listed. Allow the project in Tasks: the
  page then says how many subcommands the command offers, and lists only those.
- Check: click `check-pr` in a table: the page scrolls to its section. Click Back to top: it returns to the title.
  View ▸ Zoom In and Zoom Out change the page's size, and Dark Mode its colours.
- Check: open another CLEAR project in a second window and bring it to the front: the CLEAR Command window shows that
  project.
- Seen: in the trial build, the not-allowed and allowed pages showed ("offers 16 subcommands"; examples, matrix and
  qualify listed as not in this project's command), a table link scrolled to check-pr, Back to top returned, and Zoom
  In enlarged the page. A second project was not tried.

**help#1.5 (then #1.4): the Help menu**
- Check: as help#1.5 under Help below.

**markdown-view#4.3: web links**
- Check: as markdown-view#4.3 under Links and the page below.

### CV-17: new in 1.5.1

**viewer-window#15.21: the Evidence list's selected row**
- Check: choose Evidence, open a spec, and click a clause whose result is PASS and that says "By hand": its row is
  marked by a light tint of the accent colour, with its ID and statement in the primary colour, PASS in green and "By
  hand" in grey, none of them white. Click in the page: the tint turns grey. Click a spec's row and a test's row: each
  is tinted in the same way.
- Seen: in the trial build of 1.5.1 on 2026-12-13, installed beside the app as CLEARView Trial, a selected clause row
  showed a light coral tint with PASS in green, and the tint turned grey after a click in the page.

### CV-16: new in 1.5

These nine checks are new in 1.5, and only a person makes them: six here, and #16.18, #16.19 and #16.20, which take
the place of #16.2, #16.12 and #16.14, under "Tasks" below. Your other checks for 1.5 are those that `clear/bin/clear
todo` draws from the auditor's observations, each under its clause in the sections below. In CLEARView, each check's
sheet shows its steps, as its tests give them.

Make them once the auditor's observations of 1.5 (11) and the reports are committed and `clear/bin/clear todo` lists
your checks, so that CLEARView's own folder shows what they need. For #16.17, also make the TasksDemo of "Tasks"
below, and these two: a clone of this project from before CLEAR 0.5, whose `clear/bin/clear` has no `capabilities`,
and a folder whose `clear/bin/clear` lists neither `todo` nor `approve`, with a list written earlier (delete
`~/Desktop/OldCommandDemo` and `~/Desktop/NoTodoDemo` afterwards):

```bash
git clone -q "$PWD" ~/Desktop/OldCommandDemo && git -C ~/Desktop/OldCommandDemo switch -q -c before-0.5 8326154
```

```bash
d=~/Desktop/NoTodoDemo; mkdir -p "$d/clear/bin" "$d/specs/demo"
printf '# Rules\n' > "$d/clear/rules.md"
printf -- '---\ntier: 3\n---\n# Demo\n\n- [1.1] THE Demo SHALL be.\n' > "$d/specs/demo/requirements.md"
cat > "$d/clear/bin/clear" <<'EOF'
#!/bin/sh
# A demo command that lists what it can do: neither todo nor approve.
if [ "$1" = capabilities ]; then echo '{"format": 1, "subcommands": ["handcheck"]}'; exit 0; fi
echo "clear: no such subcommand here: $1" >&2; exit 2
EOF
chmod +x "$d/clear/bin/clear"
cat > "$d/clear/todo.json" <<'EOF'
{"format": 1, "written_at": "2026-12-10T12:00:00Z", "tasks": [{"id": "gate1 CV-1 demo spec", "for": "person", "kind": "gate1", "spec": "demo", "ticket": "CV-1", "what": "Gate 1 for CV-1 (demo), as spec", "subject": "CV-1 (demo), as spec", "why": "No Gate 1 approval as spec", "command": "clear/bin/clear approve CV-1 --spec demo --as spec --gate 1", "actions": [{"action": "approve", "args": ["approve", "CV-1", "--spec", "demo", "--as", "spec", "--gate", "1"]}]}]}
EOF
git -C "$d" init -q && git -C "$d" add -A && git -C "$d" commit -q -m "A demo whose command lists no todo"
```

**viewer-window#15.19: who checked a clause on the built app**
- Check: in CLEARView's own folder, choose Evidence and open viewer-window. Each clause checked on the built app
  shows, after its result, in grey, "By hand" with a pointing hand where a person checked it, "Observed" with an eye
  where the auditor observed it, or "Waits for a person" with an hourglass, as CV-16's nine do until you record
  them. A clause checked without the app, such as 15.7, shows nothing there.
- Check: hold the pointer over each: "Checked by a person on the built product"; "Observed by the auditor on the
  built product, in specs/viewer-window/observed/1.5-11.md. Click to see the observation."; and "Not checked on the
  built product yet: it waits for a person". The result's own help tag is still the report's notes (#15.3).
- Check: drag the sidebar narrower: each clause's ID stays whole, and its statement is cut first.
- Seen: in the trial build of 1.5 (11) on 2026-12-10, in a demo clone of this project, the rows of 16.4, 16.7 and
  16.9 read "Waits for a person", and kept their IDs whole in a narrow sidebar.

**viewer-window#15.20: an observation**
- Check: click "Observed" in the row of a clause the auditor observed: the current tab shows
  `specs/viewer-window/observed/1.5-11.md` at that clause's heading, such as "1.3 pass", with the find bar shown
  holding it. Open the README again, then ⌘-click "Observed": the file opens in a new tab, at the same heading.
- Seen: not tried yet.

**viewer-window#16.17: asking the command what it can do**
- Check: open `~/Desktop/OldCommandDemo` and choose Tasks. Click Refresh, then Allow: the list is brought up to date,
  and under the line above it shows, in grey, "This project's clear/bin/clear doesn't say what it can do, so
  CLEARView runs it as before.", with the help tag "clear/bin/clear capabilities didn't succeed, as in a command from
  before CLEAR 0.5".
- Check: open `~/Desktop/NoTodoDemo` and choose Tasks: it lists Gate 1 for CV-1 (demo), as spec. Click Refresh, then
  Allow: the line reads "No todo" in grey, with the help tag "This project's clear/bin/clear has no todo, so
  CLEARView can't bring this list up to date"; no alert shows, and the list stays as it was.
- Check: click Approve… under the task, then Approve: the alert "Couldn't carry out the task" says "This project's
  clear/bin/clear has no approve, so CLEARView can't carry out this task.", and the list stays as it was. Open
  `~/Desktop/TasksDemo` with File ▸ Open…: "No todo" is gone.
- Check: in the demo's `clear/bin/clear`, replace `["handcheck"]` with `[]`, open the demo again and click Refresh:
  "No todo" again, as a command that lists no subcommands at all lacks `todo` too.
- Check: in CLEARView's own folder, Refresh and the tasks' actions run as in 1.4.2, with no note under the line.
- Seen: in the trial build of 1.5 (11) on 2026-12-10, the note showed in a clone of main, and "No todo" in a folder
  whose command lists no `todo`.

**viewer-window#16.21: the auditor's observation of a hand check**
- Check: in CLEARView's own folder, choose Tasks. Under Hand checks, each check drawn from the auditor's observations
  shows, after Passed… and Failed…, a plain button with an eye, not filled with a colour, as Run… isn't, whose help
  tag reads "Show the auditor's observation of" and its clause, such as viewer-window#1.3; CV-16's nine show none.
  Click it: the current tab shows the observation file at the clause's heading, with the find bar holding it.
- Check: Control-click the same check: its menu ends with Show Observation, which does the same. With VoiceOver on,
  the button reads "Observation".
- Seen: not tried yet.

**viewer-window#12.14: the pill at the top of the sidebar**
- Check: make a CLEAR project with no specs, with the command below, and open it in CLEARView. Choose Evidence: the
  pill stays at the top of the sidebar, where Files and Tasks put it, and "No Specs" stands in the middle of the
  space under it. Make the window taller and shorter: the pill stays at the top. Delete `~/Desktop/NoSpecsDemo`
  afterwards.
- Check: in CLEARView's own folder, choose each of the four parts in turn: the pill stays at the top.
- Seen: not tried yet.

```bash
mkdir -p ~/Desktop/NoSpecsDemo/clear && printf '# Rules\n' > ~/Desktop/NoSpecsDemo/clear/rules.md
```

**viewer-window#16.22: clicking the selected task**
- Check: in CLEARView's own folder, choose Tasks and click a task, then press Down: the next task is selected, and
  the tab still shows what the click showed. Click the selected task's title: the current tab shows what it is
  about. Open the README in the tab, then click the same task's why, its symbol, and the space beside its title:
  each shows the task again.
- Check: with that task still selected, click its copy button, then one of its action buttons and Cancel in the
  sheet: each does only what the button does, and the tab still shows the README.
- Check: ⌘-click the selected task: it opens in a new tab, and the first tab shows what it showed before.
- Seen: not tried yet.

### Opening

**viewer-window#1.1, #2.1 and #2.2: the open panel**
- Check: at launch with nothing to open, and after File ▸ Open… or ⌘O, the open panel appears.
- Check: it lets you choose one folder or one Markdown file, not several, and not a `.txt` file or an app.
- Check: closing it without choosing leaves the window as it was, and a second File ▸ Open… shows it again.
- Seen: the panel appeared at launch with nothing to open, and Cancel left "No Folder Open". In 1.0 it also
  appeared from File ▸ Open…. Choosing only one item, and which file types can be chosen, were not tried.

**viewer-window#1.2 and #9.8: launched by Finder**
- Check: quit CLEARView, then in Finder drag a folder onto CLEARView in Applications (Finder offers no Open With
  for folders). The folder opens, and the open panel never appears, not even briefly.
- Check: quit CLEARView, then drop two folders on its Dock icon. It opens two windows, one for each folder, and no
  open panel appears.
- Check: with only the CLEARView Guide open, drop a folder on CLEARView's Dock icon. It opens in a new viewer
  window.
- Check: quit CLEARView with two windows open, then open it from Applications. No window comes back: one window
  shows the open panel.
- Seen: a cold `open -a` with one folder opened one window on it, and with two folders two windows, one on each,
  with no open panel. With only the Guide open, a folder handed over with `open -a` opened in a new viewer window.
  After quitting with windows open, a plain launch showed one window with the open panel. In 1.0, a cold `open -a`
  watched every 15 ms showed no panel window at any point.

**viewer-window#1.3, #3.3 and #3.4: the Open… button**
- Check: the button shows under "No Folder Open", "No Markdown Files" and "Can't Open …".
- Check: it does not show under "No File Selected", "Can't Read …" or "Opening …".
- Check: pressing it shows the open panel.
- Seen: the button showed under "No Folder Open". The other messages were not tried.

**viewer-window#3.7: cancelling a slow open**
- Check: open a very large folder, such as your disk's top folder (Macintosh HD) or your home folder. After 5
  seconds, under "Opening …", the window says "CLEARView is looking for Markdown files in every folder inside it. A
  whole disk can take minutes." and shows a Cancel button.
- Check: clicking Cancel at once shows "Can't Open …" with "Opening it was cancelled." and an Open… button, and the
  sidebar stays empty.
- Check: a small folder opens without the note or the Cancel button showing.
- Seen: a test folder of about 500,000 empty folders, handed over with `open -a`, showed only the
  progress message at first. After 5 seconds a note and a Cancel button showed under it, and clicking Cancel at
  once showed a warning message with an Open… button. A folder of 168,000 folders finished opening after about 15
  seconds, and the note and Cancel went with the progress message. The window sat in the Stage Manager strip, so
  the words were not read.

**viewer-window#7.2: the Open command**
- Check: File ▸ Open… has the shortcut ⌘O. Choosing it and pressing ⌘O each show the open panel.
- Seen: the File menu holds New Window, New Tab, Open…, Close Tab and Close Window. In 1.0, File ▸ Open… and ⌘O
  each showed the panel.

**viewer-window#7.3: Finder hands it items**
- Check: drop a folder on CLEARView's Dock icon, and it opens.
- Check: Open With ▸ CLEARView on a `.md` file opens it.
- Check: double-clicking a `.md` file still opens it in its usual app.
- Seen: a folder handed over with `open -a` opened in the front window while it showed "No Folder Open", and in a
  new window while only the Guide was open. The Dock drop, Open With and double-click were not tried.

### Windows

**viewer-window#9.1: several windows, and quitting with the last**
- Check: with two viewer windows open (File ▸ New Window), closing one leaves the other open, and closing it too
  quits CLEARView.
- Check: with one viewer window and the CLEARView Guide open, closing the viewer window leaves CLEARView running
  with the Guide, and closing the Guide too quits it. Do the same with Version History in place of the Guide.
- Check: closing the Guide while a viewer window is open leaves CLEARView running.
- Seen: closing one of two windows left the other open, and closing the only viewer window while the Guide was open
  left CLEARView running with the Guide. Quitting with the last window was not tried in 1.1.

**viewer-window#9.2: New Window**
- Check: ⌘N and File ▸ New Window each open a new viewer window that shows the open panel at once.
- Check: cancelling the panel leaves "No Folder Open" with an Open… button.
- Seen: File ▸ New Window opened a second window with the panel already showing, and Cancel left "No Folder Open"
  with an Open… button. ⌘N was not tried.

**viewer-window#9.4: commands act on the window in front**
- Check: with two windows open, ⌘O shows the open panel in the window in front only, and ⌘T, ⌘F and the other menu
  commands act on the window in front.
- Seen: File ▸ Close Window closed the front one of two windows. The other commands were not tried with two.

**viewer-window#9.5: Close Window**
- Check: with one tab, ⌘W closes the window. With two tabs, ⌘W closes the tab and ⇧⌘W closes the window.
- Check: with the CLEARView Guide in front of a viewer window that has two tabs, ⌘W closes the Guide, and the
  viewer window keeps both tabs. ⇧⌘W closes the Guide too.
- Check: with the Guide in front of a viewer window that has one tab, File ▸ Close Tab isn't dimmed, and choosing
  it closes the Guide.
- Check: File ▸ Close Window is in the File menu.
- Seen: File ▸ Close Window closed the window in front. With the Guide in front of a viewer window with one tab,
  File ▸ Close Tab closed the Guide and left the viewer window open. The shortcuts were not tried.

**viewer-window#9.7: no macOS window tabs**
- Check: the View menu has no Show Tab Bar, the Window menu has no Merge All Windows, and no window shows a tab
  bar of macOS's own.
- Seen: the Window menu had no Merge All Windows or other window-tab items, only CLEARView's own Show Next Tab and
  Show Previous Tab.

**viewer-window#9.9: Open… with only the Guide open**
- Check: open Help ▸ CLEARView Guide, then close every viewer window. File ▸ Open… opens a new viewer window that
  shows the open panel at once, and so does ⌘O.
- Seen: with only the Guide open, after closing both viewer windows with their close buttons, File ▸ Open…
  opened a new viewer window and the open panel. ⌘O was not tried.

**viewer-window#9.10: an item from Finder closes the open panel**
- Check: quit CLEARView, open it from Applications so that its window shows the open panel, then drop a folder on
  its Dock icon. The folder opens in that window, and the open panel goes away.
- Check: in a window showing a folder, press ⌘O, then drop another folder on the Dock icon. It opens in a new
  window, and the first window keeps its open panel.
- Seen: in the window that File ▸ Open… had just opened with the open panel, a folder handed over with
  `open -a` opened, and the panel went away. The same was seen with the panel shown at launch. The second check
  was not tried.

### Tabs

**viewer-window#10.4: opening a file or folder in a new tab**
- Check: ⌘-clicking a file in the sidebar, double-clicking it, and choosing Open in New Tab from its shortcut menu
  (Control-click) each open it in a new tab just after the current one, and make that tab current.
- Check: the same three with a folder each open its page in a new tab.
- Check: after a double-click, the tab that was current shows what it showed before.
- Seen: double-clicking CLAUDE.md while AGENTS.md's tab was current added a CLAUDE.md tab just after it, made it
  current, and left AGENTS.md in the first tab. ⌘-click and the shortcut menu were not tried. With a folder, only
  the call behind the three was tried, in a test window: it opened `docs` in a new tab after the `notes` tab,
  showing `docs`'s page, and made it current.

**viewer-window#10.5 and #10.11: switching tabs**
- Check: scroll a tab halfway down, make another tab current, then the first again: it shows halfway down.
- Check: switching tabs selects the tab's file in the sidebar, opening the folders that hold it and leaving the
  other folders as they are, and scrolls its row into view.
- Seen: switching tabs moved the sidebar's selection to each tab's file. The place in a file was not checked.

**viewer-window#10.8: tab titles show the path**
- Check: open a folder holding two files of the same name in different folders, such as
  `specs/project-files/requirements.md` and `specs/viewer-window/requirements.md`, each in its own tab. Each tab
  shows its folder's name, such as "…/project-files/requirements.md", not just "requirements.md".
- Check: make the window wider, and the titles show more of each path, up to the whole path. Make it narrower, and
  they keep the end of the folder's name, then the file's name alone, cut in the middle only when even that doesn't
  fit.
- Check: a tab showing no file reads "No File".
- Seen: in a test window built from the app's own view code, 1,100 points wide with three tabs, the tabs read
  "README.md", "…/viewer-window/requirements.md" and "…/project-files/requirements.md". At 900 points with four
  tabs, the two requirements.md tabs had room for the name alone, and it was cut to "require…nts.md". The
  installed app's sidebar can't be driven in the background, so these tabs weren't opened there.

**viewer-window#10.9: the tab commands**
- Check: ⌘T adds a tab, ⇧⌘] and ⇧⌘[ move between tabs, and ⌘W closes the current tab while the window has more
  than one. The items are in the File and Window menus and act on the window in front.
- Check: with one tab, File ▸ Close Tab is dimmed, and ⌘W closes the window.
- Seen: File ▸ New Tab added a tab on the same file, Window ▸ Show Next Tab and Show Previous Tab moved between the
  tabs, and File ▸ Close Tab closed the current tab and made the next one current. The shortcuts were not tried.

**viewer-window#10.10: the tab bar**
- Check: with three tabs, the tab bar sits above the document, below the toolbar, and looks like Markdown Studio's
  tabs, which are macOS's own, in flat colours, none of it glass: the tabs on one grey track with a hairline edge,
  each of the same width, filling it, with its title in the middle; the current tab a white pill (in Dark Mode a
  lighter grey one with a bright rim); the other tabs the track's grey, on a darker pill under the pointer; every
  title in black (white in Dark Mode); a thin line between two tabs where neither is current or under the pointer;
  and a round grey + button at the end, with a hairline edge as the track has, its + grey, turning black (white in
  Dark Mode) as the button darkens under the pointer, and the button darker still when pressed.
- Check: the pointer over a tab shows a close button at the tab's start, only while there is more than one tab,
  and clicking it closes that tab. Clicking another tab makes it current, and a tab's help tag is its file's path,
  or its folder's for a folder's page.
- Check: with VoiceOver, each tab reads as its whole path, however much of it shows, and pressing it makes it
  current. Close Tab is among its actions while there is more than one tab, and the + button reads "New Tab".
- Seen: in a test window, in Light and Dark, with four tabs, the second current: the tabs of one width on a grey
  track, the current one a white pill (lighter grey in Dark Mode), the others the track's grey, every title in black
  (white), a line between the third and fourth tabs only, and a round grey + button. In the installed app, the +
  button added two tabs; the three were each 230 points wide and filled the track up to the 28-point + button. The
  pointer, the close button, a click on a tab, the help tags and VoiceOver were not tried.

**viewer-window#10.12: dragging a tab to another place**
- Check: with three tabs, the first current, scroll it halfway down, then drag it along the tab bar past the third.
  It follows the pointer, the other two slide left as it passes them, and it ends last, still current, its page
  scrolled where it was.
- Check: drag a tab that isn't current to another place: it moves there, and the current tab stays current. Drag a
  tab down out of the tab bar and let go: it stays in the bar.
- Check: with VoiceOver and two tabs, the first tab's actions include Move Right and not Move Left, and the
  second's Move Left and not Move Right. Each moves the tab.
- Seen: in 1.2.2 (build 6) on 2026-12-08, on a demo project opened with `open -a`, with the tabs README.md,
  docs/long.md and docs/guide.md, docs/long.md current and scrolled to its Section 27: dragging docs/long.md past
  docs/guide.md put it last, still current, its page still at Section 27. Dragging README.md, not current, to the
  middle moved it there, and docs/long.md stayed current. Dragging a tab down out of the bar left the tabs as they
  were. Those drags took well under a second, so the sliding wasn't seen; a later drag of README.md, held part way
  with full-screen control, showed docs/guide.md moved into the first place, then docs/long.md moved left too, with
  README.md under the pointer; let go, README.md was last and docs/long.md stayed current. VoiceOver was not tried.

**viewer-window#10.13: a tab's shortcut menu**
- Check: Control-click a tab that isn't current. Its menu shows Close Tab, Close Other Tabs and Move Tab to New
  Window, in that order, and the current tab stays current. In a window with one tab, all three are dimmed.
- Check: Close Tab closes that tab. Close Other Tabs closes every other tab, leaving that tab the only one, and
  current.
- Check: with VoiceOver and two tabs, a tab's actions include Close Tab, Close Other Tabs and Move Tab to New
  Window; with one tab, none of them.
- Seen: in 1.2.2 (build 6) on 2026-12-08, Control-clicking README.md, not current, showed Close Tab, Close Other
  Tabs and Move Tab to New Window, in that order and nothing else, and docs/long.md stayed current. In a window with
  one tab, all three were dimmed. Close Other Tabs on docs/guide.md, not current, left it the only tab, current,
  showing its page; Close Tab on the first of two tabs closed it. VoiceOver was not tried.

**viewer-window#10.14: moving a tab to a new window**
- Check: with three tabs, scroll the second halfway down and show its find bar (⌘F), then choose Move Tab to New
  Window from its menu. A new window opens in front on the same folder, showing that tab's file from the top, its
  row selected in the sidebar and its find bar hidden. The first window keeps the other two tabs.
- Check: do the same with a tab showing the page of a folder inside another folder: the new window shows that
  page, with the folder that holds it open in the sidebar.
- Seen: in 1.2.2 (build 6) on 2026-12-08, Move Tab to New Window on README.md, the second of three tabs, opened a
  new window in front on the demo project, showing README.md in one tab with its row selected, and left the first
  window with docs/guide.md and docs/long.md, docs/long.md current. On a tab showing the `specs` folder's page, it
  opened a new window showing that page. Later, Move Tab to New Window on docs/long.md, the second of three tabs,
  scrolled to its Section 4 with its find bar showing, opened a new window in front showing docs/long.md from the
  top, its find bar hidden and its row selected; the first window kept docs/guide.md and README.md, README.md
  current. On a tab showing the page of specs/notes, the new window showed that page, with specs open in the
  sidebar and notes selected.

### The sidebar and the project search

**viewer-window#5.15: the sidebar's rows**
- Check: open a folder. The sidebar shows the window's title as a heading, document rows with a document symbol,
  and closed folder rows with a folder symbol and a disclosure triangle.
- Check: open `~/Personal-iOS/days`, a CLEAR project whose README starts with the heading "README": the window's
  title and the sidebar's heading are both "days", its folder's name. Open a folder that isn't a CLEAR project and
  whose README starts with a heading: the title and heading are that heading.
- Check: open a folder, then another whose first file is different, then select another file. Only that file's
  row is selected, and no row from the first folder shows.
- Seen: the heading "CLEARView", document rows with their symbol, and closed folders with triangles. In 1.0,
  after a second open, the accessibility tree held only the new folder's rows.

**viewer-window#5.9: CLEAR's folders**
- Check: open CLEARView's own folder, a CLEAR project, and open `clear`, `specs`, `specs/policies` and one spec.
  `clear` shows a seal with a check mark, its `deltas` a triangle and its `roles` two people; `docs` a closed book;
  `specs` stacked layers, each spec a clipboard with a list, `specs/policies` a shield, and a spec's `deltas` a
  triangle and `findings` a magnifying glass on text; `vendor` the plain folder icon. Every row is as tall as the
  others.
- Check: open Markdown Studio's folder, a CLEAR project too: `docs/clear-rewrite-notes` shows a note.
- Check: open a folder that has no `clear/rules.md`. Every folder shows the plain folder icon.
- Seen: in a test window, CLEARView's own folder showed these symbols, in light and Dark Mode, each row as tall as
  the others, and Markdown Studio's `docs/clear-rewrite-notes` showed a note. In the installed app, the labels of
  `clear`, `docs`, `specs` and `vendor` were 20, 18, 21 and 16 points high, for four different symbols, and every
  row was 32 points tall. The window sat in the Stage Manager strip, so the symbols themselves were not seen there.

**markdown-view#1.12: the loading page**
- Check: in CLEARView's own folder, choose `README.md`, then `clear/bin/clear`. After a moment the page is empty,
  with a spinner and "Loading clear…" in the middle, not the README; then the script shows.
- Check: choose `clear/VERSION`, then `clear/bin/clear`: within a moment `VERSION` is gone and the empty page shows,
  and it stays until the script appears in its colours; `VERSION` never shows again in between (CV-29).
- Check: choose `README.md` again, then `clear/models.yaml`: each shows with no empty page in between.
- Check: in Dark Mode, the empty page is the page's own dark grey, not white.

**viewer-window#5.17: a file that isn't Markdown**
- Check: in CLEARView's own folder, open `clear`: it lists `VERSION`, `dependencies.yaml`, `models.yaml`,
  `todo.json` and the others beside `rules.md`, and `bin` with `clear` in it; no `.DS_Store`.
- Check: choose `clear/models.yaml`: the page shows the heading models.yaml, the path `clear/models.yaml`, then the
  file's text in a code block in YAML's colours, line for line as in the file.
- Check: choose `clear/bin/clear`: the script shows in Python's colours. Choose `clear/VERSION`: its two lines show
  uncoloured. Choose `clear/todo.json`: JSON's colours.
- Check: with `clear/todo.json` shown, click Refresh in Tasks: the page shows the new list once it's written (5.8).
- Check: ⌘F and type `exact` on `models.yaml`'s page: the match shows in yellow.

**viewer-window#5.13: Show in Finder**
- Check: Control-click a file in the sidebar. Its shortcut menu shows Open in New Tab, a divider, then Show in
  Finder. (macOS may add items of its own, such as Ask Siri.)
- Check: choose Show in Finder. Finder comes to the front showing the file's folder, with the file selected.
  CLEARView's tabs, selected row and open folders stay as they were.
- Check: Control-click a folder and choose Show in Finder. Finder shows it selected in the folder that holds it.
- Seen: in 1.1.2 (build 3) on 2026-12-07, with a folder holding `README.md` and `specs`: the menu showed Ask Siri,
  Open in New Tab, a divider and Show in Finder. For `README.md`, Finder came to the front with a new window of the
  folder, `README.md` selected; for `specs`, Finder brought that window back with `specs` selected. Whether the
  tabs and open folders stayed as they were was not looked at.

**viewer-window#5.16: the arrow keys in the Files list**
- Check: open a folder, click in the page, then click another row in the sidebar. The row shows selected in the
  accent colour, not grey. Press Down, then Up: the file or folder below, then above, is selected and shown in the
  current tab.
- Check: click in the page, then click the row that's already selected, and press Up or Down: the selection moves.
- Check: click a closed folder and press Right: it opens. Press Down: the first file or folder in it is selected and
  shown; for CLEARView's own `clear`, that is `dependencies.yaml`, as its other files are listed now (5.17). Press Left: the folder is selected again and its page shown. Press Left again: it closes.
- Check: Up on the first row, Down on the last, and Left on a file or a closed folder at the top of the tree change
  nothing.
- Check: click in the page, then switch tabs with ⇧⌘]. The sidebar's highlight moves to that tab's file in grey,
  and Down scrolls the page: only a click gives the list the keys.
- Seen: in 1.2.2 (build 6) on 2026-12-08, with a demo CLEAR project holding `README.md`, `clear`, `docs` and
  `specs`: after a click in the page, clicking `docs` showed it in the accent colour and Down selected `specs`;
  clicking the selected `specs` and then Up selected `docs`; Right opened `clear`, Down selected `clear/rules.md`,
  Left selected `clear` and showed its page, and Left closed it; Up and Left on `README.md`, and Down and Left on a
  closed `specs`, changed nothing. After a click in the page, ⇧⌘] moved the highlight to the other tab's folder in
  grey, and Down didn't move it. A double-click still opened a new tab. In a test copy linked as the installed app
  is, a click on a disclosure triangle or below the rows gave the list focus too, and the shortcut menu still
  showed. Before the fix, the clicked row stayed grey and Down scrolled the page.

**viewer-window#12.15: Files, Evidence, Tasks and Search**
- Check: the top of the sidebar shows one pill across its width, as Xcode's navigator bar, of glass on macOS 26 and
  later (on macOS 15, the window's material with a hairline edge), holding a folder symbol and a magnifying glass,
  each in the middle of its half, the chosen one in the accent colour (#D97757, or #E08A6D in Dark Mode) on a grey
  circle and the other black (white in Dark Mode). Choosing Search moves the circle and the colour to the magnifying
  glass, and there is no line under the pill. Their help tags are "Files" and "Search", and VoiceOver reads them so,
  the chosen one as selected. Each new window starts on Files.
- Check: open CLEARView's own folder, a CLEAR project. The pill holds four symbols: the folder, a checkmark in a
  diamond with the help tag "Evidence", a checklist with the help tag "Tasks", then the magnifying glass. Choose
  Tasks, then open a folder that has no `clear/rules.md`, or a single file: the pill holds two symbols again, and
  the sidebar shows Files. A linked worktree that isn't a CLEAR project, of a main checkout that is one, holds the
  four symbols too (see "CV-19: new in 1.5.2" above).
- Seen: in a test window given the app's accent colour, in light and Dark Mode, the pill across the sidebar's top,
  the folder in the accent colour on a grey circle and the magnifying glass black (white in Dark Mode), then the
  circle and the colour on the magnifying glass once Search was chosen, and no line under the pill. The window was
  inactive, so the glass looked flat. In the installed app, the accessibility tree held two buttons, "Files" and
  "Search", side by side across the sidebar's top, 168 points wide each. The window sat in the Stage Manager strip,
  whose thumbnail showed the pill with a warm-coloured folder and a dark magnifying glass, too small to see more. The
  help tags were not hovered. In 1.2.2 (build 6) on 2026-12-08, CLEARView's folder showed three symbols, the middle
  one a checkmark in a diamond, named Files, Evidence and Search in the accessibility tree. In the demo's copy (see
  "Evidence"), with Evidence chosen, opening its `specs` folder from File ▸ Open… left two symbols, with Files shown.

**viewer-window#12.2: Find in Project**
- Check: hide the sidebar and press ⇧⌘F. The sidebar shows, on its Search section, with the cursor in its field.
- Seen: not tried.

**viewer-window#12.3: the search options**
- Check: the field's options menu holds Match Case and Regular Expression, a divider, then Contains, Starts With,
  Whole Word and Ends With, with one chosen.
- Check: its symbol is a filled magnifying glass in a circle while Regular Expression is on, and plain otherwise.
- Check: the field shows a clear button while it holds text.
- Seen: the options menu at the start of the field, and a clear button while it held "pinch". The menu's items
  were not checked.

**viewer-window#12.5: the results**
- Check: each file shows its name, its folder's path and how many matches it holds. Under it, each line shows its
  number and its text on one line, with the matches highlighted.
- Check: an indented line shows without its indent, and a long line whose first match is far in starts with "…"
  shortly before the match.
- Check: with Regular Expression on, type `(`: "Invalid regular expression" shows in red in place of the summary.
- Seen: searching "pinch" showed "38 matches in 5 files", each file with its name, folder and count, and numbered
  lines with "pinch" highlighted. The invalid expression was not tried.

**viewer-window#12.13: a search that runs too long**
- Check: with a folder open and Regular Expression on, type `^+?é` in the search field. About 5 seconds later,
  "Search took too long" shows in red in place of the summary, with no results and no "No matches".

**viewer-window#12.9: lines under their own files**
- Check: make a folder with the three files of 12.9's Example, open it, and type "a" and then "ap" in the search
  field. Under `a.md` shows "3 alpha apple", under `b.md` "3 beta apple", and under `c.md` "4 gamma apple": each
  line under its own file.
- Seen: in a test window, with those three files, "a" and then "ap" showed each file's own line. Before the fix,
  `a.md` showed `b.md`'s "3 beta apple". In the installed app, after "a" and then "p", the lines under `a.md`,
  `b.md` and `c.md` were 70, 64 and 82 points wide, the widths of "alpha apple", "beta apple" and "gamma apple".
  The window sat in the Stage Manager strip, so the words were not read.

**viewer-window#12.10: the arrow keys in the search results**
- Check: search for a word that several files hold. Click in the page, then click a result line. The line shows
  selected in the accent colour, and its file is shown with that match current. Press Down: the row below, a file's
  row or a line, is selected and shown, a file's row at its first match. Press Up: the row above is. Right and Left
  change nothing.
- Check: after a click in the results, click the search field and type. The text goes into the field, which keeps
  the cursor as the results change.
- Seen: in 1.2.2 (build 6) on 2026-12-08, with "demo" searched in the demo project: after a click in the page,
  clicking `rules.md`'s line 3 showed it in the accent colour, with `clear/rules.md` shown and "1 of 1" in its find
  bar; Down selected `guide.md`'s row and showed `docs/guide.md`, and Down again its line 3. Clicking the field and
  typing "x" showed "No matches", and Backspace brought the results back, the cursor staying in the field. In a test
  copy linked as the installed app is, Right and Left changed nothing.

### Evidence

These need a CLEAR project. CLEARView's own folder is one. For #15.4, #15.11 and #15.13, also make a small one, with
a spec whose clause 1.1 has a test and whose clause 1.2 has none, and a Markdown file among its audit fixtures
(delete `~/Desktop/EvidenceDemo` afterwards):

```bash
d=~/Desktop/EvidenceDemo
mkdir -p "$d/clear" "$d/specs/demo" "$d/units/demo/tests/audit/demo" "$d/units/demo/tests/audit/fixtures"
printf '# Rules\n' > "$d/clear/rules.md"
printf -- '---\ntier: 2\nunits: [demo]\n---\n\n# Demo\n\n- [1.1] THE Demo SHALL show a tested clause.\n- [1.2] THE Demo SHALL show an untested clause.\n' > "$d/specs/demo/requirements.md"
printf 'import Testing\n\n// The first clause, checked.\n// clear-clause: demo#1.1\n@Test("demo#1.1: shown")\nfunc shown() {}\n' > "$d/units/demo/tests/audit/demo/DemoTests.swift"
printf '# Notes\n\nA fixture of the audit.\n' > "$d/units/demo/tests/audit/fixtures/notes.md"
```

**viewer-window#15.1: the Evidence list**
- Check: open CLEARView's own folder and choose Evidence. It shows that it's reading, then lists evidence, help,
  markdown-view, project-files, view-options, viewer-window and web-content-safety, each closed.
- Check: open viewer-window: its clauses are listed from 1.1. Open its 5.16: it shows that clause's five tests.
  Choose Files, then Evidence again: viewer-window and 5.16 are still open, and the Files list's folders are as
  they were.
- Check: quit CLEARView, open it on its own folder and choose Evidence. Open evidence and its 1.1, and click 1.1's
  first test. Close evidence, open viewer-window and its 5.16, and scroll down and back up: no row is highlighted,
  and the page still shows the test. Open evidence again: the test is selected again.
- Seen: in 1.2.2 (build 6) on 2026-12-08, CLEARView's folder listed those seven specs, each closed; the reading
  state passed too quickly to see. viewer-window listed its clauses from 1.1, without the superseded 5.3, 5.4 and
  5.7, and 5.14 opened to its tests. After Files and Evidence again, the specs and clauses left open were still
  open, and the Files list's folders were as they had been. After a fix that day, as the third check says, twice
  from a fresh launch: no row was highlighted, the page still showed the test, and opening evidence selected it
  again; before the fix, markdown-view, the row that had taken the test's place, was highlighted after the scroll.
  Closing 1.1 instead, or showing and closing the About window while the test was closed away, also left nothing
  highlighted, and opening the row again selected the test; a click on help meanwhile selected help, as before.

**viewer-window#15.2: Gate 2 states**
- Check: beside viewer-window is its Gate 2 state with its symbol and colour: "Gate 2 current" with a green
  checkmark, "Gate 2 lapsed" with an orange exclamation mark, or "No Gate 2 approval" in grey. Hold the pointer over
  it: the help tag names the ticket, who approved it and the day.
- Check: help, of Tier 3, shows no Gate 2 state.
- Seen: in 1.2.2 (build 6) on 2026-12-08, evidence showed "No Gate 2 approval" in grey, project-files "Gate 2
  current" with a green checkmark, viewer-window and web-content-safety "Gate 2 lapsed" with an orange exclamation
  mark, and help, markdown-view and view-options nothing. viewer-window's help tag named CV-10, the approver and
  the day, then "The evidence has changed since."; project-files' named CV-5. web-content-safety's only Gate 2
  approval is CV-1's, and markdown-view's tests have changed since.

**viewer-window#15.3: each clause's result**
- Check: each clause row shows its ID, the start of its statement on one line, and its result in its colour: PASS
  in green, NOT RUN in orange, FAIL in red, or "No report" in grey. Hold the pointer over a result: the help tag is
  the report's notes for that clause.
- Seen: in 1.2.2 (build 6) on 2026-12-08, viewer-window's clauses showed PASS in green and evidence's "No report"
  in grey, each after its ID and the start of its statement. The help tag on viewer-window 1.1's PASS read "checked
  by hand by" the owner, the day and "(needs app)". No report held a NOT RUN or FAIL to see.

**viewer-window#15.4: clauses with no tests**
- Check: open `~/Desktop/EvidenceDemo` and choose Evidence. Open demo: 1.2's row shows an orange warning triangle
  and "No tests" beside its result, with the help tag "No audit test is tagged with this clause". 1.1's row has no
  flag.
- Seen: in 1.2.2 (build 6) on 2026-12-08, in a copy of the demo in a temporary folder, opened with `open -a`: 1.2
  showed the orange triangle and "No tests", with that help tag, and 1.1 no flag.

**viewer-window#15.5: each test's row**
- Check: in CLEARView's folder, open viewer-window's 5.16. Each test shows its name, and under it in grey "Needs
  app". These tests have no comment of their own.
- Check: in `~/Desktop/EvidenceDemo`, open demo's 1.1. Its test "demo#1.1: shown" shows "The first clause,
  checked." under its name in grey, with no "Needs".
- Check: each test's diamond is centred on the text beside it and starts under its clause's ID, in the accent
  colour; white while its row is selected in the list, and grey while another window is in front.
- Seen: in 1.2.2 (build 6) on 2026-12-08, as the first two checks say, in CLEARView's folder and the demo's copy.
  After the diamond was moved, in CLEARView's folder: the tests of evidence's 1.1 and viewer-window's 5.14 had it
  starting under the clause's ID, centred on the text beside it: between the lines of a two-line name, beside the
  middle line of a three-line one, and between the second and third lines of 5.14's three-line names with "Needs
  app" under them. It was in the accent colour; white on the selected row; and grey, as the specs' symbols were,
  while CLEARView's About window was in front.

**viewer-window#15.6: showing a test**
- Check: click a test of viewer-window's 5.16. The current tab, titled with the file's path, shows
  `ListKeyboardTests.swift` with the test's `func` line highlighted and in view, and the find bar shows its search,
  `func` and the test's function, and "1 of 1".
- Check: click a clause: the tab shows its spec's `requirements.md` with the clause's `[id]` found. Click a spec:
  its `requirements.md`, with the find bar as it was.
- Check: ⌘-click one test, then double-click another: each opens in a new tab.
- Check: click one test of 5.16, then double-click another of 5.16, in the same file. The new tab shows the second
  test. Click the first tab: it shows the first test highlighted, with that test's search in its find bar.
- Seen: in 1.2.2 (build 6) on 2026-12-08, clicking 5.14's first test showed `ListKeyboardTests.swift` with `func
  filesClickThenDownByHand` highlighted and in view, and that search with "1 of 1" in the find bar. Clicking help's
  1.1 showed `specs/help/requirements.md` at "[1.1]", and clicking a spec its `requirements.md` with the find bar as
  it was. A double-click on a test opened it in a new tab. After a click on 5.14's first test, a double-click on its
  second left the first tab at the first test, highlighted, with its search; before a fix that day, that tab kept
  its search but highlighted the second test. ⌘-click wasn't tried: the testing tool's ⌘ doesn't reach the app, in
  the Files list either.

**viewer-window#15.8: a test file's page**
- Check: the page shows the file's name as a heading, its path, "Uses:" with a link to each oracle or fixture file
  it uses, then the whole file in Swift's colours, as a Swift code block in a Markdown file is shown.
- Check: click a "Uses:" link: that file's page shows in the current tab, from the top.
- Seen: in 1.2.2 (build 6) on 2026-12-08, `units/evidence/tests/audit/evidence/ReadOnlyTests.swift` showed its name,
  its path, "Uses: Git.swift, Project.swift, Snapshot.swift, Support.swift" and the file in Swift's colours.
  Clicking Git.swift showed its page from the top in the same tab, with "Uses: Project.swift".
  `ListKeyboardTests.swift`, which uses none of them, showed no "Uses:".

**viewer-window#15.9: Open in Xcode**
- Check: with a test's file shown, the toolbar's last button reads "Open in Xcode", with a hammer. Press it: Xcode
  opens that file.
- Seen: in 1.2.2 (build 6) on 2026-12-08, with a test's file shown, the last button read "Open in Xcode" with a
  hammer. Pressing it brought Xcode to the front, with no alert. Xcode's window wasn't seen.

**viewer-window#15.11: reading the evidence again**
- Check: show Evidence for `~/Desktop/EvidenceDemo`, with demo open. In Terminal, run the command below, then click
  CLEARView's window: 1.2 shows the test "demo#1.2: added", opening to it, and its "No tests" flag is gone.
- Seen: in 1.2.2 (build 6) on 2026-12-08, in the demo's copy, after the command (run on the copy) and a click on
  another CLEARView window and then on the demo's, 1.2 lost its flag and opened to "demo#1.2: added".

```bash
printf '\n// clear-clause: demo#1.2\n@Test("demo#1.2: added")\nfunc added() {}\n' >> ~/Desktop/EvidenceDemo/units/demo/tests/audit/demo/DemoTests.swift
```

**viewer-window#15.12: the arrow keys in the Evidence list**
- Check: click in the page, then on a closed spec in the Evidence list. Press Right: it opens. Press Down: its
  first clause is selected, and its `requirements.md` is shown at that clause. Press Left: the spec is selected
  again.
- Seen: in 1.2.2 (build 6) on 2026-12-08, after a click in the page, clicking help selected it in the accent colour
  and showed its `requirements.md`; Right opened it, Down selected 1.1 and showed it at "[1.1]", "1 of 1", and Left
  selected help again.

**viewer-window#15.13: view-only**
- Check: Control-click a spec, a clause and a test in the Evidence list. No menu appears.
- Check: with a test's file shown, the toolbar offers Open in Xcode and no Edit in Markdown Studio, and nothing in
  the menus changes the file.
- Check: with Markdown Studio installed, open `~/Desktop/EvidenceDemo` and choose Files. Control-click
  `units/demo/tests/audit/fixtures/notes.md`: its menu shows Open in New Tab, a divider and Show in Finder, with no
  Edit in Markdown Studio. Control-click its `fixtures` folder: no Edit All Files in Markdown Studio. Show
  `notes.md`: the toolbar has no Edit in Markdown Studio. Then show `specs/demo/requirements.md`: the button is back.
- Seen: in 1.2.2 (build 6) on 2026-12-08, Control-clicking a spec, a clause and a test showed no menu, and a test's
  file showed Open in Xcode with no Edit in Markdown Studio. In the demo's copy, `notes.md`'s menu and `fixtures`'
  each showed Ask Siri, Open in New Tab, a divider and Show in Finder; `notes.md` shown had no Edit in Markdown
  Studio, and `clear/rules.md` shown had it back.

**viewer-window#15.15: why there are no reports**
- Check: open `~/Desktop/EvidenceDemo`, which has no `.git`, and choose Evidence. Above demo, a grey line reads "No
  git repository", with an info symbol; its help tag says the folder holds no .git, so the list shows no reports or
  approvals. Each clause shows "No report". The line can't be selected, and the arrow keys pass over it.
- Check: run the first command below, then click CLEARView's window: the line reads "No clear-records branch".
- Check: in your checkout, run the second command, open `~/Desktop/CLEARView-worktree` and choose Evidence. If
  CLEARView has had its own folder open since it was launched, the specs show their reports and Gate 2 states with
  no line; if not, an orange line reads "Can't read clear-records", and its help tag says that CLEARView can't open
  the repository that .git names. Then run the third command.
- Check: CLEARView's own folder shows no line.
- Seen: in 1.3 (build 7) on 2026-12-08, in copies of the demo. With no `.git`, a grey line read "No git
  repository", with an info symbol and that help tag; each clause showed "No report", a click on the line selected
  nothing, and ↑ from demo stayed on demo. A copy after `git init` read "No clear-records branch". A linked worktree
  of a scratch repository showed the orange line, its help tag reading "CLEARView can't open the repository that
  .git names, …/.git/worktrees/cv13-linked/."; after the repository's main checkout had been opened in another
  window, the worktree's window read the records when clicked, and showed no line, even once that window had
  closed. A worktree of CLEARView's own repository did the same. CLEARView's own folder showed no line.

```bash
git -C ~/Desktop/EvidenceDemo init -q
```

```bash
git worktree add --detach ~/Desktop/CLEARView-worktree
```

```bash
git worktree remove ~/Desktop/CLEARView-worktree
```

**viewer-window#15.16: a test file's page updates**
- Check: in CLEARView's folder, click a test of viewer-window's 5.16 and scroll the page a little. Add a line to the
  end of `ListKeyboardTests.swift` in Xcode or another editor, and save: within 2 seconds the page shows it, still
  scrolled where it was, with the find bar as it was. Remove the line and save again.
- Seen: in 1.3 (build 7) on 2026-12-08, in a copy of the demo with an 80-test file: with `long40` shown from the
  Evidence list and the page scrolled a little, a line saved above `long41` (written to a new file and renamed over
  the old one, as editors save) showed within about a second, the page still scrolled where it was, the find bar
  still reading `func long40`, 1 of 1. With the file moved away, the page said Can't Read “LongTests.swift”, the
  file's path "doesn't exist."; moved back, it showed the page again, with `func long40` in view.

**evidence#5.1: no program run**
- Check: with CLEARView open on its own folder, open Activity Monitor and choose View ▸ All Processes,
  Hierarchically. Choose Evidence, open several specs and show several test files: CLEARView has no child process,
  git included, while it reads the evidence. To see every program started, however briefly, run
  `sudo eslogger exec > /tmp/exec.json` in Terminal (it needs Full Disk Access) while you do this, stop it with
  Control-C, and check that `grep -c CLEARView.app /tmp/exec.json` prints 0. Leave the Tasks section alone for this
  check: in an allowed project, its Refresh and its actions run the project's `clear/bin/clear` (evidence#7.2,
  viewer-window#16.8).
- Check: open `~/Desktop/TasksDemo` (see "Tasks") before you allow it, or after choosing Don't Run This Project's
  clear, and choose Tasks: the list is read, CLEARView has no child process, and the demo's files and `.git` are as
  they were.
- Seen: not as written, since `eslogger` needs `sudo`. In 1.2.2 (build 6) on 2026-12-08, after the Evidence section
  and several test files were shown, CLEARView had no child process, and its binary imported none of the calls that
  start a program (`posix_spawn`, `fork`, the `exec` calls, `NSTask`). Since 1.4 it imports `posix_spawn`, for the
  Clear_Runner.

### Tasks

These need a CLEAR project with a list and a `clear/bin/clear` of its own. Make a small one with a change in it,
in your checkout of the repository. It gets a copy of your checkout's `clear/bin/clear`, so its approvals and
signatures go on its own `clear-records` branch, and the last line writes its list (delete `~/Desktop/TasksDemo`
afterwards):

```bash
c="$PWD"; d=~/Desktop/TasksDemo
mkdir -p "$d/clear/deltas" "$d/clear/bin" "$d/specs/demo/deltas" "$d/specs/demo/findings" "$d/units/demo/src"
cp "$c/clear/bin/clear" "$d/clear/bin/clear"
printf '# Rules\n' > "$d/clear/rules.md"; cp "$c/clear/VERSION" "$d/clear/VERSION"; printf 'clear/todo.json\n' > "$d/.gitignore"
printf -- '---\ntier: 2\nunits: [demo]\n---\n\n# Demo\n\n- [1.1] THE Demo SHALL show a task.\n' > "$d/specs/demo/requirements.md"
printf '// swift-tools-version: 6.0\nimport PackageDescription\nlet package = Package(name: "Demo", targets: [.target(name: "Demo", dependencies: [], path: "demo/src")])\n' > "$d/units/Package.swift"
printf 'let demo = 1\n' > "$d/units/demo/src/Demo.swift"
git -C "$d" init -q -b main && git -C "$d" add -A && git -C "$d" commit -q -m main && git -C "$d" switch -q -c change
git -C "$d" config clear.role person
printf '# CV-1: add a task\n' > "$d/specs/demo/deltas/CV-1-add.md"
printf '# Findings for CV-1\n' > "$d/specs/demo/findings/CV-1.md"
printf -- '---\nkind: process\nticket: PROC-1\n---\n' > "$d/clear/deltas/PROC-1-demo.md"
(cd "$d" && clear/bin/clear todo)
```

It prints three tasks for you, Gate 1 for CV-1 as spec and as product and Sign PROC-1, and two for an agent, a
report for demo and an answer to demo's findings. Open it with File ▸ Open… or:

```bash
open -a CLEARView ~/Desktop/TasksDemo
```

CLEARView runs nothing in a project until you allow it (#16.10), so check the clauses below up to #16.8 before you
click Refresh in the demo.

**viewer-window#16.20: a section for each kind**
- Check: choose Tasks. It shows "Reading the list…" with a spinning indicator, then the title Gate 1 with 2, and
  under it CV-1 (demo), as spec and CV-1 (demo), as product; then To sign with 1 and PROC-1; then Reports with 1
  and demo; then Findings with 1 and demo, CV-1. No other title shows.
- Check: run the first command below: within 2 seconds only Reports and Observations show, in that order, with A
  report for demo under the first, as that list gives the task no subject, and demo#1.1 under the second, with an
  eye, "Not observed yet" in grey and no button, as only the auditor makes an observation. Run the second: "Nothing
  is outstanding" shows in place of the sections. Run the third: the sidebar says it can't read the list, and why,
  with a Refresh button. Run the fourth to write the list again.
- Check: make a copy of the demo with no `.git`, as a project downloaded from GitHub as a ZIP has none, and open it,
  with the last two commands below. Choose Tasks: under the line, "Open a git clone of the project to list what
  remains to be done" shows in grey, and no list, though the copy's `clear/todo.json` lists the demo's tasks. Keep
  the copy for #16.15 and #16.16, then delete `~/Desktop/TasksDemoNoGit`.
- Seen: in 1.4.1 (9), in a copy of CLEARView's own folder with no `.git` and with its `clear/todo.json`, the line
  said "No git repository", and under it "Open a git clone of the project to list what remains to be done", with
  no list. The rest was not tried.

```bash
printf '{"format": 1, "written_at": "2026-12-08T21:04:05Z", "tasks": [{"id": "r", "for": "agent", "kind": "report", "spec": "demo", "what": "A report for demo", "why": "No report yet"}, {"id": "o", "for": "agent", "kind": "observe", "spec": "demo", "clause": "1.1", "what": "Observation of demo#1.1", "subject": "demo#1.1", "why": "Not observed yet"}]}\n' > ~/Desktop/TasksDemo/clear/todo.json
```

```bash
printf '{"format": 1, "written_at": "2026-12-08T21:04:05Z", "tasks": []}\n' > ~/Desktop/TasksDemo/clear/todo.json
```

```bash
printf '{' > ~/Desktop/TasksDemo/clear/todo.json
```

```bash
(cd ~/Desktop/TasksDemo && clear/bin/clear todo)
```

```bash
cp -R ~/Desktop/TasksDemo ~/Desktop/TasksDemoNoGit && rm -rf ~/Desktop/TasksDemoNoGit/.git
```

```bash
open -a CLEARView ~/Desktop/TasksDemoNoGit
```

**viewer-window#16.18: a task's row**
- Check: under Gate 1, CV-1 (demo), as spec, shows a seal, then that title, under it "No Gate 1 approval as spec"
  in grey, and under that its command, `clear/bin/clear approve CV-1 --spec demo --as spec --gate 1`, on one line in a
  monospaced font, with a copy button. Hold the pointer over the command: its help tag is the whole command.
- Check: drag the sidebar narrower: the command is cut in the middle, with "…" between its start and its end.
- Check: PROC-1 shows a signature, the report a page with a magnifying glass, and the findings a speech bubble with
  an exclamation mark. The findings task, which has no command, shows no command line and no copy button. With the
  first list of #16.20, the observation shows an eye, and the report, which that list gives no subject, its what, A
  report for demo, as its title.
- Seen: in 1.4 (8), in a copy of CLEARView's own folder, each Gate 1 task showed a seal, its title, its reason in
  grey and its command cut in the middle, such as "clear/bin/clea…spec --gate 1", with a copy button.

**viewer-window#16.15: how current the list is**
- Check: the line above the sections reads "Up to date" in grey, with a Refresh button, a circular arrow, at its end,
  whose help tag reads "Refresh the list with clear/bin/clear todo". The line's help tag reads "Written by
  clear/bin/clear todo at" and the time. Click the line: nothing is selected or
  shown. Click the first task and press Up: the selection stays on the first task.
- Check: add a line to `~/Desktop/TasksDemo/specs/demo/requirements.md` in another app and save, then click
  CLEARView's window: the line reads "Out of date" in orange, with the Refresh button, and its help tag says that
  files or branches have changed since the list was written. Run the last command above to write the list again.
- Check: open `~/Desktop/EvidenceDemo` (see "Evidence"), which has no list, and choose Tasks: the line reads "No
  list yet" in grey, with the Refresh button, and under it "Refresh to list what remains to be done".
- Check: while the list is refreshed (#16.9), the line reads "Updating…" in grey, with the help tag "Bringing the
  list up to date with clear/bin/clear todo", and a small spinning indicator in place of the button.
- Check: in `~/Desktop/TasksDemoNoGit` (#16.20), the line reads "No git repository" in grey, after an info symbol,
  with no Refresh button. Its help tag reads "The opened folder holds no .git, so clear/bin/clear can't list what
  remains to be done".
- Seen: in 1.4 (8), in a copy of CLEARView's own folder with no list: "No list yet" with the Refresh button, and
  under it the message. After Refresh and Allow, "Updating…" with a spinning indicator, then "Up to date". In 1.4.1
  (9), in a copy with no `.git`: "No git repository" in grey with that help tag, and no button.

**viewer-window#16.4: copying a command**
- Check: click the copy button of CV-1 (demo), as spec, under Gate 1: it turns into a green checkmark, whose help
  tag is "Copied", for about a second and a half, then back into the copy symbol, and the command beside it doesn't
  move. Paste in Terminal: its whole command.
- Check: Control-click the task and choose Copy Command, then paste: the same command, and the button shows no
  checkmark. The menu also holds Approve….
  Control-click the findings task, which has no command and nothing to carry out: no menu shows.
- Seen: not tried yet.

**viewer-window#16.5: showing a task**
- Check: click Gate 1 for CV-1 (demo), as spec: the current tab shows `specs/demo/deltas/CV-1-add.md`, and the
  sidebar stays on Tasks. Click Sign PROC-1: `clear/deltas/PROC-1-demo.md`; and the findings task:
  `specs/demo/findings/CV-1.md`. Click the report task: the sidebar shows Evidence with demo open, and the tab shows
  `specs/demo/requirements.md`.
- Check: in CLEARView's own folder, choose Tasks. Click a hand check task: its spec's `requirements.md` shows, with
  the clause's `[id]` found in the find bar.
- Check: ⌘-click one task, then double-click another: each opens in a new tab, and the first tab shows what it
  showed before.
- Seen: in 1.4 (8), in a copy of CLEARView's own folder, a click on a hand check of view-options#3.3 showed
  `specs/view-options/requirements.md` with "[3.3]" found, and a click on the viewer-window report task moved the
  sidebar to Evidence with viewer-window open, showing its `requirements.md`.

**viewer-window#16.16: reading the list again**
- Check: with Tasks shown for `~/Desktop/TasksDemo`, run the command below. It answers the demo's findings in its
  delta and writes the list again. Within 2 seconds, with no click in CLEARView, Answer demo's findings for CV-1
  leaves the list.
- Check: once the demo is allowed (#16.10), add a line to its `specs/demo/requirements.md` in another app and save,
  then click CLEARView's window: the line shows "Updating…", then "Up to date", within 5 seconds, with no click on
  Refresh. Click another app and back again: nothing runs, as the list is up to date.
- Check: in `~/Desktop/TasksDemoNoGit` (#16.20), allowed or not, choose Tasks, then click another app and the window
  again, several times: no alert, no "Updating…" and no sheet asking to run the project's clear command shows.
- Check: in the allowed demo, run `chmod -x ~/Desktop/TasksDemo/clear/bin/clear`, add a line to its
  `specs/demo/requirements.md` in another app and save, then click CLEARView's window: the alert "Couldn't refresh
  the Tasks list" shows once. Click OK: it doesn't come back. Click another app and the window again, several
  times: nothing runs, and no alert shows. Click Refresh: the alert shows again; click OK. Run
  `chmod +x ~/Desktop/TasksDemo/clear/bin/clear` and click Refresh: the list shows, Up to date. Add another line to
  the spec, save, and click the window: "Updating…", then "Up to date", with no click on Refresh.
- Seen: in 1.4.1 (9), in a clone of CLEARView's own folder whose `clear/bin/clear` wasn't executable, Refresh and
  then Allow showed the alert once, "clear/bin/clear couldn't be started: Permission denied."; after OK it didn't
  come back, coming back to the window from another ran nothing, and Refresh showed it again. In a copy with no
  `.git`, choosing Tasks showed no alert and no sheet. The rest was not tried.

```bash
(cd ~/Desktop/TasksDemo && printf 'Answers findings/CV-1.md.\n' >> specs/demo/deltas/CV-1-add.md && clear/bin/clear todo)
```

**viewer-window#16.7: the arrow keys and Return**
- Check: click in the page, then on the first task, which is shown as a click shows it. Press Down: the next task
  is selected, and the tab is as it was. Press Down until the last task of Gate 1, then once more: the task under
  To sign is selected, the title passed over. Press Return: the selected task is shown.
- Check: the selected task is marked by a light tint of the accent colour behind its row; its title, reason and
  command keep their colours, and its buttons theirs, none of them white. Click in the page: the tint turns grey.
  Click the task again: it's tinted again.
- Check: press Right and Left: nothing changes. Up on the first task, and Down on the last, stay where they are.
- Check: click in the page, then choose Tasks: Up and Down scroll the page and select no task.
- Seen: not tried yet.

**viewer-window#16.8: what runs**
- Check: note the time `ls -l ~/Desktop/TasksDemo/clear/todo.json` shows. With Activity Monitor showing all
  processes hierarchically, use the Tasks section's other controls: the copy buttons, Copy Command, clicks,
  ⌘-clicks, Return, the arrow keys, and Cancel in a task's sheet. CLEARView starts no program, and `ls -l` shows the
  same time.
- Check: Refresh, once the project is allowed, and a confirmed action start only the project's `clear/bin/clear`,
  shown as Python under CLEARView, and what it runs in turn, such as git or swift.
- Seen: in 1.4 (8), a confirmed Run… started the project's `clear/bin/clear`, as Python under CLEARView in a
  process group of its own, and it ran `swift build` and `swift test`.

**viewer-window#16.9: Refresh**
- Check: in the demo, once allowed, click Refresh: the line shows "Updating…", then "Up to date", with the list.
- Check: run `chmod -x ~/Desktop/TasksDemo/clear/bin/clear`, then click Refresh: an alert titled "Couldn't refresh
  the Tasks list" says that clear/bin/clear couldn't be started: Permission denied. Run
  `chmod +x ~/Desktop/TasksDemo/clear/bin/clear` to put it back.
- Check: open `~/Desktop/EvidenceDemo`, which has no `clear/bin/clear`, choose Tasks, click Refresh, then Allow: the
  alert says that the project has no clear/bin/clear to run. Then Control-click the line and choose Don't Run This
  Project's clear.
- Seen: in 1.4 (8), in a copy of CLEARView's own folder, Refresh and then Allow showed "Updating…", then "Up to
  date" with 18 tasks under Needs you, within about 5 seconds. The alerts were not tried.

**viewer-window#16.10: allowing a project**
- Check: in the demo, before allowing it, click Refresh. A sheet titled "Run this project's clear command?" says
  "CLEARView runs clear/bin/clear in TasksDemo to bring the Tasks list up to date and to carry out the tasks you
  check off. It's a script in the project, so allow it only for a project you trust.", with Allow and Cancel, Cancel
  the default. Press Escape: the sheet closes, and nothing runs. Click Refresh again, then Allow: the list is
  brought up to date.
- Check: quit CLEARView, open the demo again, choose Tasks and click Refresh: it doesn't ask. Control-click the line
  above the sections: its menu holds "Don't Run This Project's clear". Choose it, then click Refresh: it asks again.
  Click Allow.
- Check: click Run… under A report for demo, then Run, and while it runs, Control-click the line and choose Don't
  Run This Project's clear: the run stops, with no alert, and the task shows Run… again. Click Refresh, then
  Allow.
- Seen: in 1.4 (8), in a copy of CLEARView's own folder, the sheet showed that text, naming the folder, with Cancel
  in the accent colour. Escape closed it, and nothing ran; Allow ran the refresh. Don't Run This Project's clear
  emptied the list of allowed folders in CLEARView's settings, and Refresh then asked again. Quitting and opening
  again was not tried.

**viewer-window#16.25: a task's buttons**
- Check: in the demo, CV-1 (demo), as spec, shows Approve… under its command, filled in green; PROC-1 shows Sign…,
  filled in coral, the accent colour; the report Run…, plain; and the findings task none. In CLEARView's own folder,
  a hand check shows Passed… in green and Failed… in red, and a renewal, where `todo` lists one, Renew… in green.
  Control-click a task: its menu holds Copy Command, then the same items.
- Check: while a task's action runs or waits (#16.27), its row and its menu show none of them.
- Seen: in 1.4 (8), in a copy of CLEARView's own folder: Approve… under each Gate 1 task, Passed… and Failed…
  under each hand check, Sign… under Sign PROC-9 and Run… under each report; while one ran or waited, its task
  showed "Running…" or "Waiting…" in their place.

**viewer-window#16.26: the confirmation sheet**
- Check: click Approve… under Gate 1 for CV-1 (demo), as spec. A sheet shows the task's title, "CLEARView will run
  this in TasksDemo. It records your approval.", the command `clear/bin/clear approve CV-1 --spec demo --as spec
  --gate 1` in a monospaced font, and Cancel and Approve, Approve the default, in green. Click Cancel: the sheet
  closes, and the task is as it was.
- Check: in CLEARView's own folder, click Failed… under a hand check: the sheet says that it records that the hand
  check failed, its note field is empty, and Record Failure, in red, is dimmed until you type in it; spaces alone
  leave it dimmed, and its text ends "It also records, in UTC, when this sheet appeared and when you confirm it."
  Press Escape. Passed… shows the note the list gives, empty in a project on CLEAR 0.8, and Record Pass, in green,
  dimmed until you type a note.
- Check: where `todo` lists a renewal, click Renew…: the sheet says "It renews, with one record, the hand checks
  that the finding named in the command clears.", the command `clear/bin/clear renew <spec> --finding <file>`, and
  Renew, the default, in green.
- Check: click Sign… under PROC-1: the sheet says "CLEARView will run this in TasksDemo. It records your approval of
  the delta, and of the files it names, as they are now, with your name, as git's user.name gives it.", and under it,
  in grey, "Not signed yet". Run… under the report says what it does. Sign and Run, each the default, are in the
  accent colour.
- Check: sign PROC-1 and change it, with the first command below, then click Refresh: Sign PROC-1 shows again, and
  under its sheet's text, in grey, "Changed since", your name, "signed it on" and the day.
- Check: in CLEARView's own folder, click Passed… under one of CV-16's checks, such as viewer-window#16.17: under
  "Steps", the steps of its tests, each a paragraph, above the command; "Reading the steps…" shows there until
  they're read. Under a check drawn from the auditor's observations (#16.21), Steps shows "The auditor's
  observation:" and its lines, in a box only as tall as they are. Cancel each.
- Check: in the demo, Control-click the line and choose Don't Run This Project's clear, run the second command below,
  and open the demo again with File ▸ Open…: it gives the demo an observation of 40 lines and a list holding only a
  hand check of demo#1.1 drawn from it. Click Passed… under demo#1.1: under "Steps", "The auditor's observation:" and
  its lines show in a box no taller than about 220 points, a little more than a third of a laptop screen, and scroll
  inside it, from the first line to the 40th; the command, the note field, Cancel and Record Pass stay in view below
  it. Drag across a few words of the lines and press ⌘C, then paste into the note field: it gets those words; typing
  into the lines changes nothing. Click Cancel, run the third command below, then click Refresh and Allow: the demo's
  own list shows again.
- Seen: in 1.4 (8), in a copy of CLEARView's own folder: Approve… showed the title, "CLEARView will run this in
  cv12-demo. It records your approval.", the command and Cancel and Approve, and Cancel closed it. Failed… showed an
  empty note and Record Failure dimmed until a note was typed, and Escape closed it with nothing run. Run… showed
  "It runs the evidence and records the report, which can take a few minutes."

```bash
(cd ~/Desktop/TasksDemo && clear/bin/clear sign clear/deltas/PROC-1-demo.md && printf 'Changed after it was signed.\n' >> clear/deltas/PROC-1-demo.md)
```

```bash
d=~/Desktop/TasksDemo; mkdir -p "$d/specs/demo/observed"
{ printf -- '---\nbuild: 1.5 (11)\n---\n\n## 1.1 pass\n'; for i in $(seq 40); do printf 'Seen: line %s of a long observation.\n' "$i"; done; } > "$d/specs/demo/observed/1.5-11.md"
cat > "$d/clear/todo.json" <<'EOF'
{"format": 1, "written_at": "2026-12-11T07:00:00Z", "tasks": [{"id": "handcheck demo#1.1", "for": "person", "kind": "handcheck", "what": "Hand check of demo#1.1", "subject": "demo#1.1", "why": "Drawn from the auditor's observations", "spec": "demo", "clause": "1.1", "path": "specs/demo/observed/1.5-11.md", "command": "clear/bin/clear handcheck demo#1.1 --result pass --note \"Checked by hand in the running app\"", "actions": [{"action": "pass", "args": ["handcheck", "demo#1.1", "--result", "pass", "--note"], "note": "Checked by hand in the running app"}, {"action": "fail", "args": ["handcheck", "demo#1.1", "--result", "fail", "--note"], "note": ""}]}]}
EOF
```

```bash
rm -r ~/Desktop/TasksDemo/specs/demo/observed
```

**viewer-window#16.27: carrying a task out**
- Check: in the allowed demo, click Approve… under Gate 1 for CV-1 (demo), as spec, then Approve: the task shows
  "Running…" in grey with a small spinning indicator and Stop, then the list without it, within 5 seconds.
- Check: click Run… under A report for demo, then Run: "Running…", then the report task again, with "Its report
  says BLOCKED: Tier 2 clauses without evidence: 1.1", and a new task, Evidence for demo#1.1.
- Check: Control-click the line and choose Don't Run This Project's clear. In Terminal, sign the demo's delta with
  `(cd ~/Desktop/TasksDemo && clear/bin/clear sign clear/deltas/PROC-1-demo.md)`. Back in CLEARView, the line reads
  Out of date and Sign PROC-1 is still listed: click Sign…, then Sign, then Allow. An alert titled "Couldn't carry
  out the task" says that `clear/deltas/PROC-1-demo.md` isn't waiting to be signed, and then the list shows without
  Sign PROC-1.
- Check: in CLEARView's own folder, click Run… under the viewer-window report, then Run. While it runs, click Run…
  under another report, then Run: that task shows "Waiting…". Click Stop: no alert shows, the first task shows Run…
  again, and the second runs. Stop it too. In Activity Monitor, none of their processes is left a few seconds later.
- Check: start a report again and close the window while it runs: its processes go within a few seconds. Open
  CLEARView's own folder again, start a report, and open the demo in the same window with File ▸ Open…: the report's
  processes go within a few seconds, and no alert shows.
- Check: in a project with three hand checks listed, click Passed… on the first, then Record Pass, and do the same on
  the second and third while the first still runs: the second and third show "Waiting…"; each leaves the list as soon
  as its own run ends, and the line shows "Updating…" only once, after the third. In Terminal, `git -C <project>
  show clear-records:<spec>/handchecks/<the newest record>` shows `shown` and `answered` a few seconds apart, the
  second after you clicked Record Pass, in a project on CLEAR 0.8.
- Seen: in 1.4 (8), in a copy of CLEARView's own folder: Run… under the evidence report showed "Running…" with a
  spinning indicator and Stop, and Run… under the help report then showed "Waiting…". Stop ended the first run
  with no alert, its task showed Run… again, and the help report ran. It finished by itself: its report was
  recorded, and the list was written again without it in the same second. Stop on a viewer-window report that was
  running its tests ended `clear`, `swift test` and the test helper within 3 seconds. The failure alert and closing
  the window during a run were not tried.

### Folder pages

**viewer-window#5.10 and #14.1: a folder's page**
- Check: open CLEARView's own folder and click `specs`. The current tab shows its page, titled `specs`: a paragraph
  on what the folder is for, then each spec as a link with the start of its requirements under it. The row is
  selected, the window's subtitle is `specs`, and the folder stays open or closed as it was.
- Check: click `viewer-window` on the page. Its page shows, and `specs` opens in the sidebar with `viewer-window`
  selected. Click `requirements.md` on that page: the file shows.
- Check: open a folder that has no `clear/rules.md` and click a folder in it: its page lists its files, each with
  the opening sentences of its first paragraph, and its folders, with no paragraph before them.
- Seen: in a test window built from the app's own view code, on CLEARView's own folder, selecting `specs` showed its
  page in the tab, titled `specs`, with the paragraph and each spec's opening sentences; the row was selected, the
  subtitle read `specs`, and `specs` stayed closed. The call a click on its `viewer-window` link makes showed that
  page and opened `specs` with `viewer-window` selected, and the one for `requirements.md` showed the file. In a
  folder with no `clear/rules.md`, `notes` listed `b.md`, which holds only code, with no line, and `2026/`, which
  has no README, with "1 file"; `docs` listed `guide.md` with "How to use it. Start with `make`." and `api/` with
  its README's first sentence. Neither had a paragraph before its lists, and each page took under 50 ms. The
  installed app's sidebar can't be driven in the background, so none of this was tried there. In 1.2 (build 4) on
  2026-12-07, with the screen, in a demo folder with no `clear/rules.md`: clicking `specs` showed its page with
  `demo/` and "1 file and 1 folder"; its `demo/` link showed that page and opened `specs` with `demo` selected; the
  page listed `requirements.md` with its first two sentences, its front matter passed over, and its link showed the
  file.

**viewer-window#14.2: a folder's page as a document**
- Check: on a folder's page, zoom in and out, turn Dark Mode on and off, and find a word with ⌘F. The page follows
  each, as a document does.
- Seen: in a test window, the pages showed in Light and in Dark as a file does, with their headings, links and
  code spans styled the same. Zoom and ⌘F were not tried.

**viewer-window#14.5: what CLEAR's folders are for**
- Check: click `clear` in CLEARView's own folder. Its page starts by saying that the project is built under CLEAR,
  then lists `environment.md` and `rules.md`, and the folders `deltas` and `roles`, each with a line under it.
- Seen: in a test window, `clear`'s page began "This project is built under CLEAR: …", then listed those two
  files with their opening sentences, and `deltas/` and `roles/` with the first sentence of what each is for.

### Finding in a tab

**viewer-window#13.9: the Find menu**
- Check: Edit ▸ Find holds, in order: Find… (⌘F), Find Next (⌘G), Find Previous (⇧⌘G), Hide Find Bar, a divider,
  and Find in Project… (⇧⌘F), in place of the standard text-finding items.
- Seen: the submenu held those five items, in that order, again in build 2 after the backward check's fixes. The
  divider and shortcuts were not checked.

**viewer-window#13.2 and #13.4: showing and hiding the find bar**
- Check: ⌘F and the toolbar's Find button each show the find bar with the cursor in its field, and hide it when
  it's shown.
- Check: with the bar shown, clicking Done, pressing Escape in its field, and choosing Edit ▸ Find ▸ Hide Find Bar
  each hide it.
- Seen: not tried. The bar was shown by clicking a project search result.

**viewer-window#13.10 and #13.6: the find bar**
- Check: the bar shows between the tab bar and the document, with an options menu at the start of the field (Match
  Case, Regular Expression, Wrap Around, a divider, Contains, Starts With, Whole Word, Ends With; its symbol
  filled while Regular Expression is on), a clear button while the field holds text, the result at the field's end,
  Previous and Next buttons, and a Done button.
- Check: Previous and Next are dimmed while there are no matches, and their help tags are "Find Previous (⇧⌘G)"
  and "Find Next (⌘G)". Return and ⇧Return in the field move between matches.
- Check: with Regular Expression on, type `(` in the field: an error shows in red at the end of the field.
- Seen: the bar between the tab bar and the document, with the options menu, a clear button, Previous, Next and
  Done. Finding "zoom" and pressing Next showed "2 of 22". The menu's items, the help tags, the keys and the error
  were not tried.

**viewer-window#13.1: nothing kept between launches**
- Check: show the find bar with a query, Match Case on and Whole Word chosen. Quit CLEARView and launch it again:
  the bar is hidden and empty, with Match Case and Regular Expression off, Contains chosen and Wrap Around on.
- Seen: not tried.

**markdown-view#6.9: the colours of the matches**
- Check: find "let" in a Swift code block. The matches are pale yellow, and the current one strong yellow with dark
  text, drawn over the syntax colour of "let", in Light and in Dark Mode.
- Seen: the matches of "zoom" highlighted in yellow in Dark Mode. The colours weren't measured, and a code block
  was not tried.

### The toolbar, zoom and Dark Mode

**viewer-window#11.2: the toolbar**
- Check: the right-hand end of the toolbar holds, left to right: the Dark Mode menu, Zoom Out and Zoom In, Find (a
  magnifying glass with the help tag "Show or hide Find (⌘F)"), then Edit in Markdown Studio.
- Check: in a CLEAR project, click a test in the Evidence list. Open in Xcode, with a hammer, is in Edit in Markdown
  Studio's place.
- Seen: that order. The help tag was not hovered.

**view-options#1.1: one zoom for the app**
- Check: zoom in one window. Every window, the Guide and Version History show the same zoom.
- Check: quit at 150% and launch again: the zoom is still 150%.
- Seen: Zoom In stored 110%, and View ▸ Actual Size 100%. Other windows and a relaunch were not tried.

**view-options#2.5: the View menu's zoom commands**
- Check: the View menu begins with Zoom In (⌘+), Zoom Out (⌘−) and Actual Size (⌘0), always enabled. At 300% and
  70% they leave the zoom where it is.
- Check: ⌘= zooms in too, and the menu shows only one Zoom In item.
- Check: with no viewer window open, only the Guide, the zoom commands still work.
- Seen: the View menu listed Zoom In, Zoom Out, Actual Size, Dark Mode and Enter Full Screen, in that order. View ▸
  Actual Size set the zoom back to 100%. The shortcuts shown, ⌘= and the limits were not tried.

**view-options#2.6: the zoom buttons**
- Check: the toolbar's Zoom Out (small letters) and Zoom In (large letters) buttons have the help tags "Zoom Out
  (⌘−) — currently N%" and "Zoom In (⌘+) — currently N%", which show the new percentage after each change by menu,
  button or pinch.
- Check: Zoom Out is dimmed at 70%, and Zoom In at 300%.
- Seen: Zoom In zoomed the page to 110%. The help tags and the limits were not tried.

**view-options#3.1, #3.3 and #3.4: pinch to zoom**
- Check: pinch on the trackpad over a page, over the Guide and over Version History. The zoom changes in every
  window.
- Check: during the pinch the page grows and shrinks smoothly about your fingers, without the text reflowing, and
  stays inside its own area rather than spreading over the sidebar or the tab bar. When you lift them it settles at
  the new zoom, sharp and in place, with no scaling left over.
- Check: pinch with the pointer over the sidebar. The page grows and shrinks about its edge nearest the pointer.
- Seen: not tried. Pinching needs a trackpad.

**view-options#4.1, #4.4 and #4.5: Dark Mode**
- Check: the toolbar's Dark Mode menu lists On, System Default and Off, with a check beside the current one. Its
  symbol (a moon, a half-filled circle or a sun) and its help tag, such as "Dark Mode: System Default", follow the
  choice.
- Check: View ▸ Dark Mode lists On, System Default and Off in that order, the current one checked, and does what
  the toolbar menu does.
- Check: with two viewer windows, the Guide and an open panel showing, a choice changes all of them at once, the
  pages' colours included.
- Check: with only the Guide open, View ▸ Dark Mode works, and Off turns the Guide light.
- Seen: View ▸ Dark Mode listed On, System Default and Off. On turned the window and its page dark, and System
  Default turned them back. The toolbar menu, the checks and other windows were not tried.

**view-options#4.3: the choice at launch**
- Check: choose On, set System Settings ▸ Appearance to Light, quit CLEARView and launch it again. The first window
  and the open panel appear dark from the start, with no flash of light. Try Off with the system dark as well.
- Seen: not tried.

### Live updates and Markdown Studio

**viewer-window#5.8: live updates**
- Check: open a folder, select a long file and scroll down. Change the file in another app, such as Markdown Studio
  or TextEdit, and save it. Within 2 seconds the page shows the change, still scrolled where it was.
- Seen: in 1.0, an edit saved in Markdown Studio showed in CLEARView, still scrolled where it was. Not tried in 1.1.

**viewer-window#8.8: the Edit in Markdown Studio button**
- Check: with Markdown Studio installed, the right-hand end of the toolbar shows a pencil symbol and the words
  "Edit in Markdown Studio".
- Check: it's dimmed while no file is shown, such as under "No Folder Open" or "Can't Read …", and can be pressed
  while a file is shown.
- Check: in a CLEAR project, click a test in the Evidence list. The button is gone, and Open in Xcode is in its
  place. Click a file in the Files list: the button is back.
- Seen: the button at the right-hand end of the toolbar, with its pencil and words, dimmed under "No Folder Open".
  In 1.2.2 (build 6) on 2026-12-08, showing a test hid it, with Open in Xcode in its place, and showing a spec's
  `requirements.md` brought it back.

**viewer-window#8.2: editing in Markdown Studio**
- Check: open a folder from the open panel, select a file and press the button. Markdown Studio opens the shown file
  and comes to the front, without "Locked" under its name.
- Check: change the file there and save it. CLEARView shows the change.
- Seen: in 1.0, Markdown Studio saved an edit and CLEARView showed it. Not tried in 1.1.

**viewer-window#8.5: Markdown Studio in the sidebar's shortcut menu**
- Check: with Markdown Studio installed, Control-click a file in the sidebar. Its shortcut menu shows Open in New
  Tab, a divider, Show in Finder, then Edit in Markdown Studio.
- Check: Control-click a folder that holds files of its own, such as a spec's folder. The same place shows Edit All
  Files in Markdown Studio. Control-click `specs`, whose files are all in its subfolders: the menu shows Open in
  New Tab, a divider and Show in Finder, and nothing about Markdown Studio.
- Seen: in 1.2.1 (build 5) on 2026-12-08, on a demo project opened with `open -a`, holding `README.md`,
  `docs/guide.md` and `specs/notes` (two files, plus `deltas` and `findings`): `README.md`'s menu showed Ask Siri,
  Open in New Tab, a divider, Show in Finder and Edit in Markdown Studio; `notes` showed Edit All Files in Markdown
  Studio in that place; `specs` showed Ask Siri, Open in New Tab, a divider and Show in Finder only.

**viewer-window#8.6: editing a sidebar file in Markdown Studio**
- Check: show one file, then Control-click another and choose Edit in Markdown Studio. Markdown Studio opens that
  file and comes to the front, without "Locked" under its name. CLEARView's tabs, selected row and open folders
  stay as they were.
- Seen: in 1.2.1 (build 5) on 2026-12-08, with `README.md` shown, Edit in Markdown Studio on `docs/guide.md` opened
  it as a new tab in Markdown Studio (its Open Documents In was New Tab), which came to the front, not Locked.
  CLEARView still showed `README.md` in its one tab, its open folders as they were. The folder came from `open -a`,
  not the open panel.

**viewer-window#8.7: editing a folder's files in Markdown Studio**
- Check: Control-click a spec's folder, such as `specs/viewer-window`, and choose Edit All Files in Markdown
  Studio. Markdown Studio opens its `requirements.md` and comes to the front; none of the files in its `deltas` or
  `findings` open.
- Check: choose it for a `deltas` folder. Every file in it opens in Markdown Studio, each in a tab or a window as
  Markdown Studio's File ▸ Open Documents In setting says.
- Seen: in 1.2.1 (build 5) on 2026-12-08, Edit All Files in Markdown Studio on the demo's `specs/notes` opened
  `design.md` and `requirements.md`, in that order, as two new tabs in Markdown Studio, which came to the front;
  nothing from its `deltas` or `findings` opened. CLEARView's tab, selected row and open folders stayed as they were.

### The window's look

**viewer-window#7.4: the look**
- Check, launching with nothing to open:
  - the window is 1100 × 760 points, and can't be made smaller than 640 × 400;
  - the sidebar is 260 points wide, and resizes between 180 and 420;
  - the folder symbol shows above "No Folder Open";
  - the selected sidebar row is #D97757, or #E08A6D in Dark Mode;
  - the Dock shows the CLEARView icon: frosted glass panes on a coral tile.
- Check: each message shows its symbol:
  - an empty folder: a document with a question mark;
  - "No File Selected": a sidebar;
  - a failed open or read: a warning triangle.
- Seen: the window opened at 1100 × 760 with a 260-point sidebar, and the folder symbol showed above "No Folder
  Open". The size limits, the colours, the Dock and the other symbols were not tried.

### Help

**help#1.5 (was #1.1, then #1.4): the Help menu**
- Check: with a CLEAR project in the window in front, the Help menu holds CLEARView Guide, Markdown Syntax
  Reference, Keyboard Shortcuts, a divider, What is CLEAR?, CLEAR Command Help and Version History, and no CLEARView
  Help item.
- Check: no item has a shortcut beside it, the first time the menu is opened after CLEARView starts and the second.
- Seen: CLEARView Guide, Markdown Syntax Reference, Keyboard Shortcuts, What is CLEAR? and Version History, in
  that order, and no CLEARView Help. The divider was not checked.

**help#1.2 and #2.4: one Guide window, one selection**
- Check: with the Guide open at Links, choose Help ▸ Keyboard Shortcuts: the same window shows it. Choose CLEARView
  Guide, then What is CLEAR?, then Markdown Syntax Reference: the same window shows Welcome, then What is CLEAR?,
  then Syntax Overview. With the Guide closed, each item opens it.
- Check: choose each of the four items several times, also with the Guide behind other windows. There is only
  ever one Guide window, brought to the front.
- Check: pick Tables in the Guide's sidebar, then choose Help ▸ Keyboard Shortcuts: the selection moves to it.
  Close the Guide and choose Help ▸ CLEARView Guide: it shows Welcome.
- Seen: Help ▸ Keyboard Shortcuts opened the Guide at Keyboard Shortcuts, and Help ▸ CLEARView Guide opened it at
  Welcome, each time in one Guide window. The Guide behind other windows was not tried.

**help#1.3: Version History**
- Check: choose Help ▸ Version History: its window opens. With it open behind other windows, choose it again: it
  comes to the front, and there is still one.
- Seen: it opened one Version History window. Choosing it again was not tried.

**help#2.1, #2.2 and #3.1: the Guide window**
- Check: the Guide opens at about 960 × 700 points, with a sidebar 240 points wide that can't be dragged narrower
  than 200, and the selected section beside it.
- Check: the sidebar's first group is Using CLEARView, starting with Welcome and a waving hand, then Opening a
  Folder or File, and so on. The second is Markdown Syntax. Each section shows its symbol and title.
- Check: the sidebar's search field shows the prompt "Search the Guide".
- Seen: the window opened at 960 × 700 with a 240-point sidebar, the two groups in that order, each section with
  its symbol, and the prompt. The narrowest width was not tried.

**help#2.3 and #4.1: read-only pages that follow the zoom and Dark Mode**
- Check: the Guide's text can't be edited or typed into. Zooming (⌘+, ⌘−, ⌘0) and Dark Mode change its page. The
  title bar shows the selected section's title: Welcome at first, then Tables after you pick Tables.
- Check: Version History opens at about 720 × 760, titled Version History. It can't be made smaller than 480 × 400
  or edited, and follows the zoom and Dark Mode.
- Check: Version History's first line says "You're using CLEARView" and the installed copy's version, 1.4.2 (10),
  and 1.4.2 is the first release listed.
- Seen: the Guide's title bar showed each section's title (Welcome, Keyboard Shortcuts, The Sidebar). Version
  History opened at 720 × 760, saying "You're using CLEARView 1.1 (2)". Editing, the zoom, Dark Mode and the
  smallest size were not tried. In 1.2 (build 4) on 2026-12-07, Version History said "You're using CLEARView 1.2
  (4)", with 1.2 first, in Dark Mode.

**help#2.11 (was #2.6): every shortcut listed**
- Check: compare each shortcut of the app's own menu items (File, Edit ▸ Find, View and Window's tab items)
  with the Guide's Keyboard Shortcuts page. None is missing, and each says what it does. ⌘? isn't there. The standard items macOS
  gives every app, such as Hide, Quit, Copy and Minimize, aren't listed.
- Seen: not compared in full. On 2026-12-05 the page listed ⌃⌘S for the sidebar, which no menu gives, and Hide
  and Quit; those rows were removed.

**help#2.7: What is CLEAR?**
- Check: choose Help ▸ What is CLEAR?. The Guide shows What is CLEAR?, selected in the sidebar just above CLEAR
  Projects, and the page ends with links to From SOLID to CLEAR and CLEAR Code Principles.
- Check: click each link. Its page opens in your default browser, and the Guide stays as it was.
- Seen: Help ▸ What is CLEAR? opened the Guide, but in the Stage Manager strip, where its page can't be seen. In a
  test window built from the app's own view code, the section showed in Light and Dark, selected just above CLEAR
  Projects, and ended with the two links. The links were not clicked.

**help#3.2: the search ignores case the same way in every locale**
- Check: quit CLEARView, then launch it in Turkish:

  ```bash
  open -a CLEARView --args -AppleLanguages '(tr)' -AppleLocale tr_TR
  ```

  Open the Guide and search for LINKS: Links and Links & Images are listed, as in English. Paste LİNKS (a capital I
  with a dot, U+0130): neither is listed, as in English. Quit CLEARView afterwards, so it launches in your own
  language again.
- Seen: not tried.

**help#3.3: a search keeps the page**
- Check: show Tables, then type links in the search field. Tables leaves the sidebar, but the page still shows it
  and the title is unchanged. Clear the search: Tables is selected again.
- Check: search for zzz, which matches nothing. The page still shows the selected section. Type and delete text:
  the selection never moves.
- Seen: searching "sidebar" while Keyboard Shortcuts was shown left it out of the sidebar, and the page kept
  showing it.

### Links and the page

**markdown-view#4.3 (was #4.2): web links**
- Check: click an https link in a document. Your default browser opens the address, and nothing else opens.
- Seen: not tried. Claude doesn't click web links.

**web-content-safety#2.1: menus don't navigate**
- Check: right-click in the page and try Reload, Open Link and Go Back, if they're there. The page stays on the same
  document.
- Seen: not tried. Right-clicking needs full-screen control.

**web-content-safety#2.2: no new windows**
- Check: right-click a link in the page. No "Open Link in New Window" works, and no new window appears.
- Seen: not tried.

**web-content-safety#2.4: the context menu**
- Check: right-click a link, an image and plain text. The menu may offer Copy Link and similar commands.
- Check: it offers none of Open Link, Open Link in New Window, Download Linked File, Open Image in New Window,
  Download Image or Reload.
- Check: Control-click a word of plain text: the menu has no Search with Google (CV-28).
- Seen: not tried.

## After the hand checks

1. Record the evidence. This runs every spec's evidence and writes a report for each spec to `clear-records`:

   ```bash
   clear/bin/clear report
   ```

2. Check that each spec is now certified:

   ```bash
   clear/bin/clear status
   ```

3. Read the backward check's findings in `specs/evidence/findings/CV-16.md`, `specs/viewer-window/findings/CV-16.md`
   and `specs/help/findings/CV-16.md`, with the answers at the end of the CV-16 deltas in `specs/evidence/deltas/`,
   `specs/viewer-window/deltas/` and `specs/help/deltas/`. If an answer changes a spec, approve its Gate 1 again
   first, as `clear/bin/clear todo` will ask.

   Then approve Gate 2, the evidence, for each Tier 2 spec:

   ```bash
   clear/bin/clear approve CV-16 --spec evidence --as evidence --gate 2
   ```

   ```bash
   clear/bin/clear approve CV-16 --spec viewer-window --as evidence --gate 2
   ```

   Each of these steps is also a task in CLEARView's Tasks section, with its button.

4. Put the records on GitHub. The hand checks, reports and approvals are all on the `clear-records` branch:

   ```bash
   git push origin clear-records
   ```

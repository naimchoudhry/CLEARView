<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="CLEARView icon">
</p>

<h1 align="center">CLEARView</h1>

<p align="center">
  A native Mac app for reading all the Markdown files in a project in one window: its folders and files in a
  sidebar, and the selected file rendered beside it, the way Markdown Studio's rendered pane shows it.
  Made for CLEAR projects, with their specs, deltas and findings, and just as good for any folder of <code>.md</code> files.
</p>

![CLEARView showing a spec's front matter as a panel above its requirements, beside the project's folders and files, with two files open in tabs and the branch, develop, on the line at the foot of the sidebar](docs/images/main-light.png)

## Demo

https://github.com/user-attachments/assets/3917f9c5-0c3c-4179-8482-6661446e72ce

A 65-second tour: folder pages, a spec with its front matter panel, find in a tab, a clause's evidence and its test,
the Tasks list and a hand check's confirmation sheet, a second tab, searching the project, zoom and Dark Mode, a file
updating by itself when another app changes it, then the branch line at the foot of the sidebar and File ▸ Open
Worktree opening a linked worktree in a new window. ([MP4, 4.2 MB](docs/videos/demo.mp4))

## What's new

### 1.5.6

- **Fixed:** A file that takes a while to draw, such as `clear/bin/clear`, now shows the empty page with "Loading…"
  and a spinner until it appears. Before, the file before it stayed on screen for a second or two.

### 1.5.5

- **The clear folder's files.** In a project's `clear` folder, the sidebar now lists every file, not only Markdown
  ones, and shows each as a page of its text: `VERSION`, the YAML and JSON settings and records, and the CLEAR
  command, `clear/bin/clear`, in Python's colours. Before, only the folder's Markdown files were listed.
- **Loading.** A file that takes a moment to show, such as `clear/bin/clear`, now shows an empty page with
  "Loading…" and a spinner, not the file before it.
- **Fixed:** Control-clicking a word on a page no longer offers Search with Google, which opened your browser.

### 1.5.4

- **Faster hand checks in a row.** When you record several hand checks, or carry out other tasks, one after another,
  the Tasks list is now brought up to date once, after the last, and each task leaves the list as soon as it's done.
  Before, each one waited for the list to be brought up to date after the one before.
- **CLEAR 0.8 tasks.** A renewal in the Tasks list has a Renew… button, in green, which renews with one record the
  hand checks a backward check clears. Recording a hand check in a project on CLEAR 0.8 also records when its sheet
  appeared and when you clicked, and Record Pass, like Record Failure, now waits for your note. The CLEAR Command
  window lists `renew` and CLEAR 0.8's subcommands.

### 1.5.3

- **Every match shows in yellow.** Finding text in a list item with a nested list under it, such as a clause chosen in
  the Tasks or Evidence list, now shows it in yellow. Before, the find bar counted the match and the page scrolled to
  it, but some matches had no colour.
- **The menus follow the window in front.** A window showing the open panel, or another sheet, now counts as the one in
  front as soon as you come back to it, so the menus act on it. Before, they went on acting on the window you came from
  until the panel was closed.
- **The Guide has no shortcut.** Help ▸ CLEARView Guide opens the Guide, and ⌘?, which macOS keeps for itself, no
  longer stands beside it.
- **Find in Project from a hidden sidebar.** With the sidebar hidden, ⇧⌘F now shows the sidebar with the cursor in its
  search field, so you can type at once. Before, the field had to be clicked first.
- **A window after a crash or a force quit.** CLEARView now opens as usual the next time. Before, it opened with no
  window, or with only the Help windows that had been open.

### 1.5.2

- **Open a worktree.** File ▸ Open Worktree lists the worktrees of the opened folder's git repository, its main
  checkout and each linked worktree made with `git worktree add`, such as those agents work in under
  `.claude/worktrees`, by folder and branch, with the window's own ticked. Choose one to open it in a new window. The
  same list is a click away on the line at the foot of the sidebar, which names the window's branch, and the window's
  subtitle now starts with the branch, so two windows on two worktrees can be told apart. The list is read again each
  time you come back to the window.
- **A worktree shows its main checkout's Evidence and Tasks.** A worktree that isn't a CLEAR project, such as one made
  from a commit before the project adopted CLEAR, lists its main checkout's Evidence and Tasks, for reading, under a
  line that says whose they are, with an Open button that opens the main checkout in a window of its own.
- **A CLEAR project is titled with its folder's name.** A CLEAR project's window, and its sidebar's heading, now
  show its folder's name rather than its README's first heading, and a worktree of one shows its main checkout's
  folder's name, so every window of a project has one title and the branch in the subtitle tells them apart.

### 1.5.1

- **CLEAR Command help.** With a CLEAR project open, Help ▸ CLEAR Command Help opens a page about the project's
  `clear/bin/clear`: what it is and how to run it, a table of its commands, each linked to its section, and for each
  what it does, what it changes, who runs it, its options and an example. Once you've allowed the project, it lists
  only what its command offers, as `clear capabilities` says. The page follows the app's zoom and Dark Mode.
- **Links within a document.** A link to a heading in the same document, such as `[Usage](#usage)`, now scrolls to
  it, with headings given the same ids as on GitHub, so a document's table of contents works.
- **An Evidence row you select is easy to read.** The Evidence list now marks the selected spec, clause or test with
  a light tint of the accent colour, as the Tasks list marks its selected task, so PASS stays green and "By hand"
  grey. Before, the row turned the accent colour, and those labels barely showed on it.

### 1.5

- **Asks a project's command what it can do.** Before it runs a project's `clear/bin/clear`, CLEARView now asks it
  `clear capabilities` and runs only what it lists, as CLEAR 0.5 asks of a tool. When it lists no `todo`, the Tasks
  list says "No todo" in place of an alert; when it lacks what a task runs, such as `approve`, an alert says so and
  nothing runs. A command from before CLEAR 0.5, which can't say what it can do, runs as before, with a note under
  the list's line.
- **The auditor's observations.** Under CLEAR 0.5 the auditor checks some clauses on the built app and writes down
  what it did and saw. The Tasks list shows those it has still to observe under Observations, with nothing for you to
  do, and a hand check drawn from them shows an eye that opens the observation.
- **A hand check's steps.** Passed… and Failed… now show what to do, under Steps: the auditor's observation, or the
  steps of the tests that wait for the check.
- **Who checked a clause on the built app.** In the Evidence list, a clause checked on the built app says "By hand",
  "Observed" or "Waits for a person" after its result; click "Observed" to see the observation.
- **Sign… says what it records.** Its sheet says that signing records your approval of the delta, and of the files it
  names, as they are now, and, for a delta changed since it was signed, who signed it and when.

### 1.4.2

- **A search that runs too long stops.** With Regular Expression on, a project search whose expression keeps
  matching one line for 5 seconds, as some expressions can for ever, now stops and says "Search took too long" in
  red, where the summary goes. Before, such a search never finished, and kept a processor busy until CLEARView quit.
- **Typing on stops a search at once.** A newer search now stops the one before it at once, even in the middle of
  matching a line. Before, a search caught in a long match ran on after you had typed more, and enough of them
  stopped CLEARView from loading anything else.

### 1.4.1

- **Tasks in a folder with no git repository.** In a folder with no `.git`, such as a project downloaded from GitHub
  as a ZIP, the Tasks list now says "No git repository", as the Evidence list does, and CLEARView runs nothing there:
  `clear/bin/clear` needs a git clone of the project. Before, it ran `clear/bin/clear`, which stopped with an error.
- **A failed refresh shows its alert once.** When the Tasks list can't be brought up to date, an alert says why, once,
  and the list waits for a click on Refresh before it tries again. Before, closing the alert brought the list up to
  date again, so the same alert came back each time.

### 1.4

- **Tasks, in a CLEAR project.** A new sidebar section, between Evidence and Search, lists what remains to be done,
  as the project's `clear/bin/clear todo` writes it to `clear/todo.json`, grouped by kind: Gate 1, Gate 2, Hand
  checks and To sign, waiting on you, then Reports, Findings and Backlog, waiting on an agent. Each task names what
  it's about, such as `CV-12 (evidence), as spec`, says why it's outstanding and shows the command that clears it,
  with a button to copy it that shows a checkmark once it has, and a click shows the clause, delta or spec it's
  about. A line at the top says whether the list is up to date, or out of date since files or branches changed, with
  a Refresh button.
- **Check tasks off.** Approve… and Passed… in green, Failed… in red, Sign… and Run… under a task carry it out: a
  sheet first shows the exact command and where it will run, with a note field for a hand check, and nothing runs
  until you confirm. CLEARView runs the project's own `clear/bin/clear`, one command at a time and only in a project
  you've allowed, then brings the list up to date. A task shows Running… with a Stop button while its command runs.
- **No App Sandbox.** CLEARView now runs outside the App Sandbox, as `clear/bin/clear` runs git and Python, which
  can't start inside it. It changes no file itself, and runs no program but an allowed project's `clear/bin/clear`.
  Its settings move out of the sandbox's folder with it, so the zoom and Dark Mode start from their defaults once,
  after the update. `install.sh` installs into `~/Applications` for an account that isn't an administrator's.

### 1.3

- **Why there are no reports.** When the Evidence list can't read a project's records, a line above its specs says
  why: "No git repository" or "No clear-records branch" in grey, or "Can't read clear-records" in orange, with the
  reason in its help tag. Before, every clause just showed "No report".
- **Test files update as they're saved.** A test file shown from the Evidence list updates when it's saved, as a
  Markdown file does, so a test edited in Xcode shows its new text where you were reading.
- **Moving a test file's tab.** Move Tab to New Window on a test file that can no longer be read says so in the new
  window, as New Tab does, rather than showing another file.

### 1.2.2

- **Move tabs, and a menu for each tab.** Drag a tab along the tab bar to put it in another place. Control-click a
  tab for Close Tab, Close Other Tabs and Move Tab to New Window, which opens the tab in a window of its own.
- **Arrow keys in the sidebar.** Click a file or folder in the sidebar, then press Up and Down to show the one above
  or below, and Right and Left to open and close a folder. Up and Down step through the project search's results
  too. Before, the keys went to the page.
- **Evidence, in a CLEAR project.** A new sidebar section, between Files and Search, lists each spec's clauses and
  the audit tests tagged with each, for reading before a Gate 2 approval: each spec's Gate 2 state, each clause's
  result in its report on `clear-records`, and a "No tests" flag on each clause that no test checks. Click a test
  to show its file at the test, in Swift's colours, with links to the oracle and fixture files it uses, and Open in
  Xcode to open it there. Click a clause to show its spec at that clause. Evidence is the auditor's, so CLEARView
  only shows it.

### 1.2.1

- **Edit in Markdown Studio from the sidebar.** Control-click a file and choose Edit in Markdown Studio to edit it
  there, or Control-click a folder and choose Edit All Files in Markdown Studio to open every file in it, but none
  in its subfolders. Both are offered while Markdown Studio is installed.

### 1.2

- **Front matter.** A file that starts with front matter, as every CLEAR spec and delta does, shows its fields in a
  panel at the top, names beside values, the way Markdown Studio 2.1 shows them. Before, its lines ran together in
  one heading under a rule. On a folder's page, a file's summary passes over its front matter exactly as the file's
  page does.

### 1.1.2

- **Show in Finder.** Control-click a file or folder in the sidebar and choose Show in Finder to see it in Finder,
  selected in the folder that holds it.

### 1.1

- **Several windows.** File ▸ New Window (⌘N) opens another window, which asks for a folder straight away, so you
  can read several projects side by side.
- **Tabs.** Each window can have several files open at once. A click in the sidebar shows a file in the current tab;
  ⌘-click or double-click opens it in a new tab. The sidebar highlights the current tab's file. Each tab shows as
  much of its file's path as fits, in a tab bar that looks like macOS's own window tabs, as in Markdown Studio: the
  current tab white, the others grey.
- **Search the project.** The sidebar's new Search section finds text in every Markdown file in the folder, listing
  the files and lines that match as you type. Click a line to show it, highlighted. Files and Search sit in a pill
  at the top of the sidebar, as Xcode's navigator bar has its tools.
- **Find in a tab.** ⌘F shows a find bar above the document that highlights every match; ⌘G and ⇧⌘G move between
  them. Both searches offer Match Case, Regular Expression, and Contains, Starts With, Whole Word or Ends With.
- **Zoom and Dark Mode.** Zoom buttons and a Dark Mode menu in the toolbar, as in Markdown Studio, the same commands
  in the View menu, and pinch to zoom on the trackpad.
- **Help.** The CLEARView Guide (⌘?), with a Markdown syntax reference and every keyboard shortcut, and a Version
  History.
- **Large folders.** Opening a very large folder, such as a whole disk, offers Cancel after 5 seconds.
- **CLEAR's folders at a glance.** In a CLEAR project, each of CLEAR's folders has an icon of its own in the
  sidebar: the rules and roles, the docs and notes, the specs, each spec, its deltas and findings, and the policies.
  Its page says what it's for.
- **Folder pages.** Click a folder to see what it holds: each file with the opening sentences of its first
  paragraph, and each folder inside with a line about it, every name a link. In a CLEAR project, the page of each
  of CLEAR's folders first says what it's for.
- **What is CLEAR?** Help ▸ What is CLEAR? explains the way of building software that CLEARView is made for, with
  links to the CLEAR site for the full story.

### 1.0

- First release: open a folder or a single Markdown file, browse its Markdown files in a sidebar of collapsible
  folders, and read each one rendered beside it.
- Hidden folders, such as Kiro's `.kiro` and GitHub's `.github`, are listed with the rest. Only `.git` is left out.
- Edit in Markdown Studio: when it's installed, a toolbar button opens the shown file in Markdown Studio.
- The shown file updates by itself when it changes on disk, and stays scrolled where you were.

## Features

- **A whole project in one window.** Open a folder and the sidebar lists every `.md` and `.markdown` file in it, at
  any depth, inside the folders that lead to it. Hidden files and folders, such as Kiro's `.kiro` folder, are listed
  like any others. In a project's `clear` folder, every file is listed, not only Markdown ones, and a file that isn't
  Markdown shows as a page of its text, coloured for YAML, JSON, Swift, Python and shell scripts. Folders without
  listed files, the `.git` folder, packages (such as `.xcodeproj` and `.app`) and symbolic links are left out.
- **Collapsible folders.** Open and close any folder from its disclosure triangle. In each folder its files come
  first, then its subfolders, each in Finder's name order, so a spec's `requirements.md` sits right above its
  `deltas` and `findings`.
- **Browse from the keyboard.** After a click in the sidebar, Up and Down show the file or folder above or below,
  Right opens a folder, and Left closes it, or from a file goes up to its folder, as in Finder.
- **Show in Finder.** Control-click a file or folder in the sidebar and choose Show in Finder: Finder comes to the
  front showing the folder that holds it, with it selected.
- **CLEAR's folders at a glance.** When the folder is a CLEAR project, one with `clear/rules.md`, CLEAR's folders
  have icons of their own: a seal for `clear` and two people for its `roles`, a book for `docs`, stacked layers for
  `specs`, a clipboard for each spec, a shield for `specs/policies`, a triangle (a delta) for each `deltas` folder,
  a magnifying glass for each `findings` folder, and a note for any folder whose name ends in "notes". Every other
  folder keeps the folder icon.
- **The evidence, clause by clause.** In a CLEAR project the sidebar's Evidence section lists each spec, its clauses
  and the audit tests tagged with each clause, found as `clear/bin/clear` finds them. Each spec shows its Gate 2
  state (current, lapsed since its evidence changed, or none), each clause its result in the spec's newest report on
  the `clear-records` branch, and each clause that no test checks is flagged "No tests". A clause checked on the
  built app says after its result who checked it, "By hand" or "Observed", or whom it waits for, such as "Waits for a
  person"; click "Observed" to see the auditor's observation. A test shows its first comment line, and what it needs
  when it's disabled. Click a test to show its file at the test, in Swift's colours, with links to the oracle and
  fixture files it uses, updated as it's saved; Open in Xcode opens it there. Click a clause to show its spec at that
  clause. When the records can't be read, a line above the specs says why: no git repository, no `clear-records`
  branch, or that it can't be read. The list is read again when you come back to the window. Evidence is the
  auditor's, so CLEARView never changes it, and offers no Edit in Markdown Studio for it.
- **What remains to be done.** In a CLEAR project the sidebar's Tasks section shows the list that `clear/bin/clear
  todo` writes, in a section for each kind: Gate 1 and Gate 2, the approvals that are missing or have lapsed; Hand
  checks to record; To sign, the process deltas to sign; then Reports to write, Observations, the clauses the auditor
  has still to observe on the built app, Findings to answer and Backlog, the clauses with no evidence. A hand check
  drawn from the auditor's observations shows an eye that opens the observation. Each task names what it's about,
  such as `markdown-view#4.2` under Hand checks, and shows why it's outstanding and the command that clears it, cut
  in the middle when it doesn't fit, with a button (and a Copy Command menu item) that copies it for Terminal; the
  button shows a checkmark for a moment once it has. Click a task to show its clause in its spec, its delta or file,
  or its spec in the Evidence list; the task is marked with a light tint. After a click, Up and Down select the task
  above or below and Return shows it. A line above the list says whether it's up to date, worked out from the files
  and branches the command recorded, with a Refresh button that runs the command again; an allowed project's list
  brings itself up to date when you come back to it. In a folder with no `.git`, such as a download from GitHub, the
  line says "No git repository" instead, and nothing runs, as `clear/bin/clear` needs a git clone of the project.
  When the project's command has no `todo`, the line says "No todo"; one from before CLEAR 0.5 runs as before, with a
  note under the line.
- **Check tasks off.** Under each task are buttons for what can be done about it, also in its shortcut menu: Approve…
  for a Gate 1 or Gate 2 approval, Passed… for a hand check and Renew… for hand checks a backward check clears, in
  green, Failed… for a hand check, in red, Sign… for a process delta, in the app's coral, and Run… for a report; the … says that each asks first. Each first shows the
  exact command and where it will run, with a note field and the steps to take for a hand check, and what signing
  records for a process delta, so you still look before you approve; Record Pass and Record Failure wait for your
  note, and in a project on CLEAR 0.8 the sheet also records when it appeared and when you clicked. While the
  command runs, the task shows Running… with Stop, and one waiting its turn Waiting…, as one command runs at a time;
  then the list is brought up to date, and an alert shows the end of the output of a command that failed. Before each
  run CLEARView asks the command what it can do, and runs only what it lists: when it lacks what a task runs, an
  alert says so. CLEARView runs a project's `clear/bin/clear` only once you've allowed that project, which it asks
  the first time; Don't Run This Project's clear, in the shortcut menu of the line above the list, takes it back, and
  stops a command that runs there. Closing the window, or opening another folder in it, stops its command too.
- **Folder pages.** Click a folder in the sidebar to show its page in the current tab: its files, each with the
  opening sentences of its first paragraph (up to about 200 characters), then the folders inside it, each with a
  line from its README, or else what it holds. Every name is a link to the file or folder. In a CLEAR project, the
  page of each of CLEAR's folders first says what it's for, each spec's line is the start of its requirements, and
  one of CLEAR's folders with no README has the first sentence of what it's for.
- **Starts at the first file.** Opening a folder shows the first file in the sidebar in a tab, with its folders
  opened. A very large folder, such as a whole disk, can take a while to open: after 5 seconds CLEARView offers
  Cancel.
- **Several windows.** Each window has its own folder, tabs, sidebar and searches. File ▸ New Window (⌘N) opens
  another one and asks which folder or file to show in it.
- **Worktrees.** File ▸ Open Worktree lists the worktrees of the opened folder's git repository: its main checkout,
  then each linked worktree, as its folder's name and its branch (or "detached at" a commit), with "(missing)" after
  one whose folder is gone. The one the window shows is ticked; choose another to open it in a new window. The line
  at the foot of the sidebar names the window's branch, and a click on it lists the same worktrees. In a worktree
  that isn't a CLEAR project, Evidence and Tasks show its main checkout's, for reading: a line at their top says
  whose they are, with an Open button that opens the main checkout, and nothing runs or opens in a tab there.
- **Tabs, as in Xcode.** A click in the sidebar shows a file, or a folder's page, in the current tab; ⌘-click or
  double-click opens it in a new tab, and File ▸ New Tab (⌘T) opens another tab on the same file. Switching tabs
  highlights that tab's file in the sidebar, and each tab keeps its place in its file. Each tab shows its file's
  path, as much of it as fits, so two `requirements.md` tabs can be told apart. Drag a tab along the tab bar to put
  it in another place, and Control-click it for Close Tab, Close Other Tabs and Move Tab to New Window, as with
  macOS's own window tabs.
- **Search the project.** The sidebar has two sections, as in Xcode, Files and Search, with Evidence and Tasks between
  them in a CLEAR project, chosen with the symbols in the pill at its top, the chosen one in the accent colour on a
  grey circle, as in Xcode's navigator bar. Type in the Search section to find text in every Markdown file in the
  project, as you type: each file that matches is listed with its matching lines and the matches highlighted. Click a
  line to show the file in the current tab with that match picked out, then press Up and Down to step through the
  results.
- **Find in a tab.** ⌘F shows a find bar above the document. Every match is highlighted, the result shows as "2 of
  5", and ⌘G and ⇧⌘G (or Return and ⇧Return) move between matches. The find bar keeps its search when the file
  changes.
- **Search options.** Both searches offer Match Case, Regular Expression, and Contains, Starts With, Whole Word or
  Ends With, as in Markdown Studio; the find bar also has Wrap Around.
- **Zoom.** Zoom Out and Zoom In buttons in the toolbar, View ▸ Zoom In, Zoom Out and Actual Size, and pinch to zoom
  on the trackpad, from 70% to 300%. The zoom applies to every window and is remembered.
- **Dark Mode.** A toolbar menu and View ▸ Dark Mode choose On, Off or System Default for the whole app.
- **The project's name in the title bar.** A CLEAR project is titled with its folder's name, and a linked worktree
  of one with its main checkout's folder's name. Any other folder is named after the first `#` heading in its
  README, or else its Xcode workspace or project, its `Package.swift` or `package.json` name, or the folder's own
  name. The sidebar's heading shows the same title. The branch the folder has checked out and the path of the
  selected file or folder are shown under the name.
- **Single files too.** Open one Markdown file to read it on its own: the sidebar lists just that file, and the
  title bar shows its name.
- **Markdown Studio's rendering.** Documents are converted with Markdown Studio 2.1's converter and styled like its
  rendered pane, in Light and Dark Mode: CommonMark plus GitHub-Flavored Markdown tables, strikethrough, task lists
  and automatic links, with fenced code coloured in Xcode's colours.
- **Front matter as a panel.** The `name: value` lines between two `---` lines at the top of a file, as in every
  CLEAR spec and delta, show as a quiet panel of fields, names beside values, as in Markdown Studio 2.1.
- **Always the latest version.** When the shown file changes on disk, saved from Markdown Studio or any other app,
  CLEARView shows the new version within a second or two, scrolled where you were. Files added to or removed from
  the folder show when you open it again.
- **Links that stay in the project.** Click a link to another Markdown file or a folder in the project to show it in
  the current tab and select it in the sidebar. A link to a heading in the same document, such as `#usage`, scrolls
  to it, with GitHub's heading ids. Web and email links open in your browser or mail app. Images load
  from the project folder, with relative addresses resolved against the document's own folder, from the web over
  HTTPS, or inline as `data:` addresses.
- **Read-only and safe.** CLEARView changes no file itself: in a CLEAR project you allow, only the project's own
  `clear/bin/clear` writes, for a task you check off. Scripts in documents never run, a page can't navigate away or
  open windows, and it can load only the files inside the opened folder.
- **Edit in Markdown Studio.** When Markdown Studio is installed, the Edit in Markdown Studio button at the right of
  the toolbar opens the shown file in it. In the sidebar, Control-click a file and choose Edit in Markdown Studio, or
  a folder and choose Edit All Files in Markdown Studio to open the files in it (not those in its subfolders). Your
  edits show in CLEARView each time you save. In a CLEAR project, the files in a unit's `tests/audit` folder are the
  auditor's evidence, so CLEARView offers none of them to Markdown Studio.
- **Asks what to open.** Started on its own, CLEARView shows the open panel. It also opens folders and Markdown
  files from Finder's Open With menu or dropped on its Dock icon, without becoming the default app for Markdown
  files. Several dropped at once each open in a window of their own.
- **Help built in.** Help ▸ CLEARView Guide explains every feature, with a searchable sidebar, a Markdown
  syntax reference and the keyboard shortcuts. Help ▸ What is CLEAR? explains CLEAR, with links to its site, and
  Help ▸ Version History lists what each release brought. In a CLEAR project, Help ▸ CLEAR Command Help explains
  the project's `clear/bin/clear`, with a linked table of its commands and each one's options.

## Screenshots

**Searching the project**

![The sidebar's Search section listing the lines that match "folder page" in eleven files, with the chosen match picked out in a spec and the find bar showing 3 of 3](docs/images/project-search.png)

| Folder pages | What is CLEAR? |
| --- | --- |
| ![The specs folder's page: what the folder is for, then each spec with a line about it, every name a link](docs/images/folder-page.png) | ![Help ▸ What is CLEAR? in the CLEARView Guide, with the Guide's sidebar of topics](docs/images/what-is-clear.png) |

**Dark Mode**

![CLEARView in Dark Mode, showing the project's README](docs/images/main-dark.png)

## Requirements

- macOS 15 or later
- To check tasks off in a CLEAR project: Python 3 and git, as the Xcode Command Line Tools install them, which the
  project's `clear/bin/clear` runs
- To build: Xcode 26 or later (Swift 6)

## Building and installing

Open `CLEARView.xcodeproj` in Xcode and run the **CLEARView** scheme.

Or build an optimised Release copy and install it in `/Applications` from the command line:

```bash
./install.sh
```

The script builds into `build/`, quits the app if it's running, and moves the new copy into `/Applications` in place
of the old one, so no second copy is left in `build/` for Spotlight to list. It registers it with macOS so Finder,
Spotlight and the Dock pick up the new copy and its icon. Run it again after making changes.

> If your account can't write to `/Applications` (for example an existing copy owned by another user), the script
> uses `sudo` for the move into `/Applications` and asks for your password. An account that isn't an administrator's
> can't use `sudo`, so for one the script installs into `~/Applications` instead, which needs no password; Launchpad
> and Spotlight list the app from there too. Run the script itself without `sudo`, so the `build/` folder stays owned
> by you.

> The app is signed to run locally ("Sign to Run Locally"). To share a build with others without macOS security
> warnings, sign it with a Developer ID certificate and notarize it.

## Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| New window | ⌘N |
| New tab | ⌘T |
| Open a folder or a Markdown file | ⌘O |
| Close the tab | ⌘W |
| Close the window | ⇧⌘W (⌘W with one tab) |
| Show the next tab | ⇧⌘] |
| Show the previous tab | ⇧⌘[ |
| Open a file in a new tab | ⌘-click or double-click it |
| Show the file or folder above or below in the sidebar | ↑ or ↓, after a click in the sidebar |
| Open or close a folder in the sidebar | → or ← |
| Show the search result above or below | ↑ or ↓, after a click in the results |
| Show the evidence row above or below | ↑ or ↓, after a click in the Evidence list |
| Open or close a spec or clause in the Evidence list | → or ← |
| Select the task above or below in the Tasks list | ↑ or ↓, after a click in the Tasks list |
| Show the selected task | Return, in the Tasks list |
| Show or hide the find bar | ⌘F |
| Find the next match | ⌘G, or Return in the find bar |
| Find the previous match | ⇧⌘G, or ⇧Return in the find bar |
| Hide the find bar | Escape |
| Search the project | ⇧⌘F |
| Zoom in | ⌘+ (or ⌘=) |
| Zoom out | ⌘− |
| Actual size | ⌘0 |
| Zoom smoothly | Pinch on the trackpad |

CLEARView quits when its last window closes.

## How it's built

CLEARView is a SwiftUI app. The window is a `NavigationSplitView`: the sidebar is a `List` of the opened folder's
Markdown files, with a `DisclosureGroup` for each folder, and the detail pane is a `WKWebView` showing the selected
file. The page runs Markdown Studio 2.1's `markdown.js` and `syntax.js`, unmodified, under a content security policy
that allows no scripts of the page's own; images are served from the opened folder by a `WKURLSchemeHandler` that
refuses anything outside it. A click in the sidebar gives its list keyboard focus through `@FocusState`, which a
sidebar `List` built with the macOS 27 SDK no longer takes itself, so the arrow keys move through it.

Each window has its own model, and each tab its own page: the tabs' web views stay alive in a `ZStack`, with only the
current one shown, so a tab keeps its place. The window set hands a model to each new window and tracks which window
is in front, for the menu commands. A tab is dragged with a `DragGesture`: the tabs it passes slide aside, and the
model takes the new order when it's let go. Move Tab to New Window has the window set make a model that opens the
same folder or file on the tab's file, and ask for a window for it, as for a folder from Finder.

The find bar searches the page's text in JavaScript and draws its matches with the CSS Custom Highlight API, so the
document's markup never changes. The project search runs off the main actor, reading each listed file and matching
it line by line with `NSRegularExpression`, which reports its progress as it matches: a newer search cancels an
older one, which stops at once, even mid-line, and a regular expression that keeps matching one line for 5 seconds
stops the search, as ICU can otherwise go on for ever. The zoom is the web view's
`pageZoom`, so text reflows rather than scaling as an image; a pinch magnifies the pages as images while it lasts,
then sets the zoom.

The shown file, a Markdown file or a test file, is watched by a Swift task that compares the file's `stat` (device,
inode, size and modification time) twice a second, so a save, an editor's atomic replace, a delete or a move is seen
within a second. The page then swaps in the new text and keeps its scroll offset. The Edit in Markdown Studio button
and the sidebar's menu items find Markdown Studio by its bundle identifier with `NSWorkspace` and ask it to open the
files, a folder's files in one request, as Finder's Open With does. Markdown Studio is sandboxed, and macOS gives it
access to the files it's asked to open, as it does for Open With, so it can save them; CLEARView itself never writes
a file.

The Evidence section is read off the main actor by the evidence unit, which only reads files. It finds the clauses
and the tagged audit tests as `clear/bin/clear` does, and reads the reports and Gate 2 approvals from the
`clear-records` branch in the repository's own object files, loose and packed, inflating them with zlib, so reading
them runs no `git`. A spec's Gate 2 approval is current while it matches the evidence's fingerprint, which the
unit works out as `clear/bin/clear fingerprint` does, with CryptoKit's SHA-1. A test file's page is a Markdown
document the window writes, a heading, its path, its links and its text as a Swift code block, so the page colours
it as it colours Swift in any file; Open in Xcode finds Xcode by its bundle identifier, as for Markdown Studio.

The Tasks section shows what `clear/bin/clear todo` works out, with the functions `clear status` and `clear check-pr`
use, so the app and the checks can't disagree. The command writes the list to `clear/todo.json` with what it read:
the paths it worked from, their fingerprint, and the commits `main` and `clear-records` named. The evidence unit
reads the file as it is and says it's out of date when that fingerprint, worked out again over the same files, or a
branch, read from `refs/heads` or `packed-refs`, has changed. The section watches `clear/todo.json` while it shows,
so the list comes back as soon as the command has run again.

The worktrees are read by the evidence unit from the files git keeps, as `git worktree list` reads them: the opened
folder's `.git`, the repository's `worktrees/<name>/gitdir` files, which say where each linked worktree is, and each
one's `HEAD`, which names its branch or commit. It runs no `git`. The window reads them when a folder opens and each
time it becomes the key window, as agents add worktrees and change branch while the app is open.

Refresh and a task's actions run the project's own `clear/bin/clear` through the evidence unit's runner, which runs
only in a folder the person has allowed, kept by its real path in the app's defaults. It starts the script with
`posix_spawn` in the project's folder, in a process group of its own, with no input, none of the app's open files and
every signal at its default, reading its output and errors together as they come, off the main actor; it won't run a
`clear/bin/clear` that is, or sits in, a link. Stop sends the group SIGTERM, then SIGKILL after 5 seconds, so
whatever the script started ends too. Each window's model runs one command at a time, in the order they were asked
for, and refreshes the list after an action. Each run comes after one of `clear/bin/clear capabilities`, whose answer
the evidence unit reads: the model runs only what it lists, or, when it lists nothing or can't be read, runs as
before. The app runs outside the App Sandbox for this: a sandboxed app's child processes inherit its sandbox, in
which `git`, `python3` and `swift` refuse to start.

### Built under CLEAR

CLEARView follows CLEAR 0.8 (`clear/rules.md`). Each feature has a spec of numbered clauses
(`specs/<feature>/requirements.md`, changed only through deltas in `specs/<feature>/deltas/`) and a unit in the
`units/` Swift package with a narrow contract, an implementation, and audit tests written by an independent auditor
from the spec and contract alone. `app/` only wires the units together. `clear/bin/clear` runs the checks and the
evidence, reports each spec's verdict, and lists what remains to be done (`clear/bin/clear todo`).

```
app/                         App entry, window, menus and wiring (no feature logic)
specs/                       One spec per feature: requirements.md (clauses), deltas/, findings/, observed/
├── project-files/           Which files a folder lists, in what order, the project's name, reading, watching and searching files
├── markdown-view/           Rendering a document: its look, zoom, images, links and finding text
├── viewer-window/           The windows: opening, the sidebar, tabs, the title, both searches, live updates and editing
├── view-options/            The app-wide zoom, pinch to zoom and Dark Mode
├── help/                    The Help menu, the CLEARView Guide and the Version History
├── evidence/                Reading a CLEAR project's evidence: clauses, audit tests, reports, Gate 2 approvals, tasks
└── policies/
    └── web-content-safety/  What the rendered page may never do
units/                       Swift package: one folder per unit, each with contract/, src/ and tests/audit/
├── Package.swift
├── project-files/
├── markdown-view/
├── viewer-window/
├── view-options/
├── help/
└── evidence/
vendor/                      Markdown Studio 2.1's markdown.js and syntax.js, pinned by SHA-256
clear/                       The process: rules.md, roles/, tiers.yaml and the clear command (bin/clear)
Support/                     Info.plist and entitlements
```

To check a spec before relying on it, and to run every spec's evidence:

```bash
clear/bin/clear status
```

```bash
clear/bin/clear evidence
```

The evidence can't run clauses that need the running app, so they are checked on the installed app before a release.
A person checks by hand the ones that the release's changes add or clarify, from the list in
[docs/hand-checks.md](docs/hand-checks.md). The auditor observes the others and writes down what it did and saw, in
`specs/<feature>/observed/`, and in the Tier 2 specs a person also checks a sample of what it observed.
`clear/bin/clear todo` lists both, and `clear/bin/clear status <spec>` says which is which.

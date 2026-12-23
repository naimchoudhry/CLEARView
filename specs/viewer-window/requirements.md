---
clear: 0.5
spec: viewer-window
tier: 2
owners:
  spec: "@naimchoudhry"
  product: "@naimchoudhry"
units: [viewer-window]
evidence: tests/audit/viewer-window/
run: "cd units && swift test --filter 'ViewerWindowAudit'"
setup: none
time_limit: 60
---

# Viewer window

CLEARView's windows. Each has a sidebar that lists the opened folder's Markdown files (project-files) or searches
them, and beside it the window's tabs, each showing a file rendered (markdown-view), or a folder's page, under a
find bar of its own. This spec covers:
- launching, and opening a folder or a single file;
- selecting, and folders opening and closing;
- what a window shows when there is nothing to show, and its title;
- showing a file's changes, and editing files in Markdown Studio;
- the app's windows, a window's tabs, the toolbar, the project search and the find bar;
- folder pages: what a folder holds and, in a CLEAR project, what it is for.
- in a CLEAR project, its audit evidence and what remains to be done.
- the worktrees of the opened folder's git repository, and opening one in a window of its own.

Each window's state is held by its viewer model (`ViewerModeling`), which the window's views show. The app's
windows are held by the window set (`ViewerWindowsModeling`), made by `ViewerWindowEntryPoint.makeWindows`.

Examples drive the model made by
`ViewerWindowEntryPoint.makeModel(scanner:reader:watcher:editor:searcher:revealer:)`, with these under the test's
control: a scanner, a reader, a file watcher, an editor, a searcher and a revealer.
- `makeModel(scanner:reader:watcher:editor:searcher:)` makes one that shows nothing in Finder.
- `makeModel(scanner:reader:watcher:editor:)` makes one that searches nothing and shows nothing in Finder.
- `makeModel(scanner:reader:)` makes one that watches nothing, finds no Markdown Studio, searches nothing and shows
  nothing in Finder.

Phrases used in examples:
- "Opening X" means `open([X])` and waiting for the task it returns.
- "Selecting X" means `select(X)` and waiting likewise.
- "The watcher reports X" means that the sequence the model got from `changes(of:)` for X's URL yields a report,
  and the model has acted on it.
- "The tabs are [a.md, b.md*]" lists the tabs' files and folders in the tab bar's order, `*` marking the current
  tab, and `-` standing for a tab that shows neither.
- "The page" is a finder under the test's control, handed to the model with `pageDidLoad(_:inTab:)`.

Trees are written as in project-files. `/tmp/P` stands for a folder.

Subjects: THE Viewer (a model and its window), THE Window_Set (the app's windows), THE App (CLEARView as a whole).

### Requirement 1: Launch

- [1.1] WHEN the app has finished launching and nothing has been asked to open, THE Viewer SHALL show the open
  panel.
  - Example: a new model, `appDidFinishLaunching()` → `isOpenPanelShown` → true.

- [1.2] WHEN the app is launched to open a folder or a file (from Finder, the Dock or `open`), THE Viewer SHALL open
  it and SHALL not show the open panel.
  - Example: a new model, `open([/tmp/P])` and then, before the scan returns, `appDidFinishLaunching()` →
    `isOpenPanelShown` → false.

- [1.3] WHILE nothing is open, THE Viewer SHALL say so in the detail pane and offer an Open… button.
  - Example: a new model → `detail` is `.message` with title "No Folder Open", text "Choose a folder or a Markdown
    file to view.", and the Open… button.

### Requirement 2: The open panel and opening

- [2.1] THE Viewer's open panel SHALL let the user choose one folder or one Markdown file (project-files#1.1), and
  nothing else.
  - Example: `openPanelContentTypes` → contains `UTType.folder` and the Markdown type `net.daringfireball.markdown`,
    and no type that `.plainText`, `.package` or `.application` conforms to; `openPanelAllowsMultipleSelection` →
    false.

- [2.2] WHEN the user asks to open something (File ▸ Open…, or an Open… button), THE Viewer SHALL show the open
  panel, whatever is open.
  - Example: with `/tmp/P` open, `showOpenPanel()` → `isOpenPanelShown` → true, and `/tmp/P` stays open.

- [2.3] WHEN a folder or a file is opened, THE Viewer SHALL show it in place of whatever was shown before.
  - Example: with `/tmp/A` open, opening `/tmp/B` → the state shows `/tmp/B`'s tree, and the selection is in it.

- [2.4] WHEN asked to open several items at once, THE Viewer SHALL open the first and ignore the rest; asked to
  open none, it SHALL do nothing.
  - Example: `open([/tmp/A, /tmp/B])` → the scanner is asked for `/tmp/A` only.
  - Example: `open([])` → nothing changes.

- [2.5] RETIRED on 2026-12-08 (delta CV-12): the app no longer runs in the App Sandbox (7.7), so an item it opens
  needs no security scope.

### Requirement 3: Opening a folder

- [3.1] WHEN a folder is opened, THE Viewer SHALL show it as loading until its scan finishes, then list the tree in
  the sidebar and select the tree's first file (project-files#2.8).
  - Example: while the scan of `/tmp/P` hasn't returned → `state` is `.loading(/tmp/P)`.
  - Example: the scan returns `README.md`, `specs/a/requirements.md` → `state` is `.open` with that tree, and the
    selection is `README.md`.

- [3.2] WHEN a folder is opened, THE Viewer SHALL start with every folder in the sidebar closed except those that
  hold the selected first file, which are open.
  - Example: first file `specs/a/requirements.md`, with folders `clear`, `specs`, `specs/a` and `specs/b` →
    `expandedFolders` → {`specs`, `specs/a`}.
  - Example: first file `README.md` → `expandedFolders` → {}.

- [3.3] SUPERSEDED by 3.8 on 2026-12-23 (delta CV-27)

- [3.4] WHEN a folder or file can't be opened, THE Viewer SHALL show nothing in the sidebar and say why in the
  detail pane, naming it, with an Open… button.
  - Example: the scan of `/tmp/Locked` throws `.unreadable` → `state` is `.failed(/tmp/Locked, .unreadable)`;
    `detail` is `.message` with title "Can't Open “Locked”", text "CLEARView doesn't have permission to read it.",
    and the Open… button.
  - Example: `.notFound` for `/tmp/Gone` → title "Can't Open “Gone”", text "It no longer exists.".
  - Example: `.notMarkdown` for `/tmp/a.txt` → title "Can't Open “a.txt”", text "It isn't a folder or a Markdown
    file.".
  - Example: `.cancelled` for `/tmp/P`, with no newer open → title "Can't Open “P”", text "Opening it was
    cancelled.".

- [3.5] WHEN something is opened before an earlier open has finished, THE Viewer SHALL cancel the earlier scan and
  show only the newer one's result.
  - Must not: show an earlier open's tree or failure after a newer open, whichever finishes first.
  - Example: open `/tmp/A` (its scan held back), then open `/tmp/B` (returns) → shows `/tmp/B`; when `/tmp/A`'s
    scan then returns, it still shows `/tmp/B`, and `/tmp/A`'s scan was cancelled.

- [3.6] WHILE a folder or file is loading, THE Viewer SHALL list nothing in the sidebar, select nothing, and show a
  progress message in the detail pane naming what is loading.
  - Example: while the scan of `/tmp/P` hasn't returned → selection nil, `expandedFolders` {}, and `detail` is
    `.message` with title "Opening “P”…", text "", and no Open… button.
  - Example: with `/tmp/A` open and `README.md` selected, opening `/tmp/B` (its scan held back) → selection nil,
    `expandedFolders` {}, and the title "Opening “B”…".

- [3.7] WHILE a folder or file has been loading for 5 seconds or more, THE Viewer SHALL offer, under the progress
  message, to cancel opening it. WHEN the user cancels, THE Viewer SHALL cancel the scan and say at once that opening
  was cancelled (3.4).
  - Must not: show the tree or failure of a scan that returns after its open was cancelled.
  - Example: opening `/tmp/P`, its scan held back → `isOpeningSlowly` false; from 5 seconds after the open began →
    true, while `detail` stays the progress message "Opening “P”…"; the scan then returns → `/tmp/P` is open, and
    `isOpeningSlowly` → false.
  - Example: opening `/tmp/P`, its scan held back, then `cancelOpening()` → `/tmp/P`'s scan is cancelled; `state` is
    `.failed(/tmp/P, .cancelled)`, `isOpeningSlowly` false, and `detail` is `.message` with title "Can't Open “P”",
    text "Opening it was cancelled.", and the Open… button. When the scan then returns a tree, nothing changes.
  - Example: with nothing open, or with `/tmp/P` open, `cancelOpening()` → nothing changes.
  - Example: in the running app, opening a disk's top folder, such as Macintosh HD, shows after 5 seconds, under
    "Opening …", the text "CLEARView is looking for Markdown files in every folder inside it. A whole disk can take
    minutes." and a Cancel button. Clicking Cancel shows "Can't Open …" with "Opening it was cancelled.". (Checked
    by hand in the running app.)
  - Decided: 2026-12-06. The owner asked (2026-12-06) for a warning before opening, or a Cancel once opening takes
    longer than about 5 seconds, as opening a disk's top folder scans every folder on it. How long a folder takes
    isn't known until it has been scanned, so CLEARView offers Cancel.

- [3.8] WHEN the opened folder's tree lists no files (project-files#2.17), THE Viewer SHALL select nothing and say so
  in the detail pane, naming the folder by its own name, with an Open… button. WHEN it lists files but no first file,
  as when its only files are the CLEAR folder's (project-files#2.16), THE Viewer SHALL select nothing and ask for a
  file (5.12).
  - Example: opening `/tmp/Empty`, whose scan returns no items → selection nil; `detail` is `.message` with title
    "No Markdown Files", text "Empty has no .md or .markdown files.", and the Open… button.
  - Example: the scan of `/tmp/Empty` returns no items and the name "Tools" (from `Tools.xcodeproj`) → the same
    text, "Empty has no .md or .markdown files."; selecting nil then → the same message.
  - Example: opening `/tmp/P`, whose scan lists `clear` and `clear/VERSION` and no first file → selection nil, and
    `detail` is the message "No File Selected" (5.12).
  - Decided: 2026-12-23 (delta CV-27). 3.3 with "lists no files" for "has no Markdown files", as a folder can now
    list the CLEAR folder's files and no Markdown file.

### Requirement 4: Opening a single file

- [4.1] WHEN a Markdown file is opened, THE Viewer SHALL list just that file in the sidebar and select it, so both
  panes show it.
  - Example: opening `/tmp/P/notes.md`, whose scan returns a single-file tree → selection `notes.md`, and `detail`
    is `.document` with the file's text at path `notes.md`.

### Requirement 5: Sidebar and selection

- [5.1] SUPERSEDED by 5.15 on 2026-12-15 (delta CV-19)

- [5.15] THE Viewer's sidebar SHALL list the opened tree in order (project-files#2.6) under a heading with the
  window's title for the folder (6.5): each folder as a row with a folder icon and a disclosure triangle, and each
  file as a row with a document icon.
  - Example: opening a folder whose tree is named "Markdown Studio" and lists `README.md`, `specs`,
    `specs/a/requirements.md` → the sidebar shows the heading "Markdown Studio", the row `README.md`, and a
    closed folder row `specs`. (Checked by hand in the running app.)
  - Example: opening `/tmp/days`, whose tree is named "README" and lists `clear/rules.md` → the heading "days",
    as the window's title. (Checked by hand in the running app.)
  - Must not: show a row, or a selected row, of a tree opened before.
  - Example: opening a folder whose first file is `AGENTS.md`, then another whose first file is `README.md`, then
    selecting another file → only that file's row is shown selected, and no row shows `AGENTS.md`. (Checked by
    hand in the running app.)

- [5.2] WHEN the user opens or closes a folder in the sidebar, THE Viewer SHALL show or hide what it holds, and
  SHALL keep the folders inside it as they were for when it opens again; a path that isn't a listed folder SHALL
  change nothing.
  - Example: `expandedFolders` {`specs`, `specs/a`}; `setFolder("specs", expanded: false)` → {`specs/a`}; then
    `setFolder("specs", expanded: true)` → {`specs`, `specs/a`}.
  - Example: `setFolder("nope", expanded: true)` or `setFolder("README.md", expanded: true)`, neither a listed
    folder → `expandedFolders` unchanged.

- [5.3] SUPERSEDED by 5.10 on 2026-12-06 (delta CV-5)

- [5.4] SUPERSEDED by 5.11 on 2026-12-06 (delta CV-5)

- [5.5] WHEN the user selects another file before the earlier one has been read, THE Viewer SHALL show only the
  file selected last.
  - Must not: show an earlier file's text after a later selection, whichever read finishes first.
  - Example: select `a.md` (its read held back), then `b.md` (returns "B") → `detail` shows "B"; when `a.md`'s read
    then returns, `detail` still shows "B".

- [5.6] WHEN the selected file can't be read, THE Viewer SHALL say so in the detail pane, naming the file, and leave
  the sidebar as it is.
  - Example: the reader throws `.notFound` for `a.md` → `detail` is `.message` with title "Can't Read “a.md”",
    text "It may have been moved or deleted since the folder was opened.", and no Open… button; the tree and the
    selection are unchanged.
  - Example: `.unreadable` for `a.md` → title "Can't Read “a.md”", text "CLEARView doesn't have permission to read
    it.", and no Open… button.
  - Example: any other error for `a.md` (`.notMarkdown` or `.cancelled`) → the `.notFound` text.

- [5.7] SUPERSEDED by 5.12 on 2026-12-06 (delta CV-5)

- [5.8] WHILE a file is selected, THE Viewer SHALL watch it (project-files, Requirement 6), and WHEN the watcher
  reports that it changed, SHALL read it again and show it as it does when the file is selected (5.3, 5.6), leaving
  the selection, the sidebar and its folders as they are.
  - Must not: watch, read or show a file that is no longer selected, or watch anything while no file is selected.
  - Example: `a.md` selected (the reader returned "one"); the reader now returns "two", and the watcher reports
    `a.md` → `detail` is `.document` with "two" at path `a.md`, and the selection is still `a.md`.
  - Example: `a.md` selected; the reader now throws `.notFound`, and the watcher reports `a.md` → `detail` is the
    message "Can't Read “a.md”" (5.6); the reader then returns "back", and the watcher reports `a.md` again →
    `detail` shows "back".
  - Example: opening `/tmp/P`, whose first file is `README.md` → the model watches `/tmp/P/README.md` only;
    selecting `b.md` → it has stopped watching `README.md` and watches `/tmp/P/b.md`; selecting nil → it watches
    nothing.
  - Example: with `/tmp/A` open and `a.md` selected, opening `/tmp/B` → the model has stopped watching
    `/tmp/A/a.md`.
  - Example: `a.md` selected, then `b.md` (the reader returned "B"); a report for `a.md` then → the reader isn't
    asked for `a.md` again, and `detail` still shows "B".
  - Example: in the running app, a change saved to the shown file by another app shows within 2 seconds, scrolled
    where it was (markdown-view#1.9). (Checked by hand in the running app.)
  - Decided: 2026-12-03. The owner asked (2026-12-03) for the shown file to update as it's edited, such as in
    Markdown Studio (Requirement 8). Only the selected file is watched: the sidebar isn't scanned again when files
    are added or removed.

- [5.9] WHILE the opened tree lists `clear/rules.md`, as a CLEAR project's does, THE Viewer's sidebar SHALL show
  each of CLEAR's folders with a folder icon of its own (5.1), the symbol `folderSymbol` gives: by its path, `clear`
  a seal with a check mark ("checkmark.seal"), `clear/roles` two people ("person.2"), `docs` a closed book
  ("book.closed"), `specs` a stack of layers ("square.stack.3d.up"), `specs/policies` a shield ("shield"), and each
  other folder in `specs` or `specs/policies`, a spec, a clipboard with a list ("list.bullet.clipboard"); else by
  its name: `deltas` a triangle ("triangle") and `findings` a magnifying glass on text ("text.magnifyingglass"),
  each in lower case only, and a name ending in "notes", in any case, a note ("note.text"). Every other folder, and
  every folder of a tree that doesn't list `clear/rules.md`, SHALL keep the plain folder icon ("folder").
  - Example: a tree listing `clear/rules.md`, `clear/deltas/C-1.md`, `clear/roles/builder.md`,
    `docs/hand-checks.md`, `docs/clear-rewrite-notes/a.md`, `specs/policies/web-content-safety/requirements.md`,
    `specs/viewer-window/requirements.md`, `specs/viewer-window/deltas/CV-1-add.md`,
    `specs/viewer-window/findings/CV-5-3.md` and `vendor/README.md` → `folderSymbol` gives "checkmark.seal" for
    `clear`, "triangle" for `clear/deltas` and `specs/viewer-window/deltas`, "person.2" for `clear/roles`,
    "book.closed" for `docs`, "note.text" for `docs/clear-rewrite-notes`, "square.stack.3d.up" for `specs`, "shield"
    for `specs/policies`, "list.bullet.clipboard" for `specs/policies/web-content-safety` and `specs/viewer-window`,
    "text.magnifyingglass" for `specs/viewer-window/findings`, and "folder" for `vendor`.
  - Example: the same tree without `clear/rules.md` → "folder" for every one of its folders.
  - Example: in a tree that lists `clear/rules.md`, `specs/deltas` and `specs/release-notes` →
    "list.bullet.clipboard", as specs: the path decides before the name; `units/a/Notes` → "note.text"; `docs/roles`
    and `units/clear` → "folder".
  - Example: in the running app, opening CLEARView's own folder → the sidebar shows these symbols on `clear`, its
    `deltas` and `roles`, `docs`, `specs`, each spec and its `deltas` and `findings`, and `specs/policies`, and the
    folder icon on `vendor`. (Checked by hand in the running app.)
  - Decided: 2026-12-06. The owner asked (2026-12-06) for a CLEAR project's folders to show what they're for, and
    chose these symbols from a sheet of options. A CLEAR project is told by its `clear/rules.md` alone.

- [5.10] WHEN the user selects a file or a folder in the sidebar, THE Viewer SHALL show it in the current tab: a
  file read (project-files#5.1) at that moment and shown in the detail pane, a folder as its page (Requirement 14).
  Only files and folders the tree lists can be selected.
  - Example: selecting `specs/a/requirements.md` → the reader is asked for that file's URL once, and `detail` is
    `.document` with the text it returned, at path `specs/a/requirements.md`.
  - Example: selecting `specs` (a listed folder) → `selection` is `specs`, and `detail` is `.folder` with the page
    of `specs` (14.1).
  - Example: selecting `nope.md` or `nope` (neither listed) → selection and detail unchanged.
  - Example: selecting `a.md` (reader returns "one"), then `b.md`, then `a.md` again (reader now returns "two") →
    `detail` shows "two".
  - Example: `a.md` selected (the reader returned "one"); the reader now returns "two"; selecting `a.md` again →
    the reader is asked again, and `detail` shows "two".
  - Example: `a.md` selected (the reader returned "one"); selecting `a.md` again, the reader still returning "one"
    → `detail` is the same `.document` as before, which the page leaves as it is, scrolled where the reader left it
    (markdown-view#1.7).
  - Example: while `/tmp/P` is loading, selecting `README.md` → selection nil, and the reader isn't asked.
  - Example: in the running app, clicking a folder's row shows its page in the current tab, with the row selected.
    (Checked by hand in the running app.)
  - Decided: 2026-12-06. The owner asked (2026-12-06) for a click on a folder to show what the folder holds: it
    left the file shown before.

- [5.11] WHEN a link in the shown document or folder page leads to a file or a folder the tree lists
  (markdown-view#4.2), THE Viewer SHALL open the folders that hold it, leaving the other folders as they are,
  select it and show it (5.10); a link to anything else SHALL change nothing.
  - Example: with `expandedFolders` {`clear`}, `openLinkedFile("specs/b/x.md")` → selection `specs/b/x.md`,
    `expandedFolders` {`clear`, `specs`, `specs/b`}, and `detail` is `.document` with its text.
  - Example: with `expandedFolders` {}, `openLinkedFile("specs/b")` → selection `specs/b`, `expandedFolders`
    {`specs`}, and `detail` is `.folder` with the page of `specs/b`.
  - Example: `openLinkedFile("src/main.swift")` (not listed) → selection, detail and `expandedFolders` unchanged.
  - Decided: 2026-12-06. A folder's page links to the folders it holds (14.2), so a link to a listed folder shows
    its page.

- [5.12] WHILE the opened tree lists files and neither a file nor a folder is selected, THE Viewer SHALL ask for
  one in the detail pane.
  - Example: selecting nil → `detail` is `.message` with title "No File Selected", text "Select a file in the
    sidebar.", and no Open… button.

- [5.13] WHEN the user chooses Show in Finder from a listed file's or folder's shortcut menu in the sidebar, THE
  Viewer SHALL ask Finder to show it: Finder comes to the front showing the folder that holds it, with it selected.
  The shortcut menu SHALL offer Show in Finder after Open in New Tab (10.4), below a divider.
  - Must not: ask Finder for anything but the chosen file or folder, or ask while nothing is open, while something
    is loading, or after it failed to open; change the tabs, the selection or the open folders.
  - Example: opening `/tmp/P`, which lists `README.md` and `specs/a/requirements.md`, with the tabs [README.md*];
    `showInFinder("specs/a/requirements.md")` → the revealer is asked once, for a file URL whose path is
    `/tmp/P/specs/a/requirements.md`; the tabs are still [README.md*], `selection` is still `README.md`, and
    `expandedFolders` is unchanged.
  - Example: `showInFinder("specs")`, a listed folder → the revealer is asked once, for a file URL whose path is
    `/tmp/P/specs`.
  - Example: opening the single file `/tmp/Q/notes.md`; `showInFinder("notes.md")` → the revealer is asked once,
    for a file URL whose path is `/tmp/Q/notes.md`.
  - Example: `showInFinder("nope.md")` or `showInFinder("nope")`, neither listed, or `showInFinder("README.md")`
    with nothing open → the revealer isn't asked.
  - Example: with `/tmp/P` open, opening `/tmp/Q`, its scan held back; `showInFinder("README.md")` while it loads,
    and again once its scan has failed with `.notFound` → the revealer isn't asked.
  - Example: in the running app, Control-clicking a file in the sidebar shows Open in New Tab, a divider, then Show
    in Finder; choosing Show in Finder brings Finder to the front showing the file's folder, with the file
    selected. Control-clicking a folder and choosing Show in Finder shows the folder selected in the folder that
    holds it. (Checked by hand in the running app.)
  - Decided: 2026-12-07. The owner asked (2026-12-07) for Show in Finder in the sidebar's shortcut menu, which held
    only Open in New Tab, opening a Finder window or tab that shows where the file is.

- [5.14] SUPERSEDED by 5.16 on 2026-12-23 (delta CV-27)

- [5.16] WHEN the user clicks in the sidebar's Files list, THE Viewer SHALL give the list keyboard focus, wherever it
  was before, as on the page or in a field. While the list has keyboard focus, Up and Down SHALL select the row above
  or below and show it in the current tab (5.10), Right SHALL open a closed folder (5.2), and Left SHALL close an
  open folder and, on a file or a closed folder that a folder holds, select that folder and show its page.
  - Must not: take keyboard focus without a click in the list, as when another tab is made current or a link selects
    a file (5.11).
  - Example: in the running app, with the page clicked last and `README.md` selected, clicking `docs`'s row → `docs`
    shows selected in the accent colour and its page is shown; then Down → `specs` is selected and its page shown.
    (Checked by hand in the running app.)
  - Example: in the running app, with the page clicked last, clicking the selected row and then pressing Up → the
    row above is selected and shown. (Checked by hand in the running app.)
  - Example: in the running app, with `clear` closed and selected and the list focused: Right → `clear` opens; Down
    → the first file `clear` holds, in list order (project-files#2.15), is selected and shown; Left → `clear` is
    selected and its page shown; Left → `clear` closes. (Checked by hand in the running app.)
  - Example: in the running app, with the list focused: Up on the first row, Down on the last, and Left on
    `README.md` or on a closed `specs`, which no folder holds → nothing changes. (Checked by hand in the running
    app.)
  - Decided: 2026-12-08. The owner reported (2026-12-08) that the arrow keys didn't move through the sidebar's files
    and folders, and asked for Right and Left to open and close a folder. Built with the macOS 27 SDK, a SwiftUI
    sidebar list doesn't take keyboard focus when clicked, as it did built with the macOS 15 SDK, so the page kept
    focus and the keys scrolled it. With focus, the keys are the list's own, macOS's outline view's, as in Finder.
    2026-12-23 (delta CV-27): `clear` lists every file it holds (project-files#2.13), so the file after it is no
    longer `clear/rules.md` in a CLEAR project.

- [5.17] WHEN a tab is to show a listed file that isn't a Markdown file (project-files#1.1), whichever way it comes
  to be shown (5.10, 5.11, 10.3, 10.4, 10.5, 12.6), THE Viewer SHALL show it as a page holding, in order: the file's name as a heading; its path; and then its whole
  text as a code block, in fences longer than any run of backticks in the text, each line as it is in the file,
  named for its language so the page colours it (markdown-view#2.3): `yaml` for a name ending in `.yaml` or `.yml`,
  `json` for `.json`, `swift` for `.swift`, `python` for `.py`, and `bash` for `.sh`, in any letter case; for a name
  with no extension, whose first line starts with `#!`, `python` when a word after the `#!` (the words between
  spaces, tabs and `/`) starts with `python`, else `bash` when one is `sh`, `bash` or `zsh`; and no language
  otherwise. The page is read-only, as every page is (markdown-view, Requirement
  5), and it is read and watched as a Markdown file is (5.8).
  - Must not: show such a file's text as Markdown, or change a line of it.
  - Example: `textFileDocument` of `clear/models.yaml`, holding "pin: exact\n" → the document at that path whose
    lines are `# models.yaml`, a blank line, the path between backticks, a blank line, three backticks and `yaml`,
    `pin: exact`, and three backticks.
  - Example: `clear/bin/clear` whose first line is `#!/usr/bin/env python3` → `python`; `run` whose first line is
    `#!/bin/zsh` → `bash`; `#!/usr/bin/fish` → no language; `#!python3` → `python`; `#!/bin/sh python` → `python`;
    `clear/VERSION` holding "clear: 0.8" → no language; `clear/todo.json` → `json`; `x.YAML` → `yaml`; a file holding a line of four backticks → fences of five.
  - Example: in the running app, choosing `clear/models.yaml` in CLEARView's own folder shows the heading
    models.yaml, its path, and its text in YAML's colours; `clear/bin/clear` shows the script in Python's colours.
    (Checked by hand in the running app.)
  - Decided: 2026-12-23. The owner asked (2026-12-22) for CLEARView to open the `clear` folder's files, the
    command's script among them, as text. The page is an evidence file's page (15.8) without its "Uses:" line, so
    every file that isn't Markdown is shown the same way.

### Requirement 6: Title

- [6.1] SUPERSEDED by 6.5 on 2026-12-15 (delta CV-19)

- [6.2] SUPERSEDED by 6.3 on 2026-12-06 (delta CV-5)

- [6.3] SUPERSEDED by 6.4 on 2026-12-15 (delta CV-19)

- [6.4] THE Viewer SHALL give the window a subtitle while a folder is open: the label (18.2) of what the opened
  folder has checked out, as the worktrees the window holds say of the folder asked about (18.1), then the path,
  relative to the opened folder, of the current tab's file or folder, the two joined by " — " when there are both;
  and nothing otherwise.
  - Example: `/tmp/P` open, the evidence reader giving `/tmp/P` as the folder asked about, on the branch `fix`:
    selection `specs/a/requirements.md` → `windowSubtitle` "fix — specs/a/requirements.md"; selection `specs/a` →
    "fix — specs/a"; nothing selected → "fix".
  - Example: the same folder on the branch `claude/tidy-1a2b`, with the selection `README.md` →
    "claude/tidy-1a2b — README.md"; on the commit `1a2b3c4` → "detached at 1a2b3c4 — README.md".
  - Example: a folder for which the reader gives no worktrees, or gives the folder asked about with what it has
    checked out unknown: selection `specs/a/requirements.md` → "specs/a/requirements.md"; selection `specs/a` →
    "specs/a"; nothing selected → "".
  - Example: a single-file tree, or nothing open → "".

- [6.5] THE Viewer SHALL title the window, while a folder is open, with the first of these that applies: the
  name of the main checkout's folder, while the worktrees the window holds (18.1) give the folder asked about as a
  linked worktree and give a main checkout, and either the opened tree lists `clear/rules.md` or the main checkout
  is a CLEAR project (evidence#9.3); the opened folder's own name, while its tree lists `clear/rules.md`; and
  otherwise the project's name (project-files#4.1). A folder's own name is the last part of its path. It SHALL
  title the window with the file's name while a single file is open; with the folder's or file's name while it is
  loading; and "CLEARView" when nothing is open or opening failed.
  - Must not: title a CLEAR project, or a linked worktree of one, with the name its README's heading or its Xcode
    project gives (project-files#4.1).
  - Example: `/tmp/days` open, its tree named "README" and listing `clear/rules.md`: with the evidence reader
    giving no worktrees → `windowTitle` "days"; with the reader giving `/tmp/days` as the main checkout and the
    folder asked about → "days".
  - Example: `/tmp/days/.claude/worktrees/agents-9fed56` open, its tree named "README" and listing only
    `README.md`, with the reader giving `/tmp/days` as the main checkout, a CLEAR project, and the opened folder as
    a linked worktree and the folder asked about → "days", once the worktrees are read, and "README" until then;
    with the main checkout not a CLEAR project → "README"; with the opened tree listing `clear/rules.md` and the
    main checkout not a CLEAR project → "days"; with the opened tree listing `clear/rules.md` and the reader
    giving no main checkout, as in a bare repository → "agents-9fed56".
  - Example: a folder tree named "Markdown Studio" that doesn't list `clear/rules.md`, with no worktrees →
    "Markdown Studio".
  - Example: a single-file tree for `/tmp/P/notes.md` → "notes.md"; loading `/tmp/P` → "P"; a new model →
    "CLEARView"; a failed open → "CLEARView".
  - Decided (2026-12-15, the owner): "I would always like the project name if the folder is from a clear
    project", after `days` showed "README", its README's heading; of the readings offered, the folder's name, and
    the main checkout's folder's name in a linked worktree.

### Requirement 7: The app

- [7.1] SUPERSEDED by 9.1 on 2026-12-05 (delta CV-5)

- [7.2] THE App SHALL have the menu item File ▸ Open… with the shortcut ⌘O, which shows the open panel (2.2).
  - Example: pressing ⌘O shows the open panel. (Checked by hand in the running app.)

- [7.3] THE App SHALL open folders and Markdown files that Finder hands it (Open With, or dropped on its Dock
  icon), as an alternate viewer that doesn't make itself the default app for Markdown files.
  - Example: dropping a folder on CLEARView's Dock icon opens it; double-clicking a `.md` file still opens it in
    its default app. (Checked by hand in the running app.)
  - Decided: 2026-12-02. The app declares the Markdown type (`net.daringfireball.markdown`, for `.md` and
    `.markdown`) as an imported type, so that Finder offers it for those files even where no other app declares
    the type; an app that does declare it wins.

- [7.4] THE App SHALL look like this: its window opens at 1100 × 760 points and can't be made smaller than
  640 × 400; its sidebar is 260 points wide, between 180 and 420; it uses Markdown Studio's accent colour (#D97757,
  and #E08A6D in dark appearance) and the CLEARView icon; and each message in the detail pane shows a symbol: a
  folder when nothing is open, a document with a question mark when the opened folder has no Markdown files, a
  sidebar when no file is selected, and a warning triangle when something can't be opened or read.
  - Example: launching CLEARView with nothing to open shows a window 1100 × 760 points with the folder symbol
    above "No Folder Open"; the selected row in the sidebar is the accent colour. (Checked by hand in the running
    app.)

- [7.5] SUPERSEDED by 7.6 on 2026-12-05 (delta CV-3)

- [7.6] SUPERSEDED by 7.7 on 2026-12-08 (delta CV-12)

- [7.7] THE App SHALL run outside the App Sandbox, so that it can run a CLEAR project's own `clear/bin/clear`
  (16.8), and its entitlements file SHALL hold no key.
  - Example: `Support/CLEARView.entitlements`, the entitlements the build signs the app with → a property list
    holding no key.
  - Decided: 2026-12-08 (delta CV-12). The owner chose (2026-12-08) to turn the App Sandbox off, so that the Tasks
    list can carry out tasks. Inside it, git, python3 and swift refuse to start ("xcrun: error: cannot be used within
    an App Sandbox", tried on 2026-12-08), so nothing the app started could run `clear`. CLEARView isn't sold
    through the App Store. It runs a project's script only once the person allows the project (16.10), and it
    still changes no file itself (project-files#7.1, markdown-view#5.1).

### Requirement 8: Editing in Markdown Studio

- [8.1] SUPERSEDED by 8.8 on 2026-12-08 (delta CV-11)

- [8.2] WHEN the user presses the button, THE Viewer SHALL ask Markdown Studio to open the file shown in the detail
  pane, where it can be edited and saved.
  - Must not: ask while no file is shown, or for any file but the shown one.
  - Example: `specs/a/requirements.md` shown, from `/tmp/P` → `editInMarkdownStudio()` asks the editor once to open
    `file:///tmp/P/specs/a/requirements.md`.
  - Example: nothing open, or the message "Can't Read “a.md”" shown → `editInMarkdownStudio()` doesn't ask the
    editor.
  - Example: in the running app, pressing the button opens the file in Markdown Studio, which comes to the front;
    an edit saved there shows in CLEARView (5.8). (Checked by hand in the running app.)

- [8.3] WHEN Markdown Studio can't open the file, THE Viewer SHALL say so in an alert naming the file, with the
  reason the editor gives.
  - Example: the editor throws an error whose `localizedDescription` is "The application can't be opened." for
    `a.md` → `alert` is a message titled "Can't Open “a.md” in Markdown Studio", with that text and no Open…
    button; setting `alert` to nil dismisses it.

- [8.4] THE Viewer SHALL count Markdown Studio as installed while macOS knows an app with Markdown Studio's bundle
  identifier, `com.example.MarkdownStudio`, checking when the model is made and each time a file is shown.
  - Example: `makeMarkdownStudioEditor().isAvailable` → true exactly when
    `NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.example.MarkdownStudio")` finds an app.
  - Example: an editor that says Markdown Studio isn't installed when the model is made, and then that it is →
    `editButton` stays `.hidden` until a file is next shown, then `.enabled`.
  - Decided: 2026-12-03. Markdown Studio 2.0 still has the placeholder bundle identifier
    `com.example.MarkdownStudio`; this clause changes with it. Asked for by the owner (2026-12-03).

- [8.5] WHILE Markdown Studio is installed (8.4), THE Viewer SHALL offer Edit in Markdown Studio in a listed file's
  shortcut menu in the sidebar, and Edit All Files in Markdown Studio in the shortcut menu of a listed folder that
  holds listed files of its own, each after Show in Finder (5.13).
  - Must not: offer either while Markdown Studio isn't installed, while nothing is open, while something is
    loading, or after it failed to open; offer Edit All Files in Markdown Studio for a folder whose listed files
    are all in its sub-folders.
  - Example: with an editor that says Markdown Studio is installed, opening `/tmp/P`, which lists `README.md`,
    `specs/a/requirements.md` and `specs/a/deltas/CV-1-add.md` → `editMenuItem(for: "README.md")` is `.editFile`;
    for `specs/a` and for `specs/a/deltas` it is `.editAllFiles`; for `specs`, whose files are all in its
    sub-folders, and for `nope.md`, which isn't listed, it is `.hidden`.
  - Example: with an editor that says it isn't installed, opening the same folder → `.hidden` for every one of
    those paths.
  - Example: with `/tmp/P` open, opening `/tmp/Q`, its scan held back; `editMenuItem(for: "README.md")` while it
    loads, and again once its scan has failed with `.notFound` → `.hidden`. With nothing open → `.hidden`.
  - Example: as for the button (8.4), an editor that says Markdown Studio isn't installed when the model is made,
    and then that it is → `editMenuItem(for: "README.md")` stays `.hidden` until a file is next shown, then
    `.editFile`.
  - Example: in the running app, with Markdown Studio installed, Control-clicking a file in the sidebar shows Open
    in New Tab, a divider, Show in Finder, then Edit in Markdown Studio. Control-clicking a folder that holds files
    shows Edit All Files in Markdown Studio in that place; Control-clicking one that holds only folders shows Open
    in New Tab, a divider and Show in Finder. (Checked by hand in the running app.)
  - Decided: 2026-12-08. The owner asked (2026-12-08) for Edit in Markdown Studio in a file's shortcut menu in the
    sidebar, and Edit All Files in Markdown Studio in a folder's, offered only while Markdown Studio is installed,
    as the toolbar button is (8.1). A folder with no files of its own leaves the item out, rather than showing it
    dimmed, as a shortcut menu leaves out what doesn't apply.

- [8.6] WHEN the user chooses Edit in Markdown Studio from a listed file's shortcut menu in the sidebar, THE Viewer
  SHALL ask Markdown Studio to open that file, where it can be edited and saved, and, when it can't, say so as
  8.3 does.
  - Must not: ask for any file but the chosen one, or ask while the menu doesn't offer the item (8.5); change the
    tabs, the selection or the open folders.
  - Example: opening `/tmp/P`, which lists `README.md` and `specs/a/requirements.md`, with the tabs [README.md*];
    `editInMarkdownStudio("specs/a/requirements.md")` → the editor is asked once, to open one file URL, whose path
    is `/tmp/P/specs/a/requirements.md`; the tabs are still [README.md*], `selection` is still `README.md`, and
    `expandedFolders` is unchanged.
  - Example: the editor throws an error whose `localizedDescription` is "The application can't be opened." →
    `alert` is a message titled "Can't Open “requirements.md” in Markdown Studio", with that text and no Open…
    button.
  - Example: `editInMarkdownStudio("nope.md")`, which isn't listed, or any listed file with an editor that says
    Markdown Studio isn't installed → the editor isn't asked.
  - Example: in the running app, choosing Edit in Markdown Studio for a file other than the shown one opens it in
    Markdown Studio, which comes to the front; CLEARView's tabs are as they were. (Checked by hand in the running
    app.)
  - Decided: 2026-12-08. As 8.5.

- [8.7] WHEN the user chooses Edit All Files in Markdown Studio from a listed folder's shortcut menu in the sidebar,
  THE Viewer SHALL ask Markdown Studio, once, to open every file listed directly in that folder, in the sidebar's
  order (project-files#2.6), and none from its sub-folders; and, when it can't, say so in an alert naming the
  folder, with the reason the editor gives.
  - Must not: ask for a file in a sub-folder, or for anything but listed files; ask more than once for one choice,
    or while the menu doesn't offer the item (8.5); change the tabs, the selection or the open folders.
  - Example: opening `/tmp/P`, which lists `specs/a/requirements.md`, `specs/a/notes.md` and
    `specs/a/deltas/CV-1-add.md`; `editInMarkdownStudio("specs/a")` → the editor is asked once, to open two file
    URLs, whose paths are `/tmp/P/specs/a/notes.md` and `/tmp/P/specs/a/requirements.md`, in that order.
  - Example: `editInMarkdownStudio("specs")`, whose files are all in its sub-folders → the editor isn't asked.
  - Example: the editor throws an error whose `localizedDescription` is "The application can't be opened." for
    `specs/a` → `alert` is a message titled "Can't Open the Files in “a” in Markdown Studio", with that text and no
    Open… button.
  - Example: in the running app, choosing Edit All Files in Markdown Studio for a spec's folder opens its
    `requirements.md` in Markdown Studio, which comes to the front, and none of the files in its `deltas` or
    `findings`. Markdown Studio places each file it opens as its File ▸ Open Documents In setting says. (Checked by
    hand in the running app.)
  - Decided: 2026-12-08. As 8.5: the files in the folder itself, none from its sub-folders, sent in one request,
    as choosing several files in Finder and opening them with an app sends one.

- [8.8] WHILE Markdown Studio is installed (8.4), THE Viewer SHALL show an “Edit in Markdown Studio” button at the
  right-hand end of the window's toolbar, above the detail pane, which can be pressed only while a listed file is
  shown in the detail pane. WHILE the current tab shows an evidence file's page (15.8), the Open in Xcode button
  (15.9) SHALL take its place.
  - Must not: show the button while Markdown Studio isn't installed, or while an evidence file's page is shown.
  - Example: with an editor that says Markdown Studio is installed: a new model → `editButton` is `.disabled`;
    opening a folder whose first file `README.md` is read → `.enabled`; the reader throwing `.notFound` for it
    instead → `.disabled`; while a folder is loading → `.disabled`.
  - Example: with an editor that says it isn't installed → `editButton` is `.hidden`, whatever is shown.
  - Example: with an editor that says Markdown Studio is installed, in a folder whose tree lists `clear/rules.md`:
    showing a test's file (15.6) → `editButton` is `.hidden`; then selecting `README.md` → `.enabled`.
  - Example: in the running app, with Markdown Studio installed, the toolbar shows the button at its right-hand
    end, with a pencil symbol and the words "Edit in Markdown Studio", dimmed while no file is shown. (Checked by
    hand in the running app.)
  - Decided: 2026-12-08 (delta CV-11). 8.1, with Open in Xcode in the button's place while an evidence file's page
    is shown: Markdown Studio edits Markdown, and evidence is the auditor's alone, so CLEARView offers no way to
    edit it, and hands it to Xcode, where tests are edited, run and debugged.

### Requirement 9: Windows

- [9.1] THE App SHALL let the user have any number of viewer windows, each with its own model: its own folder or
  file, tabs, sidebar, project search and find bars. It SHALL quit when its last window is closed, a Help window
  (help, Requirements 2 and 4) counting as one.
  - Example: a set whose `modelForNewWindow()` has been called twice → `models` holds two models, and opening
    `/tmp/A` in one leaves the other as it was.
  - Example: in the running app, with two windows open, closing one leaves the other open; closing it too quits
    CLEARView. With the Guide open as well, CLEARView quits only once the Guide is closed too. (Checked by hand in
    the running app.)
  - Decided: 2026-12-05. The owner asked (2026-12-05) for File ▸ New, opening a new window for another folder, so
    that windows can show different content.

- [9.2] WHEN the user chooses File ▸ New Window (⌘N), THE App SHALL open a new viewer window, which SHALL show the
  open panel at once; cancelling the panel SHALL leave the window showing "No Folder Open" with an Open… button
  (1.3).
  - Example: a set after `appDidFinishLaunching()`, with no model waiting for a window → `modelForNewWindow()`
    returns a new model, whose `isOpenPanelShown` → true and whose `state` → `.nothingOpen`.
  - Example: in the running app, ⌘N opens a second window showing the open panel. (Checked by hand in the running
    app.)
  - Decided: 2026-12-05. The owner chose (2026-12-05) to show the open panel at once.

- [9.3] WHEN Finder hands the app folders or Markdown files (7.3), THE Window_Set SHALL open each in a window of its
  own: the first in the window most recently in front (9.4) if it shows nothing open or an open that failed (3.4),
  and the others, or all of them otherwise, each in a new window. Before the app has finished launching, each item
  SHALL wait for a window, the first for the window the app opens at launch.
  - Must not: open an item in a window that shows a folder or file, or is loading one.
  - Example: a set whose front model shows `.nothingOpen`; `open([/tmp/P])` → that model opens `/tmp/P`, and
    `models` still holds one model.
  - Example: a set whose front model shows `/tmp/A` open; `open([/tmp/B])` → `models` holds a second model, which
    opens `/tmp/B`; `modelForNewWindow()` then returns that model, whose `isOpenPanelShown` → false.
  - Example: a set whose front model shows `.nothingOpen`; `open([/tmp/A, /tmp/B])` → the front model opens
    `/tmp/A`, and a new model opens `/tmp/B`.
  - Example: a new set; `open([/tmp/P])` → `models` holds one model, opening `/tmp/P`; then
    `appDidFinishLaunching()` and `modelForNewWindow()` → that model, whose `isOpenPanelShown` → false.
  - Example: `open([])` → nothing changes.

- [9.4] THE Window_Set SHALL keep, as `frontModel`, the model of the viewer window most recently in front, and the
  menu commands SHALL act on that window, except Close Tab and Close Window while a Help window is the key window
  (9.5).
  - Example: a set with models `m1` and `m2`; `activate(m2)` → `frontModel` is `m2`; `activate(m1)` → `m1`.
  - Example: a new set → `frontModel` → nil; `modelForNewWindow()` → `frontModel` is the model it returned.
  - Example: in the running app, with two windows, ⌘O shows the open panel for the window in front only. (Checked
    by hand in the running app.)

- [9.5] THE App SHALL have the menu item File ▸ Close Window, with the shortcut ⇧⌘W, or ⌘W while Close Tab is
  dimmed (10.9), which closes the window in front. WHILE a Help window (help, Requirements 2 and 4) is the key
  window, Close Window and Close Tab SHALL each close that window, neither of them dimmed, as ⌘W does in any Mac
  app.
  - Example: in the running app, with one tab open, ⌘W closes the window; with two, ⇧⌘W closes it. (Checked by
    hand in the running app.)
  - Example: in the running app, with the CLEARView Guide in front of a viewer window that has two tabs, ⌘W closes
    the Guide, and the viewer window keeps both tabs; with the Guide in front of a viewer window that has one tab,
    File ▸ Close Tab isn't dimmed, and closes the Guide. (Checked by hand in the running app.)

- [9.6] WHEN a viewer window closes, THE Viewer SHALL stop watching, reading, scanning and searching for it, and
  THE Window_Set SHALL no longer hold its model; the model of the window most recently in front before it SHALL
  become `frontModel`, or nil when there is none.
  - Must not: show a result in a closed window's model after it has closed.
  - Example: a model watching `/tmp/P/a.md`; `windowDidClose()` → the task iterating `changes(of:)` for that URL is
    cancelled.
  - Example: a model with `b.md`'s read held back; `windowDidClose()`; the read then returns "B" → `detail` doesn't
    show "B".
  - Example: a set with `m1` and `m2`, `activate(m1)`, `activate(m2)`; `close(m2)` → `models` is [`m1`] and
    `frontModel` is `m1`; `close(m1)` → `models` is [] and `frontModel` nil.

- [9.7] THE App SHALL leave out macOS's own window tabs, which its own tabs (Requirement 10) replace.
  - Must not: offer View ▸ Show Tab Bar, Window ▸ Merge All Windows, or a window tab bar of macOS's own.
  - Example: in the running app, the View menu has no Show Tab Bar item, and the Window menu has no Merge All
    Windows item. (Checked by hand in the running app.)

- [9.8] WHEN the app has finished launching, THE Window_Set SHALL show the open panel in the window opened at
  launch when nothing has been asked to open (1.1), and SHALL ask for a window for each model still waiting for one
  (9.3). THE App SHALL restore no windows from an earlier launch. WHEN it has finished launching with items waiting
  and no window open, or Finder hands it items while no viewer window is open (as when only a Help window is), THE
  App SHALL open a viewer window, which takes the first item (9.3).
  - Example: a new set; `modelForNewWindow()` → a model `m`, whose `isOpenPanelShown` → false; then
    `appDidFinishLaunching()` → `m.isOpenPanelShown` → true.
  - Example: a new set; `open([/tmp/P])`, `modelForNewWindow()` and `appDidFinishLaunching()` → the model opening
    `/tmp/P` has `isOpenPanelShown` false.
  - Example: in the running app, dropping two folders on CLEARView's Dock icon while it isn't running opens two
    windows, one for each. (Checked by hand in the running app.)
  - Example: in the running app, with only the CLEARView Guide open, dropping a folder on CLEARView's Dock icon
    opens it in a new viewer window. (Checked by hand in the running app.)

- [9.9] WHILE no viewer window is open, as when only a Help window is, THE App SHALL answer File ▸ Open… (⌘O) by
  opening a new viewer window, which shows the open panel at once, as New Window does (9.2).
  - Example: in the running app, with only the CLEARView Guide open, ⌘O opens a new viewer window showing the open
    panel; cancelling the panel leaves that window showing "No Folder Open". (Checked by hand in the running app.)
  - Decided: 2026-12-06. With no viewer window, Open… had no window to show the panel in and did nothing, a gap
    found testing 1.1. The owner asked (2026-12-06) for it to be fixed.

- [9.10] WHEN a window that shows the open panel opens an item, as when Finder hands the app one (9.3) while the
  window opened at launch shows the panel (1.1), THE Viewer SHALL close the panel.
  - Must not: leave the panel up over the item, where choosing in it would replace the item.
  - Example: a new model, `appDidFinishLaunching()` → `isOpenPanelShown` true; opening `/tmp/P` →
    `isOpenPanelShown` false, and `state` is `.open` with `/tmp/P`'s tree.
  - Example: a set after `appDidFinishLaunching()`; `modelForNewWindow()` → a model `m` showing the open panel
    (9.2); `open([/tmp/P])` → `m` opens `/tmp/P`, and `m.isOpenPanelShown` → false.
  - Example: a model showing the open panel; `open([])` → `isOpenPanelShown` still true (2.4).
  - Example: in the running app, with the window opened at launch showing the open panel, dropping a folder on
    CLEARView's Dock icon opens the folder in that window, and the panel closes. (Checked by hand in the running
    app.)
  - Decided: 2026-12-06. The item opened, but the panel stayed up over it, a gap found testing 1.1. The owner asked
    (2026-12-06) for it to be fixed.

- [9.11] WHEN a viewer window comes to the front with a sheet on it, such as the open panel, an alert or the question
  of 16.10, THE Window_Set SHALL make that window's model `frontModel` (9.4), as it does for a window with none.
  - Must not: wait for the sheet to be closed.
  - Example: in the running app, with a CLEAR project in one window and a new window showing the open panel (9.2),
    clicking the project's window and then the new one takes CLEAR Command Help out of the Help menu (help#5.1)
    while the panel is still up. (Checked by hand in the running app.)
  - Example: in the running app, with the same two windows, and the question of 16.10 up in the project's window,
    clicking the new window and then the project's puts CLEAR Command Help back in the Help menu while the question
    is still up. (Checked by hand in the running app.)

- [9.12] WHEN the app is launched after a launch that ended without quitting, as after a crash or a force quit, THE App
  SHALL open as after any other launch (9.8): one viewer window, with the open panel or the item it was asked to open,
  and no window from the earlier launch, a Help window included.
  - Example: in the running app, with CLEARView Guide and Version History open for over a minute, force-quitting
    CLEARView and launching it again shows one viewer window with the open panel, and no Help window. (Checked by hand
    in the running app.)
  - Example: in the running app, the same with only a viewer window open when CLEARView was force-quit. (Checked by
    hand in the running app.)
  - Example: in the running app, force-quit in the same way and then launched with a folder, CLEARView shows one viewer
    window, with that folder and without the open panel. (Checked by hand in the running app.)

### Requirement 10: Tabs

- [10.1] SUPERSEDED by 10.15 on 2026-12-08 (delta CV-11)

- [10.2] THE Viewer SHALL show the current tab: the sidebar's selection is its file or folder, the detail pane shows
  what it shows, and the window's subtitle (6.3) and Edit in Markdown Studio button (8.1) follow it. Selecting a
  file or a folder in the sidebar (5.10) and following a link (5.11) SHALL show it in the current tab.
  - Example: the tabs [a.md*, b.md]; selecting `c.md` → the tabs are [c.md*, b.md], `selection` is `c.md`, and
    `detail` shows `c.md`'s text.
  - Example: the tabs [a.md, b.md*]; `openLinkedFile("c.md")` → the tabs are [a.md, c.md*].
  - Example: the tabs [a.md*, b.md]; selecting `specs` → the tabs are [specs*, b.md], and `detail` is `.folder`.
  - Example: each tab's `detail` is what the pane shows for it: with the tabs [a.md*, b.md], `tabs[1].detail` is
    `.document` with `b.md`'s text, as read when it was last current.
  - Decided: 2026-12-05. The owner chose (2026-12-05) Xcode's way: a click shows the file in the current tab.

- [10.3] WHEN the user chooses File ▸ New Tab (⌘T), THE Viewer SHALL add a tab just after the current one, showing
  what the current tab shows: its file, read again (5.10), its folder's page, made again (14.1), or neither; and
  make it current.
  - Example: the tabs [a.md*, b.md]; `newTab()` → the tabs are [a.md, a.md*, b.md], and the reader is asked for
    `a.md` again.
  - Example: the tabs [specs*]; `newTab()` → the tabs are [specs, specs*], and the new tab's `detail` is
    `.folder`.
  - Example: the tabs [-*] in `/tmp/Empty`; `newTab()` → the tabs are [-, -*].
  - Example: with nothing open, `newTab()` → `tabs` is still [].

- [10.4] WHEN the user ⌘-clicks a listed file or folder in the sidebar, double-clicks it, or chooses Open in New Tab
  from its shortcut menu, THE Viewer SHALL add a tab just after the current one showing it (5.10), and make it
  current. After a double-click, whose first click showed it in the current tab (5.10), the tab that was current
  SHALL show again what it showed before that click.
  - Example: the tabs [a.md*, b.md]; `openInNewTab("c.md")` → the tabs are [a.md, c.md*, b.md].
  - Example: the tabs [a.md*]; `openInNewTab("specs")` (a folder) → the tabs are [a.md, specs*], and `detail` is
    `.folder`.
  - Example: the tabs [a.md*]; selecting `b.md` (the double-click's first click), then
    `openInNewTabFromDoubleClick("b.md")` → the tabs are [a.md, b.md*].
  - Example: the tabs [a.md*]; selecting `specs`, then `openInNewTabFromDoubleClick("specs")` → the tabs are
    [a.md, specs*].
  - Example: the tabs [a.md*]; `openInNewTabFromDoubleClick("a.md")` without a selection before it → the tabs are
    [a.md, a.md*].
  - Example: `openInNewTab("nope.md")` or `openInNewTab("nope")` (neither listed) → nothing changes.
  - Example: in the running app, ⌘-clicking, double-clicking, and Open in New Tab each open the file or folder in
    a new tab. (Checked by hand in the running app.)
  - Decided: 2026-12-05. The owner chose (2026-12-05) ⌘-click and double-click for a new tab, as in Xcode.

- [10.5] WHEN the user makes another tab current, THE Viewer SHALL show again what it shows: its file read again and
  shown (5.10, 5.6), or its folder's page made again (14.1). It SHALL watch the tab's file, if it shows one, in
  place of the file of the tab that was current (5.8), and open the sidebar's folders that hold its file or
  folder, leaving the other folders as they are, so that its row shows selected, scrolled into view.
  - Must not: watch the file of a tab that isn't current.
  - Example: the tabs [a.md*, specs/b/x.md] and `expandedFolders` {`clear`}; `selectTab` of the second →
    `selection` is `specs/b/x.md`, `expandedFolders` is {`clear`, `specs`, `specs/b`}, the reader is asked for
    `specs/b/x.md`, and the model watches only `/tmp/P/specs/b/x.md`.
  - Example: the tab's file changed on disk while another tab was current → making it current shows the new text.
  - Example: in the running app, switching away from a tab and back shows its file scrolled where it was. (Checked
    by hand in the running app.)
  - Decided: 2026-12-05. The owner asked (2026-12-05) for the sidebar to stay as it is and highlight the current
    tab's file when switching tabs.

- [10.6] WHEN the user closes a tab, THE Viewer SHALL remove it; if it was current, the tab after it, or else the tab
  before it, SHALL become current as in 10.5. A window's only tab SHALL not close.
  - Example: the tabs [a.md, b.md*, c.md]; `closeTab` of `b.md`'s tab → the tabs are [a.md, c.md*].
  - Example: the tabs [a.md, b.md*]; `closeTab` of `b.md`'s tab → [a.md*]; `closeTab` of `a.md`'s tab → still
    [a.md*].
  - Example: the tabs [a.md*, b.md]; `closeTab` of `b.md`'s tab → [a.md*], and the reader isn't asked again.

- [10.7] WHEN the user chooses Window ▸ Show Next Tab or Show Previous Tab, THE Viewer SHALL make the next or
  previous tab current, as in 10.5, going on from the last tab to the first and back.
  - Example: the tabs [a.md, b.md*, c.md]; `showNextTab()` → c.md current; again → a.md current;
    `showPreviousTab()` → c.md current.
  - Example: the tabs [a.md*] → `showNextTab()` changes nothing, and the reader isn't asked again.

- [10.8] THE Viewer SHALL title each tab with the path of its file or folder in the opened folder, and a tab showing
  neither "No File". THE tab bar SHALL show the longest form of a tab's title that fits the room the tab has
  (`fittedTabTitle`): the whole title; else "…/" followed by as many whole names from its end as fit, at least the
  name of the folder holding the file and the file's name; else "…" followed by as much of the end of the holding
  folder's name as fits, then "/" and the file's name; else the file's name alone, even if that doesn't fit, which
  the tab then cuts in the middle. A title with no folder in it shows whole, and a folder's title fits as a file's
  does, its own name in place of the file's name. Each tab's room is an equal share of the width the tabs fill
  (10.10), or all of it while there are no tabs, less 48 points (`tabTitleWidth`), measured in the system font at
  13 points.
  - Must not: fit a title by cutting or leaving out the file's name, or by cutting the name of any folder but the
    one holding the file.
  - Example: the tabs [specs/a/requirements.md*, specs/a, -] → titles "specs/a/requirements.md", "specs/a" and "No
    File".
  - Example (width in characters): `fittedTabTitle` of "specs/viewer-window/requirements.md" with width 35 → the
    whole title; width 31 → "…/viewer-window/requirements.md"; width 30 → "…viewer-window/requirements.md"; width
    20 → "…dow/requirements.md"; width 17 → "…/requirements.md"; width 16, or 10 → "requirements.md". Of "No File",
    or of "a.md", with width 2 → the same title.
  - Example (width in characters): `fittedTabTitle` of "specs/viewer-window/deltas/CV-1-add.md" with width 34 →
    "…/viewer-window/deltas/CV-1-add.md"; width 33, or 20 → "…/deltas/CV-1-add.md"; width 19 →
    "…deltas/CV-1-add.md".
  - Example: `tabTitleWidth(tabsWidth: 900, tabCount: 3)` → 252; `tabTitleWidth(tabsWidth: 900, tabCount: 1)` →
    852; `tabTitleWidth(tabsWidth: 900, tabCount: 0)` → 852.
  - Example: in the running app, tabs on `specs/project-files/requirements.md` and
    `specs/viewer-window/requirements.md` each show their folder's name, and a wider window shows more of each
    path. (Checked by hand in the running app.)
  - Decided: 2026-12-06. The owner asked (2026-12-06) for each tab's title to show as much of its path as possible:
    tabs on `requirements.md` files in different folders all read "requirements.md". The rule is Markdown Studio's
    (its file-path-display#2.1 and #2.2) with one step added: where Markdown Studio goes from "…/" and the holding
    folder's name to the file's name alone, the end of the holding folder's name stays, as that is what tells two
    files of the same name apart. Markdown Studio's 64 points become 48: room at each end of a tab for its close
    button (10.10), which keeps the title in the middle.

- [10.9] THE App SHALL have the menu items File ▸ New Tab (⌘T) and File ▸ Close Tab (⌘W, while it isn't dimmed),
  and Window ▸ Show Next Tab (⇧⌘]) and Window ▸ Show Previous Tab (⇧⌘[), each acting on the window in front (9.4).
  While the window in front has one tab or none, and no Help window is the key window (9.5), Close Tab SHALL be
  dimmed, and ⌘W SHALL be Close Window's (9.5).
  - Example: in the running app, ⌘T adds a tab, ⇧⌘] and ⇧⌘[ move between tabs, and ⌘W closes the current tab.
    (Checked by hand in the running app.)

- [10.10] WHILE the window has tabs, THE Viewer SHALL show a tab bar above the detail pane, below the toolbar, drawn
  as macOS draws its own window tabs, which Markdown Studio uses, in flat colours, none of it glass: the tabs side by
  side on one grey track shaped as a capsule with a hairline edge, each with its title (10.8) in the middle, all of
  one width and filling the track up to the + button, every title in the primary colour; the current tab a white pill
  on the track (in Dark Mode a lighter grey one with a bright rim); every other tab the track's grey, on a darker pill
  while under the pointer; a thin line between two tabs where neither is the current tab or under the pointer; a close
  button at the start of the tab under the pointer while there is more than one tab; and a round New Tab button at the
  end, grey with a hairline edge as the track is, its + in the secondary colour, which under the pointer darkens, its
  + turning to the primary colour, and darkens more when pressed. A click on a tab makes it current (10.5). Each tab's
  help tag is its file's or folder's path. For accessibility, each tab SHALL be one element named by its whole title
  (10.8), however much of it shows, which a press makes current, with a Close Tab action while there is more than one
  tab, and the + button SHALL be named "New Tab".
  - Example: in the running app, with three tabs, the first current: it is a white pill (lighter grey in Dark Mode),
    the other two are the track's grey with a line between them, all three titles are in the primary colour, the
    tab under the pointer shows a close button, and clicking another tab makes it current. (Checked by hand in the
    running app.)
  - Decided: 2026-12-06. The owner asked (2026-12-06) for the tab bar to look more like Markdown Studio's, which
    uses macOS's own window tabs, and then, as the current tab didn't stand out, for the other tabs to be grey, as
    Xcode and Markdown Studio show them, with their titles in the same black as the current one's. CLEARView can't
    use macOS's tabs (9.7): its tabs share one window's sidebar.

- [10.11] WHILE a tab isn't current, THE Viewer SHALL keep its page as it was, so that it shows again scrolled where
  it was when it is made current (unless its file has changed, markdown-view#1.9).
  - Example: in the running app, scrolling a tab halfway down, making another tab current and then the first again
    shows it halfway down. (Checked by hand in the running app.)

- [10.12] WHEN the user drags a tab along the tab bar, THE Viewer SHALL move the tab with the pointer, the other tabs
  moving aside to make room for it, and leave it in the place it is let go, among the other tabs (`moveTab`). Moving
  a tab SHALL leave which tab is current, and what each tab shows, as they were. For accessibility, each tab's
  element (10.10) SHALL offer the actions Move Left and Move Right, each while there is a tab on that side, as a tab
  can't be dragged without a pointer.
  - Must not: read a file again or make a folder's page again; make the dragged tab current; move a tab out of its
    window's tab bar.
  - Example: the tabs [a.md*, b.md, c.md]; `moveTab` of `a.md`'s tab to 2 → the tabs are [b.md, c.md, a.md*], and
    the reader isn't asked again.
  - Example: the tabs [a.md, b.md*, c.md]; `moveTab` of `c.md`'s tab to 0 → the tabs are [c.md, a.md, b.md*].
  - Example: the tabs [a.md*, b.md]; `moveTab` of `a.md`'s tab to 5, past the end → [b.md, a.md*]; then to -1,
    before the start → [a.md*, b.md].
  - Example: the tabs [a.md*, b.md]; `moveTab` of an id that is neither tab's → still [a.md*, b.md].
  - Example: the tabs [a.md*, b.md, c.md]; `moveTab` of `c.md`'s tab to 1 → [a.md*, c.md, b.md]; `showNextTab()`
    then makes `c.md`'s tab current (10.7).
  - Example: in the running app, dragging the first of three tabs past the third puts it last, the other two
    sliding left as it passes them; it stays current, and its page shows scrolled where it was. (Checked by hand in
    the running app.)
  - Example: in the running app, with VoiceOver, the first of two tabs offers the action Move Right and not Move
    Left. (Checked by hand in the running app.)
  - Decided: 2026-12-08. The owner asked (2026-12-08) for the tabs to be moved by dragging, as Markdown Studio's,
    which are macOS's own window tabs, can be.

- [10.13] THE Viewer SHALL give each tab a shortcut menu, as macOS gives its own window tabs, offering Close Tab,
  Close Other Tabs and Move Tab to New Window (10.14), in that order, each dimmed while the window has one tab.
  Close Tab SHALL close the tab (10.6), and Close Other Tabs every other tab, leaving the tab the window's only one,
  and current, as in 10.5. Opening the menu SHALL leave the current tab as it was. For accessibility, each tab's
  element (10.10) SHALL offer Close Other Tabs and Move Tab to New Window as actions while the window has more than
  one tab, as it offers Close Tab.
  - Example: the tabs [a.md, b.md*, c.md]; `closeOtherTabs` of `a.md`'s tab → the tabs are [a.md*], and the reader
    is asked for `a.md`, as making a tab current asks (10.5).
  - Example: the tabs [a.md, b.md*, c.md]; `closeOtherTabs` of `b.md`'s tab → the tabs are [b.md*], and the reader
    isn't asked again.
  - Example: the tabs [a.md*]; `closeOtherTabs` of its tab → still [a.md*]. The tabs [a.md*, b.md];
    `closeOtherTabs` of an id that is neither tab's → still [a.md*, b.md].
  - Example: in the running app, Control-clicking a tab that isn't current shows Close Tab, Close Other Tabs and
    Move Tab to New Window, in that order, and leaves the current tab as it was; with one tab, all three are dimmed.
    (Checked by hand in the running app.)
  - Decided: 2026-12-08. The owner asked (2026-12-08) for the tabs' shortcut menu that Markdown Studio has, which is
    macOS's own, and chose (2026-12-08) to leave out its Show All Tabs, macOS's overview of a window's tabs, which
    CLEARView's own tabs don't have.

- [10.14] WHEN the user chooses Move Tab to New Window from a tab's shortcut menu (10.13), THE Window_Set SHALL open
  a new viewer window, in front, that opens the folder or file the tab's window opened, with one tab showing what
  the tab shows: its file, read (5.10), or its folder's page, made (14.1), with the folders that hold it open, as in
  10.5; or, when the tab shows neither, or its file or folder is no longer listed, what opening shows (3.1, 4.1).
  The new window SHALL show it as a newly opened window does: its page from the top, with its find bar hidden
  (13.1). THE Viewer SHALL then close the tab in its own window, as in 10.6.
  - Must not: open a window for a window's only tab; show the tab in a window that is already open, as 9.3 does
    for a window that shows nothing.
  - Example: a set after `appDidFinishLaunching()`, with a model `m` from `modelForNewWindow()` that opened `/tmp/P`,
    which lists `README.md` and `specs/a/requirements.md`, with the tabs [README.md, specs/a/requirements.md*];
    `moveTabToNewWindow` of `m`'s second tab → `m`'s tabs are [README.md*], and `models` holds a second model, which
    opens `/tmp/P` with the tabs [specs/a/requirements.md*] and `expandedFolders` {`specs`, `specs/a`}, the reader
    asked for `specs/a/requirements.md` and not for `README.md`; `modelForNewWindow()` then returns it, and
    `frontModel` is it.
  - Example: the same, moving a tab that shows the folder `specs/a` → the second model's tabs are [specs/a*], its
    `detail` is `.folder`, and its `expandedFolders` is {`specs`}.
  - Example: the same, with the tabs [README.md, -*], the second showing nothing after `select(nil)`; `movedTab` of
    the second → `ViewerMovedTab(url: /tmp/P, relativePath: nil)`; `moveTabToNewWindow` of it → `m`'s tabs are
    [README.md*], and the second model's tabs are [README.md*], as opening `/tmp/P` shows.
  - Example: the first example, with the find bar shown in `m`'s second tab (13.2) before the move → the second
    model's `findBar.isShown` is false.
  - Example: a model that opened the file `/tmp/P/notes.md` (4.1), with the tabs [notes.md, notes.md*]; moving the
    first → the second model opens `/tmp/P/notes.md`, with the tabs [notes.md*], and the first's tabs are
    [notes.md*].
  - Example: a model with the tabs [a.md*]; `moveTabToNewWindow` of its tab → nothing changes, and `models` holds
    one model.
  - Example: with the tabs [README.md, specs/a/requirements.md*], `movedTab` of the second tab →
    `ViewerMovedTab(url: /tmp/P, relativePath: "specs/a/requirements.md")`; with the tabs [README.md*] → nil.
  - Example: a new model; `open(ViewerMovedTab(url: /tmp/P, relativePath: "gone.md"))`, where `gone.md` isn't
    listed → the tabs are [README.md*], as opening `/tmp/P` shows.
  - Example: in the running app, choosing Move Tab to New Window from the menu of the second of three tabs, scrolled
    down, opens a new window in front, showing that tab's file from the top, with its row selected in the sidebar,
    and leaves the first window with the other two tabs. (Checked by hand in the running app.)
  - Decided: 2026-12-08. As 10.13. A CLEARView tab shares its window's sidebar, so the new window opens the folder
    or file again, as a window of its own.

- [10.15] WHILE a folder or file is open, THE Viewer SHALL have at least one tab, each showing one listed file, one
  listed folder's page (Requirement 14), an evidence file's page (15.8), or neither. WHEN a folder or file is
  opened, it SHALL replace the window's tabs with one tab showing the first file (3.1, 4.1), or none when there is
  none (3.3). WHILE nothing is open, or something is loading or failed to open, it SHALL have no tabs.
  - Example: a new model → `tabs` is [] and `currentTabID` nil.
  - Example: opening `/tmp/P`, whose first file is `README.md` → the tabs are [README.md*].
  - Example: with the tabs [a.md, b.md*], opening `/tmp/Q`, whose first file is `x.md` → while it loads, `tabs` is
    []; then the tabs are [x.md*].
  - Example: opening `/tmp/Empty` (no Markdown files) → the tabs are [-*], and `detail` is the message "No Markdown
    Files" (3.3).
  - Example: in a folder whose tree lists `clear/rules.md`, with the tabs [README.md*], showing the test file
    `units/u/tests/audit/a/ATests.swift` (15.6) → the tabs are [units/u/tests/audit/a/ATests.swift*], and `detail`
    is `.evidenceFile`.
  - Decided: 2026-12-05. The owner asked (2026-12-05) for each window to have several tabs open at once, with the
    sidebar the same for every tab. 2026-12-08 (delta CV-11): 10.1, with a tab able to show an evidence file's page.

### Requirement 11: Toolbar

- [11.1] SUPERSEDED by 11.2 on 2026-12-08 (delta CV-11)

- [11.2] THE Viewer's toolbar SHALL hold, at its right-hand end and in this order: the Dark Mode menu and the zoom
  buttons (view-options#4.4, #2.6); a Find button with a magnifying-glass symbol and the help tag "Show or hide
  Find (⌘F)", which acts as Find… (13.2); and the Edit in Markdown Studio button (8.8), or, while the current tab
  shows an evidence file's page, the Open in Xcode button (15.9).
  - Example: in the running app, the toolbar shows, from left to right at its right-hand end: the Dark Mode menu,
    Zoom Out and Zoom In, Find, then Edit in Markdown Studio; with a test's file shown, Open in Xcode in Edit in
    Markdown Studio's place. (Checked by hand in the running app.)
  - Decided: 2026-12-05. The owner asked (2026-12-05) for zoom and Dark Mode buttons on the top bar, as in
    Markdown Studio, whose toolbar holds them in this order before its Find button. 2026-12-08 (delta CV-11): 11.1,
    with Open in Xcode for an evidence file's page.

### Requirement 12: Project search

"The project search" searches the text of every file the opened tree lists (project-files, Requirement 8) from the
sidebar's Search section.

- [12.1] SUPERSEDED by 12.11 on 2026-12-08 (delta CV-11)

- [12.2] WHEN the user chooses Edit ▸ Find ▸ Find in Project… (⇧⌘F), THE Viewer SHALL show the sidebar's Search
  section, showing the sidebar if it is hidden, and give its search field keyboard focus.
  - Example: `showProjectSearch()` → `sidebarMode` is `.search` and `focusedField` is `.project`.

- [12.16] WHEN Find in Project… is chosen while the sidebar is hidden, THE Viewer SHALL give the search field keyboard
  focus (12.2) once the sidebar shows it, so that what the user types then goes into the field.
  - Example: in the running app, with the sidebar on Files and hidden by the toolbar's button, ⇧⌘F and then typing
    "abc" shows the Search section with "abc" in its field. (Checked by hand in the running app.)
  - Example: in the running app, the same with the sidebar on Search when it was hidden. (Checked by hand in the
    running app.)

- [12.3] THE project search's field SHALL have an options menu at its start, holding the toggles Match Case and
  Regular Expression, a divider, and the choice Contains, Starts With, Whole Word or Ends With, with exactly one
  chosen; its symbol SHALL be a filled magnifying glass in a circle while Regular Expression is on, and a plain
  magnifying glass otherwise. Each window's search SHALL start empty, with Match Case and Regular Expression off
  and Contains chosen, and keep its text and options while the window is open.
  - Example: a new model → `projectSearch` is "" with `matchCase` false, `usesRegularExpression` false, and mode
    `.contains`.
  - Example: in the running app, the options menu holds the six items and the field shows a clear button while it
    holds text. (Checked by hand in the running app.)
  - Decided: 2026-12-05. The owner chose (2026-12-05) Markdown Studio's search options for both searches.

- [12.4] WHEN the project search's text or options change while a folder or file is open, THE Viewer SHALL search
  every listed file at once (search as you type), in the tree's list order (files first, then folders, each
  folder's files before the next folder, as the sidebar lists them with every folder open), cancelling a search
  still running, and SHALL show only the newest search's results. WHEN the text is empty, it SHALL show no results
  and search nothing.
  - Must not: show the results of a search that finishes after a newer one has started. (The results shown stay
    until the newest search's arrive, so the list doesn't flash empty as each letter is typed.)
  - Example: a tree listing `README.md`, `docs/b.md` and `specs/a/x.md`; `setProjectSearch` with "cat" → the
    searcher is asked once, for "cat", with those three files in that order.
  - Example: `setProjectSearch` with "ca" (its search held back), then with "cat" (returns) → the results are
    "cat"'s; when "ca"'s search returns, they are still "cat"'s, and "ca"'s search was cancelled.
  - Example: `setProjectSearch` with "" → `projectSearchResults` is [] and the searcher isn't asked.
  - Example: `setProjectSearch` with "cat" and then with Match Case on → the searcher is asked twice, the second
    time with `matchCase` true.
  - Example: `setProjectSearch` with "cat", then with "cat" again → the searcher is asked once.

- [12.5] THE Viewer SHALL show the results under a summary: each file with its name, its folder's path and how many
  matches it holds, and under it each line holding a match, with its line number and its text on one line, matches
  highlighted: the text without its leading spaces and tabs, and, when the first match starts more than 40 UTF-16
  units after that, from 16 units before the match, after "…". The summary SHALL be "" while the text is empty, "No
  matches" when there are none, and otherwise "N match(es) in M file(s)". WHEN the text is an invalid regular
  expression, it SHALL show "Invalid regular expression" in red in place of the summary, and no results.
  - Example: results for `a.md` (lines 1 and 3, one match each) and `b.md` (line 2, two matches) →
    `projectSearchSummary` "4 matches in 2 files", and `projectSearchResults` is those two files in that order.
  - Example: one match in one file → "1 match in 1 file"; two in one file → "2 matches in 1 file"; none → "No
    matches".
  - Example: the searcher throws `.invalidPattern` → `projectSearchError` is "Invalid regular expression",
    `projectSearchResults` is [] and `projectSearchSummary` is ""; a valid search then → `projectSearchError` nil.
  - Example: in the running app, a result line shows its number and its text with each match highlighted. (Checked
    by hand in the running app.)

- [12.6] WHEN the user clicks a result, THE Viewer SHALL show its file in the current tab, opening the sidebar's
  folders that hold it as in 5.11, and show the tab's find bar holding the project search's text and options, with
  the matches in the page highlighted (13.5). The current match SHALL be the first for a click on a file's row and,
  for a click on a line, the match whose index is the number of matches in the file's lines before it (the last
  match when the page has fewer), revealed in the page. The sidebar SHALL stay on the Search section.
  - Example: results for `a.md` with line 1 (one match) and line 4 (two matches); `openSearchResult("a.md", line:
    4)` → the tabs are [a.md*], the find bar is shown with the same text and options, and the page is asked to
    `show` `a.md`, `find` the search, then `selectMatch(1)`.
  - Example: `openSearchResult("a.md", line: nil)` → the page is asked to `find` the search; it is asked to
    `selectMatch(0)` only when the find's current match isn't already the first (as when the page's selection lies
    after it, markdown-view#6.1).
  - Example: line 4 of the result, when the page reports 1 match → the page is asked to `selectMatch(0)`.
  - Example: `openSearchResult("nope.md", line: 1)` (not listed) → nothing changes.
  - Example: a tab whose page hasn't loaded yet → once `pageDidLoad` hands it over, the page is asked to `find`
    the search and `selectMatch` as above.

- [12.7] WHEN another folder or file is opened in the window, THE Viewer SHALL remove the earlier tree's results at
  once and, once the new tree is open, search it for the same text and options.
  - Example: "cat" searched in `/tmp/A`; opening `/tmp/B` → while it loads, `projectSearchResults` is []; once it
    is open, the searcher is asked for "cat" with `/tmp/B`'s files.

- [12.8] WHILE nothing is open, or something is loading or failed to open, THE Viewer SHALL search nothing and show
  no results, keeping the search's text and options.
  - Example: a new model; `setProjectSearch` with "cat" → `projectSearch` is "cat", `projectSearchResults` is [],
    `projectSearchSummary` is "", and the searcher isn't asked.

- [12.9] WHEN the results change, THE Viewer SHALL show each line under its own file (12.5), also where lines of
  different files have the same number.
  - Example: in the running app, with `a.md` holding "# Alpha", "", "alpha apple" and "alpha avocado", `b.md`
    "# Beta", "", "beta apple" and "beta banana", and `c.md` "# Gamma", "", "gamma avocado" and "gamma apple",
    searching "a" and then "ap" → under `a.md` shows "3 alpha apple", under `b.md` "3 beta apple", and under `c.md`
    "4 gamma apple". (Checked by hand in the running app.)

- [12.10] WHEN the user clicks in the search results, THE Viewer SHALL give them keyboard focus, wherever it was
  before, as on the page or in the search field. While the results have keyboard focus, Up and Down SHALL select the
  file's row or line above or below and show it as a click on it does (12.6), and Right and Left SHALL change nothing,
  as the results hold no folders.
  - Must not: take keyboard focus without a click in the results, as when they change while the user types in the
    search field.
  - Example: in the running app, with results for `a.md` (line 1) and `b.md` (line 3) and the page clicked last:
    clicking `a.md`'s line 1 → the line shows selected in the accent colour and `a.md` is shown, its match current;
    Down → `b.md`'s row is selected and `b.md` shown, its first match current; Down → its line 3 is selected and
    shown. (Checked by hand in the running app.)
  - Example: in the running app, after a click in the results, clicking the search field and typing → the text
    goes into the field, which keeps focus as the results change. (Checked by hand in the running app.)
  - Decided: 2026-12-08. The owner chose (2026-12-08) to give the results the keys the Files list has (5.14), as
    they had the same fault.

- [12.11] SUPERSEDED by 12.12 on 2026-12-08 (delta CV-12)

- [12.12] SUPERSEDED by 12.15 on 2026-12-15 (delta CV-19)

- [12.15] THE Viewer's sidebar SHALL have two sections, Files, the opened tree (Requirement 5), and Search, the
  project search; and, while the opened folder's tree lists `clear/rules.md`, as for CLEAR's folder symbols (5.9),
  or the window shows its main checkout's Evidence and Tasks (18.6), two more between them: Evidence (Requirement
  15), then Tasks (Requirement 16). A control at the top of the sidebar
  SHALL choose between them, drawn as Xcode's navigator bar draws its tools: one pill across the sidebar's width, of
  glass on macOS 26 and later and before that of the window's material with a hairline edge, with no line under it,
  holding, in this order, a folder symbol with the help tag "Files", while there are Evidence and Tasks sections a
  checkmark in a diamond with the help tag "Evidence" and a checklist with the help tag "Tasks", and a magnifying
  glass with the help tag "Search", each in the middle of its part of the pill, the chosen one in the accent colour
  on a grey circle and the others in the primary colour. Each SHALL be named by its help tag for accessibility, the
  chosen one marked selected. Each window SHALL start on Files, and SHALL go back to Files when, showing Evidence or
  Tasks, it comes to have no such section: when it opens a folder or file that has none, and when it stops showing
  its main checkout's (18.6).
  - Must not: offer Evidence or Tasks while the opened tree doesn't list `clear/rules.md` and the window doesn't
    show its main checkout's (18.6), as for a single file.
  - Example: a new model → `sidebarMode` is `.files`, and `sidebarModes` is [.files, .search]; setting it to
    `.search` → `.search`, and the opened tree, the tabs and `expandedFolders` are unchanged.
  - Example: opening a folder whose tree lists `clear/rules.md` → `sidebarModes` is [.files, .evidence, .tasks,
    .search]; setting `sidebarMode` to `.tasks` → `.tasks`; then opening a folder whose tree doesn't list it →
    `sidebarModes` is [.files, .search], and `sidebarMode` is `.files`.
  - Example: with a folder open whose tree doesn't list `clear/rules.md`, setting `sidebarMode` to `.evidence` or
    `.tasks` → it stays as it was.
  - Example: with a reader that gives for `/tmp/W` the worktrees [`/tmp/P` (the main checkout, a CLEAR project),
    `/tmp/W` (the folder asked about)]: opening `/tmp/W`, whose tree doesn't list `clear/rules.md` →
    `sidebarModes` is [.files, .evidence, .tasks, .search]; setting `sidebarMode` to `.tasks` → `.tasks`; the
    reader then giving `/tmp/P` as not a CLEAR project, and `windowDidBecomeKey()` → `sidebarModes` is [.files,
    .search], and `sidebarMode` is `.files`.
  - Example: in the running app, the sidebar's top shows one pill holding the two symbols, the folder in the
    accent colour on a grey circle, as Xcode's navigator bar shows its tools; choosing Search moves the circle and
    the accent colour to the magnifying glass. With a CLEAR project open, the pill holds four symbols: the folder,
    the checkmark in a diamond, the checklist and the magnifying glass. (Checked by hand in the running app.)
  - Decided: 2026-12-05. The owner asked (2026-12-05) for the sidebar to have two sections, as Xcode has: the
    folder view, first, and a search across all files. The owner then asked (2026-12-06) for the two symbols in a
    pill, as Xcode's navigator bar has its tools, and then for the chosen one in the accent colour. 2026-12-08
    (delta CV-11): 12.1, with the Evidence section, only for a CLEAR project, as the owner asked, and second, before
    Search, as the owner then asked. 2026-12-08 (delta CV-12): 12.11, with the Tasks section after Evidence, which
    the owner chose over a page in a tab or a window of its own. 2026-12-15 (delta CV-19): 12.12, with the two
    sections also in a linked worktree that isn't a CLEAR project, showing its main checkout's (18.6): on the
    trial build the owner found that none of a project's older worktrees showed them, and chose "Show main's
    instead" over leaving such a worktree without them.

- [12.13] WHEN the project search is stopped for running too long (project-files#8.10), THE Viewer SHALL show
  "Search took too long" in red in place of the summary, and no results.
  - Must not: keep the results or summary of an earlier search, or show "No matches".
  - Example: the searcher throws `.tooSlow` → `projectSearchError` is "Search took too long", `projectSearchResults`
    is [] and `projectSearchSummary` is ""; a search that then finishes → `projectSearchError` nil.
  - Example: `setProjectSearch` with "^+?é" (its search held back), then with "cat" (returns) → the results are
    "cat"'s; when the first search then throws `.tooSlow`, they are still "cat"'s, with no error (12.4).
  - Example: in the running app, with a folder open, Regular Expression on and "^+?é" in the search field → about
    5 seconds later, "Search took too long" in red where the summary was, and no results. (Checked by hand in the
    running app.)
  - Decided: 2026-12-09. A search stuck in a runaway match never ended, and the results of the search before it
    stayed, with no word of what had happened (project-files#8.10). The owner asked (2026-12-09) for Markdown
    Studio's 5-second limit (its MS-3) to be ported here; the words are those of Markdown Studio's find bar.

- [12.14] THE sidebar's control (12.12) SHALL stay at the top of the sidebar whatever its section shows: a list, or a
  message in its place, such as the Evidence section's for a project with no specs, which SHALL stand in the middle
  of the space under the control.
  - Example: in the running app, in a CLEAR project with no specs, choosing Evidence shows the pill at the top of the
    sidebar, as choosing Files or Tasks does, and "No Specs" in the middle of the space under it. (Checked by hand in
    the running app.)
  - Decided: 2026-12-11 (delta CV-16). The auditor saw the pill drawn in the middle of the sidebar there, just above
    "No Specs" (12.12, observed on 1.5 (11)): the message took only its own height, and the sidebar centred the two.
    A bug fix, so an Add.

### Requirement 13: Find bar

Each tab has a find bar, which searches the tab's page (markdown-view, Requirement 6). The window shows the current
tab's.

- [13.1] THE Viewer SHALL keep a find bar for each tab, which SHALL start hidden, with an empty query, Match Case and
  Regular Expression off, Wrap Around on, Contains chosen, and no result. None of it is stored between launches.
  - Example: a new tab → `findBar.isShown` false, `findBar.search.query` "", `matchCase` false,
    `usesRegularExpression` false, `mode` `.contains`, `wrapsAround` true, and `result` `.none`.
  - Example: the tabs [a.md*, b.md]; the first tab's bar shown with "cat"; `selectTab` of the second → `findBar`
    is hidden and empty; `selectTab` of the first again → shown with "cat".
  - Decided: 2026-12-05. The owner asked (2026-12-05) for a search within each tab, as in Markdown Studio, started
    with ⌘F.

- [13.2] WHEN the user chooses Edit ▸ Find ▸ Find… (⌘F) or clicks the toolbar's Find button, THE Viewer SHALL show
  the current tab's find bar if it is hidden, give its field keyboard focus, and search the tab's page for the query
  it holds (13.5); and SHALL hide it if it is shown (13.4).
  - Example: a tab whose bar is hidden and holds "cat"; `toggleFindBar()` → `findBar.isShown` true, `focusedField`
    `.find`, and the page is asked to `find` "cat".
  - Example: `toggleFindBar()` again → `findBar.isShown` false, and the page is asked to `find` nil.
  - Example: with no tabs, `toggleFindBar()` → nothing changes.
  - Decided: 2026-12-05. ⌘F shows and hides the bar, as in Markdown Studio.

- [13.3] WHEN the user chooses Find Next (⌘G, Return in the field, or the Next button) or Find Previous (⇧⌘G,
  Shift-Return, or the Previous button) while the bar is shown with matches, THE Viewer SHALL ask the page to make
  the next or previous match current; with no current match, the first or the last. Past the last match, or
  before the first, it SHALL go on to the first or the last while Wrap Around is on, and stay where it is while it
  is off. While the bar is hidden, Find Next and Find Previous SHALL show it as Find… does (13.2), without moving.
  - Example: the page reported 3 matches, current 0; `findNext()` → the page is asked to `selectMatch(1)`.
  - Example: 3 matches, current 2, Wrap Around on; `findNext()` → `selectMatch(0)`; with it off → the page isn't
    asked.
  - Example: 3 matches, current 0, Wrap Around on; `findPrevious()` → `selectMatch(2)`.
  - Example: 3 matches, no current match (markdown-view#6.8); `findNext()` → `selectMatch(0)`; `findPrevious()`
    → `selectMatch(2)`.
  - Example: no matches → `findNext()` doesn't ask the page.
  - Example: the bar hidden, holding "cat"; `findNext()` → the bar is shown and the page asked to `find` "cat",
    not to `selectMatch`.

- [13.4] WHEN the user clicks Done, presses Escape in the field, or chooses Edit ▸ Find ▸ Hide Find Bar, THE Viewer
  SHALL hide the current tab's find bar, ask the page to end its search (`find` nil), and show no result, keeping
  the query and options for when the bar is shown again.
  - Example: the bar shown with "cat"; `hideFindBar()` → `findBar.isShown` false, `findBar.search.query` still
    "cat", `findBar.result` `.none`, and the page is asked to `find` nil.

- [13.5] WHEN the query or the options Match Case, Regular Expression or the mode change while the bar is shown,
  THE Viewer SHALL ask the tab's page to find the new search at once (search as you type); WHEN Wrap Around
  changes, it SHALL not search again.
  - Example: the bar shown; `setFindSearch` with "c", then "ca", then "cat" → the page is asked to `find` each in
    turn.
  - Example: `setFindSearch` with "cat" while the bar is hidden → the query is kept and the page isn't asked.
  - Example: `setFindWrapsAround(false)` → `findBar.wrapsAround` false, and the page isn't asked.
  - Example: the bar shown; `setFindSearch` with "cat", then with "cat" again → the page is asked to `find` once.

- [13.6] THE Viewer SHALL show, at the end of the find field, the latest result the page reported (13.7): its error
  in red, if it has one; otherwise nothing while the query is empty, "No matches" when there are none, "i of N"
  when there is a current match (i counting from 1), and "1 match" or "N matches" when there are matches and no
  current match.
  - Example: 3 matches, current 1 → `findMatchDescription` "2 of 3"; 0 matches → "No matches"; 1 match, no current
    → "1 match"; 4 matches, no current → "4 matches".
  - Example: an error "Invalid regular expression: missing )" → `findMatchDescription` is that text.
  - Example: query "" → "".

- [13.7] WHEN a tab's page reports a find result (markdown-view#6.11), THE Viewer SHALL make it that tab's find bar's
  result while the bar is shown, so the bar shows what the page last came to.
  - Example: the bar shown with "cat"; `pageDidFind` with 2 matches, current 1 → `findBar.result` is that result
    and `findMatchDescription` "2 of 2".
  - Example: the bar hidden → `pageDidFind` leaves `findBar.result` `.none`.
  - Example: a report for a tab that isn't current changes that tab's bar only.

- [13.8] WHEN a tab's page has loaded (markdown-view#6.10), THE Viewer SHALL search it for the tab's query while the
  tab's find bar is shown with a query that isn't empty.
  - Example: a tab whose bar is shown with "cat"; `pageDidLoad` with a new page → that page is asked to `find`
    "cat".
  - Example: a tab whose bar is hidden; `pageDidLoad` → the page isn't asked to `find`.

- [13.9] THE App's Edit menu SHALL hold a Find submenu, in place of the standard text-finding items, holding in
  order: Find… (⌘F), Find Next (⌘G), Find Previous (⇧⌘G), Hide Find Bar, a divider, and Find in Project… (⇧⌘F),
  each acting on the window in front (9.4).
  - Example: in the running app, Edit ▸ Find shows these items, and ⌘F shows the find bar in the window in front.
    (Checked by hand in the running app.)

- [13.10] WHILE it is shown, THE Viewer SHALL show the current tab's find bar between the tab bar and the document:
  - an options menu at the start of the field, holding the toggles Match Case, Regular Expression and Wrap Around,
    a divider, and the choice Contains, Starts With, Whole Word or Ends With, its symbol filled while Regular
    Expression is on (as 12.3);
  - a clear button in the field while it holds text;
  - the result at the end of the field (13.6);
  - Previous and Next buttons, disabled while there are no matches, with the help tags "Find Previous (⇧⌘G)" and
    "Find Next (⌘G)";
  - and a Done button.
  - Example: in the running app, ⌘F shows the bar with these controls; Return and Shift-Return in the field move
    between matches, and Escape hides the bar. (Checked by hand in the running app.)

### Requirement 14: Folder pages

A folder's page shows what the folder holds: each of its files with a summary, then each of its folders with a line
about it, each name a link to the file or folder. In a CLEAR project, the page of each of CLEAR's folders first says
what the folder is for (14.5). In this requirement's Examples, text in quotes is written as a Swift string literal,
and text in a code span as it is.

- [14.1] WHEN a tab is to show a listed folder (5.10, 5.11, 10.3, 10.4, 10.5), THE Viewer SHALL make the folder's
  page at that moment, reading the files it needs: `detail` is `.folder` with the folder's path, what it is for
  (14.5), and an entry for each item the folder holds, in the sidebar's order (its files, then its folders), each
  with the item's name, its path, whether it is a folder, and its line: a file's summary of its text (14.3), or a
  folder's line (14.4). A file that can't be read has the summary "". While a tab shows a folder's page, no file is
  watched (5.8).
  - Must not: show an earlier selection's text or page after a later selection, whichever read finishes first (as
    5.5).
  - Example: a tree listing `a.md`, `specs/x.md` ("# X\n\nText here.") and `specs/b/README.md` ("Bee.");
    selecting `specs` → `detail` is `.folder` with the path `specs`, no purpose (nil), and the entries `x.md`
    (`specs/x.md`, a file, "Text here.") and `b` (`specs/b`, a folder, "Bee.").
  - Example: the reader throws `.notFound` for `specs/x.md` → its entry's summary is "", and the page still shows.
  - Example: selecting `specs` (its reads held back), then `a.md` (the reader returns "A") → `detail` shows "A",
    also once the reads for `specs` return.
  - Example: `a.md` selected and watched; selecting `specs` → the model watches nothing.
  - Example: in the running app, clicking `specs` in CLEARView's own folder shows its page; clicking a name on the
    page shows that spec's page, and clicking a file's name there shows the file. (Checked by hand in the running
    app.)
  - Decided: 2026-12-06. The owner asked (2026-12-06) for a folder's page in place of the file shown before: in a
    CLEAR project, what the folder is for; in any project, its files with a brief summary of each, each name a link
    that opens the file. The owner chose (2026-12-06) the summary's rule (14.3), and that the folders inside are
    listed too, after the files, each linked, with a line about it (14.4).

- [14.2] THE Viewer SHALL show a folder's page as a Markdown document (`folderPageDocument`) placed in the folder, at
  the path `<folder>/folder-page`, so that its links lead from the folder (markdown-view#4.1). Its text SHALL be:
  - "# " and the folder's path;
  - what the folder is for, if anything, as a paragraph;
  - if it holds files, "## Files", then an item for each: "- [", the name, "](./", the name, ")";
  - if it holds folders, "## Folders", then an item for each: "- [", the name, "/](./", the name, "/)";
  - after an item whose line isn't "", a backslash, a new line, two spaces and the line.

  The heading, the paragraph, each heading of a list and each list are separated by a blank line. In the text, a
  backslash goes before each `\`, `` ` ``, `*`, `_`, `[`, `]`, `<`, `>`, `&`, `~`, `|` and `#` of a name or a path. A
  line, and what the folder is for, keep their code spans and escaped backticks (14.3) and are escaped likewise
  elsewhere, with a backslash before a `-`, `+` or `=` at the start, or before a `.` or `)` after digits there.
  Outside code spans, a backslash also goes before the `:` of each `http://` and `https://` and the `.` of each `www.`
  in a name, a path, a line or what the folder is for, so that no bare address becomes a link. In an address, every
  character of the name but ASCII letters, digits, `-`, `.`, `_` and `~` is percent-encoded.
  - Must not: let a name, a path, a line or what the folder is for make a link, an image, HTML, emphasis, a heading
    or a list, or end a link's address.
  - Example: the page of `specs` with no purpose, the file `x.md` ("Text here.") and the folder `b` ("Bee.") →
    the text "# specs\n\n## Files\n\n- [x.md](./x.md)\\\n  Text here.\n\n## Folders\n\n- [b/](./b/)\\\n  Bee.\n",
    at the path `specs/folder-page`.
  - Example: the page of `docs` with the purpose "What `x` is." and the file `a.md` ("") → "# docs\n\nWhat `x`
    is.\n\n## Files\n\n- [a.md](./a.md)\n".
  - Example: a file named `a_b [1].md` → the item `- [a\_b \[1\].md](./a_b%20%5B1%5D.md)`; a folder named `#x` →
    `- [\#x/](./%23x/)`; the page of `my <notes>` → the heading `# my \<notes\>`.
  - Example: the line ``Use `a_b` and *c*.`` → ``Use `a_b` and \*c\*.``; `1. First` → `1\. First`; `- dash` →
    `\- dash`; ``Escaped \` tick`` → ``Escaped \` tick``.
  - Example: the line "See https://example.com and www.example.com." → "See https\\://example.com and
    www\\.example.com."; a folder named `www.site` → the item `- [www\.site/](./www.site/)`.
  - Example: in the running app, a folder's page follows the zoom and Dark Mode, and ⌘F finds in it, as in a
    document. (Checked by hand in the running app.)
  - Decided: 2026-12-06. The page is a document like any other, so it is shown, zoomed, searched and linked as one
    (markdown-view).

- [14.3] SUPERSEDED by 14.6 on 2026-12-07 (delta CV-7)

- [14.4] THE Viewer SHALL give each folder on a page a line: in a CLEAR project (5.9), for a spec's folder (one 5.9
  gives a clipboard), the summary of its `requirements.md`; else the summary of the first of its files, in the
  sidebar's order, named `README.md` or `README.markdown` in any letter case; else, in a CLEAR project, the first
  sentence of what it is for (14.5); else what it holds, counted: "1 file", "2 files", "1 folder", "3 folders",
  "2 files and 1 folder". A summary that is "", or whose file can't be read, gives way to the next.
  - Example: a folder `api` holding `README.md` ("# API\n\nThe API reference, generated from the code.") and
    `endpoints.md` → "The API reference, generated from the code."
  - Example: a folder holding only the folder `2026` → "1 folder"; one holding `a.md`, `b.md` and the folder `c` →
    "2 files and 1 folder".
  - Example: in CLEARView's own folder, a CLEAR project: `viewer-window` on the page of `specs` → the summary of
    `specs/viewer-window/requirements.md`; `deltas` on the page of `specs/viewer-window` → "Every change to this
    spec's clauses, one file per change: why it was made, which clauses it adds, supersedes or retires, and the
    questions it leaves for the owner."
  - Example: the same folders in a tree that doesn't list `clear/rules.md` → `viewer-window` has "1 file and 2
    folders", as it has no README.

- [14.5] WHILE the opened tree lists `clear/rules.md` (5.9), THE Viewer SHALL say what each of CLEAR's folders is for
  (`folderPurpose`), in a paragraph that starts with the sentence below: each folder 5.9 gives a symbol of its own,
  of the kind 5.9 chooses, except that `clear/deltas` has a paragraph of its own. Every other folder, and every
  folder of a tree that doesn't list `clear/rules.md`, SHALL have none (nil).
  - `clear`: "This project is built under CLEAR: each feature is a spec of numbered clauses, every change to a
    clause is recorded in a delta, and independent auditors check the code against the clauses."
  - `clear/roles`: "One file for each role in the process, such as the drafter, who writes the clauses, the
    builder, who writes the code, and the auditors, who write the evidence and review each change."
  - `clear/deltas`: "The changes to the process itself, one file each: to its rules, its roles and its tools."
  - `docs`: "Documentation for people."
  - `specs`: "The specs, one folder for each feature."
  - `specs/policies`: "Policies: specs that every unit keeps, such as what a rendered page may never do."
  - a spec: "A spec: one feature's numbered clauses in `requirements.md`, the source of truth for what its code
    does, with every change to them in `deltas` and the auditors' reviews of those changes in `findings`."
  - `deltas`: "Every change to this spec's clauses, one file per change: why it was made, which clauses it adds,
    supersedes or retires, and the questions it leaves for the owner."
  - `findings`: "The backward auditor's reviews of changes to this spec, one file per review, never edited
    afterwards."
  - a name ending in "notes": "Notes kept while the work was done, such as briefs and reports."
  - Example: in a tree listing `clear/rules.md`, `folderPurpose` of `specs/viewer-window/deltas` → a paragraph
    starting "Every change to this spec's clauses"; of `specs/deltas` → one starting "A spec:", as the path decides
    before the name (5.9); of `clear/deltas` → one starting "The changes to the process itself"; of `vendor` → nil.
  - Example: the same tree without `clear/rules.md` → nil for every folder.
  - Example: in the running app, the page of `clear` in CLEARView's own folder starts by saying what CLEAR is.
    (Checked by hand in the running app.)
  - Decided: 2026-12-06. Each paragraph says what the folder holds and how it changes, as `clear/rules.md` has it.
    After its first sentence, the wording is content.

- [14.6] THE Viewer SHALL summarize a file's text (`fileSummary`) by the opening sentences of its first paragraph,
  as plain text in which code spans are written as in Markdown:
  - Front matter, as Markdown Studio's converter reads it (markdown-view#1.11), is passed over: from a first line
    `---` to the next line `---` or `...`, each with nothing after it but spaces or tabs. A first line `---` with no
    such line after it, or with anything before its `---`, starts no front matter. Headings, code blocks (fenced, or
    indented by 4 spaces), HTML comments, tables, thematic breaks and link reference definitions are passed over
    too. As in the converter, only spaces or tabs may stand after a setext heading's underline, among and around a
    thematic break's marks, or after a list item's marker; a line with other white space there is text.
  - The first paragraph is the first other block that gives text: a paragraph; a block quote, less a GitHub
    alert's marker line, such as "[!NOTE]"; a list's first item; or an HTML block, without its tags, each `<code>`
    element as a code span, and with `&lt;`, `&gt;`, `&quot;`, `&#39;`, `&apos;`, `&nbsp;` and `&amp;` read.
  - Images are left out. Links, emphasis, strikethrough, inline HTML tags, character references and backslash
    escapes become the text they show. Each run of white space, no-break spaces included, becomes one space, and
    the text is trimmed.
  - A code span is written between runs of one more backtick than the longest run it holds, with a space inside
    each end where its text starts or ends with a backtick, or starts and ends with a space. A backtick outside a
    code span gets a backslash before it.
  - A sentence ends at a `.`, `!` or `?` outside code, with any closing quotes and brackets after it, where the text
    ends, or where a space follows and then a capital letter, a digit, an opening quote or bracket, or a code span.
    The last `.` of "e.g." or "i.e." ends no sentence.
  - The summary is as many whole sentences as fit in 200 characters, and at least the first. A first sentence
    longer than that is cut at its last space outside code within its first 200 characters, or, with no such
    space, after 199 characters, moved back to the start of a code span or escaped backtick that the cut would
    split, unless that span starts the text. Its trailing spaces, `,`, `;` and `:` are then dropped, and "…" added.
  - A text with no such block is summarized by its first heading's text, as a paragraph would be; a text with no
    heading either, by "".
  - Example: "---\ntitle: X\n---\n\n# Title\n\nFirst sentence here. Second one.\n" → "First sentence here. Second
    one."
  - Example: "# Only a heading\n" → "Only a heading"; "```\ncode only\n```\n" → ""; "" → "".
  - Example: "<p align=\"center\"><img src=\"logo.png\"></p>\n\n<h1 align=\"center\">Proj</h1>\n\n<p
    align=\"center\">A tool that does <code>x</code> &amp; y.</p>\n" → "A tool that does `x` & y."
  - Example: "[![Build](b.svg)](https://x) [![L](l.svg)](https://y)\n\nReal text." → "Real text."
  - Example: "Emphasis *here* and **there** and [a link](x.md)." → "Emphasis here and there and a link."
  - Example: "See <https://example.com/x> now." → "See https://example.com/x now."
  - Example: "Read the guide, e.g. `docs/a.md` first. Then go." and "Ends here. and continues." → each the same
    text.
  - Example: "> [!NOTE]\n> Useful information." → "Useful information."; "- First item text\n- Second\n" →
    "First item text".
  - Example: "| a | b |\n|---|---|\n| 1 | 2 |\n\nAfter the table." → "After the table."; "```\ncode\n```\n\nText
    after code." → "Text after code."; "Title\n=====\n\nBody text." → "Body text."
  - Example: "A `` code with ` backtick `` here." → "A ``code with ` backtick`` here."; "Type `` ` `` to start
    code." and "Escaped \\` backtick." → each the same text.
  - Example: 150 "a"s, ". B", 60 "b"s and "." → the 150 "a"s and "."; 150 "a"s, ". ", 40 "b"s and "." → the whole
    text; "word " 60 times, then "end." → 40 "word"s with a space between each, then "…" (200 characters).
  - Example: 250 "a"s and "." → 199 "a"s and "…"; 190 "a"s, a code span of 40 "c"s, 30 "b"s and "." → the 190
    "a"s and "…".
  - Example: "---\ntitle: X\n\nText." → "title: X"; "A&nbsp;&nbsp;b and c&#160;d." → "A b and c d."
  - Example: "--- \ntitle: X\n...\t\n\nText." → "Text."; " ---\ntitle: X\n\nbody: y\n---\n\nText." → "title: X"
    (a space before the first `---`, so no front matter); "---\ntitle: X\n  ...\n\nText." → "title: X ..." (no line
    closes it).
  - Example: "---\ntitle: X\n---\u{00A0}\n\nText." → "title: X ---" (a no-break space after the second `---`, so no
    front matter, and that line is text); "Title\n---\u{00A0}\n\nBody." → "Title ---"; "***\u{00A0}\n\nBody." →
    "***".
  - Decided: 2026-12-07 (delta CV-7). Front matter is read as the page reads it (markdown-view#1.11), so the lines a
    summary passes over as front matter are the ones the file's page shows in its front matter block.

### Requirement 15: Evidence

The Evidence section (12.11) shows a CLEAR project's evidence index (evidence, Requirements 1–3), clause first and
code second, for the person who checks the evidence at Gate 2 and asks of each clause: does a test really test it?
It only shows: Xcode stays the place to edit, run and debug the tests. "An evidence file's page" is the page an
evidence file (evidence#4.1) is shown as (15.8).

- [15.1] WHILE the sidebar shows Evidence, THE Viewer SHALL list the opened project's evidence index (evidence#1.1,
  #1.2): each spec as a row that opens to show its clauses, and each clause as a row that opens to show its tests,
  in the index's order. Every row SHALL start closed; which rows are open SHALL be the window's own, kept while it
  stays open, apart from the Files list's open folders. While the index is read for the first time, the section
  SHALL show that it is reading, and when it can't be read, why.
  - Example: with an evidence reader giving the specs `a` (clause 1.1, with the tests t1 and t2) and `b` (clauses
    2.1 and 2.2, with none), and a folder open whose tree lists `clear/rules.md`: setting `sidebarMode` to
    `.evidence` → `evidence` is `.read` with that index, and `expandedEvidence` is {}; then
    `setEvidenceRow("a", expanded: true)` and `setEvidenceRow("a#1.1", expanded: true)` → {"a", "a#1.1"}, and
    `expandedFolders` is as it was.
  - Example: a reader that throws `.unreadable("Permission denied")` → `evidence` is `.failed`, with a message
    holding "Permission denied".
  - Example: in the running app, with the CLEARView project open, choosing Evidence lists evidence, help,
    markdown-view, project-files, view-options, viewer-window and web-content-safety; opening viewer-window shows
    its clauses from 1.1, and opening its 5.14 shows that clause's five tests. (Checked by hand in the running app.)

- [15.2] THE Evidence list SHALL show beside each spec's name its Gate 2 state (evidence#2.4, #3.2): "Gate 2
  current" with a green checkmark, "Gate 2 lapsed" with an orange exclamation mark, or "No Gate 2 approval" in the
  secondary colour, with a help tag saying whose approval it is, for which ticket and on what day; and nothing for
  a Tier 3 spec.
  - Example: `evidenceGate2Label` of `.current` with the approval of CV-10 by "Sam" at "2026-12-08T11:02:25Z" →
    "Gate 2 current", `.good`, help "Approved as evidence for CV-10 by Sam on 2026-12-08"; of `.lapsed` with the
    same approval → "Gate 2 lapsed", `.warning`, help "Approved as evidence for CV-10 by Sam on 2026-12-08. The
    evidence has changed since."; of `.none` → "No Gate 2 approval", `.quiet`, help "clear-records holds no Gate 2
    approval for this spec"; of `.notApplicable` → nil.
  - Example: in the running app, with the CLEARView project open, viewer-window shows its Gate 2 state with its
    symbol and colour, its help tag naming the ticket, and help, of Tier 3, shows none. (Checked by hand in the
    running app.)

- [15.3] THE Evidence list SHALL show each clause's ID, then its statement (evidence#1.1) cut to one line, then its
  result in its spec's report (evidence#2.3): PASS in green, FAIL in red, NOT RUN in orange, BACKLOG and any other
  result in the secondary colour, or "No report" in the secondary colour when it has none; with the result's notes
  as its help tag.
  - Example: `evidenceResultLabel` of a clause whose result is PASS, with the notes "checked by hand by Sam on
    2026-12-08 (needs app)" → "PASS", `.good`, with those notes as help; FAIL → "FAIL", `.bad`; NOT RUN → "NOT RUN",
    `.warning`; BACKLOG → "BACKLOG", `.quiet`; another result, "SKIPPED" → "SKIPPED", `.quiet`; no result → "No
    report", `.quiet`, help "No report on clear-records lists this clause".
  - Example: in the running app, each clause row shows its ID, the start of its statement and its result in its
    colour. (Checked by hand in the running app.)

- [15.4] THE Evidence list SHALL flag each clause that no test is tagged with (evidence#1.2): an orange warning
  triangle and "No tests" in its row, beside its result, with the help tag "No audit test is tagged with this
  clause".
  - Example: `evidenceFlag` of a clause with no tests → "No tests", `.warning`, with that help; of one with a test →
    nil.
  - Example: in the running app, in a demo CLEAR project with a clause that no test cites, its row shows the
    triangle and "No tests". (Checked by hand in the running app.)

- [15.5] THE Evidence list SHALL show each test's name and, under it in the secondary colour, its comment
  (evidence#1.3) when it has one, and, when it is disabled, what it needs: "Needs " and its needs in name order,
  joined by ", ", or "Not run" when it names none.
  - Example: `evidenceTestNote` of a disabled test needing {display, app} → "Needs app, display"; of a disabled
    test needing nothing → "Not run"; of a test that isn't disabled → nil.
  - Example: in the running app, the tests of viewer-window#5.14 each show "Needs app" under their names. (Checked
    by hand in the running app.)

- [15.6] WHEN the user clicks a test in the Evidence list, THE Viewer SHALL show its file's page (15.8) in the
  current tab, with the tab's find bar shown holding the search `func <function>` (evidence#1.3), and that match
  made current, so that the page shows the test; or its page from the top, with the find bar as it was, when the
  test has no function. ⌘-click and double-click SHALL show it in a new tab, as for a listed file (10.4). When the
  file can't be read, the tab SHALL say so, naming the file, with the Evidence_Reader's reason, as for a listed file
  (5.6).
  - Example: in a folder whose tree lists `clear/rules.md`, with the tabs [README.md*], and the test t1 of
    `units/u/tests/audit/a/ATests.swift` with the function `aOneByHand`: `showEvidence(.test(t1))` → the tabs are
    [units/u/tests/audit/a/ATests.swift*], `detail` is `.evidenceFile` with the reader's file, `selection` and
    `windowSubtitle` are that path, and the find bar is shown, with the search "func aOneByHand".
  - Example: `openEvidenceInNewTab(.test(t1))` with the tabs [README.md*] → the tabs are [README.md,
    units/u/tests/audit/a/ATests.swift*].
  - Example: a reader that throws `.unreadable("Permission denied")` for `units/u/tests/audit/a/ATests.swift` →
    after `showEvidence(.test(t1))`, `detail` is `.message`, titled "Can't Read “ATests.swift”", with the text
    "Permission denied".
  - Example: in the running app, clicking a test of viewer-window#5.14 shows `ListKeyboardTests.swift` with the
    test's `func` line highlighted and in view, and "1 of 1" in the find bar. (Checked by hand in the running app.)

- [15.7] WHEN the user clicks a clause in the Evidence list, THE Viewer SHALL show its spec's `requirements.md`
  (evidence#1.1) in the current tab (5.10), with the tab's find bar shown holding the search `[<id>]`, and that
  match made current; and WHEN the user clicks a spec, its `requirements.md`, with the find bar as it was. ⌘-click
  and double-click SHALL show it in a new tab, as for a listed file (10.4).
  - Example: `showEvidence(.clause(spec: "a", id: "1.1"))` → the current tab shows `specs/a/requirements.md`, as a
    `.document`, `selection` is that path, and the find bar is shown, with the search "[1.1]".
  - Example: `showEvidence(.spec("a"))` → the current tab shows `specs/a/requirements.md`, and the find bar is as it
    was.

- [15.8] THE Viewer SHALL show an evidence file (evidence#4.1) as a page holding, in order: the file's name as a
  heading; its path; when it uses oracle or fixture files, "Uses:" and a link to each, named by its file's name; and
  then its whole text as a Swift code block, coloured as the page colours Swift (markdown-view#2.3), each line as it
  is in the file, in fences longer than any run of backticks in the text. The page is read-only, as every page is
  (markdown-view, Requirement 5).
  - Example: `evidenceFileDocument` of `units/u/tests/audit/a/ATests.swift`, holding "import Testing\n" and using
    `units/u/tests/audit/oracles/AOracle.swift` → the document at that path whose lines are `# ATests.swift`, a
    blank line, the path between backticks, a blank line, `Uses: [AOracle.swift](../oracles/AOracle.swift)`, a
    blank line, three backticks and `swift`, `import Testing`, and three backticks.
  - Example: a file holding a line of four backticks → fences of five; a file using none → no "Uses:" line; an
    oracle named `A Oracle.swift` → the link `[A Oracle.swift](../oracles/A%20Oracle.swift)`.
  - Example: in the running app, a test file's page shows the file in Swift's colours, as a Swift code block in a
    Markdown file is shown, under its "Uses:" links. (Checked by hand in the running app.)

- [15.9] WHILE the current tab shows an evidence file's page, THE Viewer SHALL show an "Open in Xcode" button, with
  a hammer symbol, in the toolbar in Edit in Markdown Studio's place (11.2), which can be pressed only while Xcode
  is installed; WHEN the user presses it, THE Viewer SHALL ask Xcode to open the shown file, and WHEN Xcode can't
  open it, say so in an alert naming the file, with the reason given, as for Markdown Studio (8.3).
  - Must not: show the button while a listed file or folder, or nothing, is shown; ask Xcode to open anything but
    the shown file.
  - Example: with an Xcode editor that says Xcode is installed, and the page of `units/u/tests/audit/a/ATests.swift`
    shown from `/tmp/P` → `xcodeButton` is `.enabled`, and `openInXcode()` asks it once to open
    `file:///tmp/P/units/u/tests/audit/a/ATests.swift`.
  - Example: with one that says Xcode isn't installed → `.disabled`, and `openInXcode()` asks nothing; with
    `README.md` shown → `.hidden`.
  - Example: an Xcode editor that throws an error whose `localizedDescription` is "The application can't be
    opened." → after `openInXcode()`, `alert` is a message titled "Can't Open “ATests.swift” in Xcode", with that
    text and no Open… button.
  - Example: in the running app, with a test's file shown, the toolbar's last button reads "Open in Xcode", and
    pressing it opens the file in Xcode. (Checked by hand in the running app.)

- [15.10] WHEN a link in an evidence file's page leads to a file the page lists under "Uses:", THE Viewer SHALL
  show that file's page in the current tab, from the top, with the find bar hidden; a link to anything else SHALL
  change nothing.
  - Example: the page of `units/u/tests/audit/a/ATests.swift` shown, which uses
    `units/u/tests/audit/oracles/AOracle.swift`: `openLinkedFile("units/u/tests/audit/oracles/AOracle.swift")` →
    `detail` is `.evidenceFile` for `AOracle.swift`, and the find bar is hidden; `openLinkedFile("README.md")`
    instead → nothing changes.

- [15.11] WHEN the sidebar's Evidence section is chosen, and WHEN its window becomes the key window while the
  sidebar shows Evidence, THE Viewer SHALL read the evidence index again (evidence#1.1), showing what it read last
  until then.
  - Example: with a reader that counts its readings: setting `sidebarMode` to `.evidence` → 1 reading;
    `windowDidBecomeKey()` → 2; setting `sidebarMode` to `.files`, then `windowDidBecomeKey()` → still 2.
  - Example: in the running app, with Evidence shown for a demo CLEAR project, adding a test that cites a clause
    to its tests in another app, then coming back to the window, shows the test under that clause. (Checked by hand
    in the running app.)

- [15.12] WHEN the user clicks in the Evidence list, THE list SHALL take keyboard focus wherever it was, and then
  the arrow keys SHALL move through it as through the Files list (5.14): Up and Down select the row above or below
  and show it (15.6, 15.7), Right opens a closed row, and Left closes an open row or, on a row that another holds,
  selects that row.
  - Must not: take keyboard focus without a click in the list.
  - Example: in the running app, after a click in the page and then on a spec, Right opens it, Down selects its
    first clause and shows its `requirements.md` at that clause, and Left selects the spec again. (Checked by hand
    in the running app.)

- [15.13] THE Viewer SHALL change no evidence file: no command, button or key of its SHALL edit, rename, move or
  delete one, and the Evidence list's rows SHALL have no shortcut menu.
  - Must not: hand an evidence file to Markdown Studio, a Markdown one that the Files list lists included: no Edit
    in Markdown Studio for one (8.5, 8.8), and no Edit All Files in Markdown Studio (8.5, 8.7) for a folder whose
    files are evidence; nor offer any command but Open in Xcode (15.9) that hands one to another app to open. (Show
    in Finder (5.13) only shows where a listed one is.)
  - Example: with an editor that says Markdown Studio is installed, in a folder whose tree lists `clear/rules.md`,
    `README.md` and `units/u/tests/audit/fixtures/notes.md`: showing `notes.md` → `editButton` is `.hidden`;
    `editMenuItem(for:)` of `units/u/tests/audit/fixtures/notes.md` → `.hidden`, and of
    `units/u/tests/audit/fixtures`, which holds no other file → `.hidden`; of `README.md` → `.editFile`. In a
    folder whose tree doesn't list `clear/rules.md`, the same `notes.md` → `.editFile`.
  - Example: in the running app, Control-clicking a row of the Evidence list shows no menu, and with a test's file
    shown, the toolbar offers Open in Xcode and no Edit in Markdown Studio. (Checked by hand in the running app.)
  - Decided: 2026-12-08. The owner's rule (2026-12-08): behaviour follows the CLEAR zone, not the file type.
    Evidence is the auditor's, so the app shows it and never changes it, whoever uses it.

- [15.14] SUPERSEDED by 15.17 on 2026-12-08 (delta CV-13)

- [15.15] WHILE the Evidence list shows an index whose records weren't read (evidence#2.1, #2.2), THE Evidence list
  SHALL show above its first spec one line saying why: "No git repository" when the opened folder holds no `.git`,
  "No clear-records branch" when its repository has no such branch, or "Can't read clear-records" in orange when
  the branch's files can't be read; with a help tag saying that the list shows no reports or approvals, or, for the
  last, giving the reader's reason. When the records were read, or the index has no specs, it SHALL show no such
  line.
  - Must not: be a row of the list: the line can't be selected or opened, and the arrow keys (15.12) pass over it.
  - Example: `evidenceRecordsNote(.read)` → nil; of `.noRepository` → "No git repository", `.quiet`, help "The
    opened folder holds no .git, so the list shows no reports or approvals"; of `.noRecordsBranch` → "No
    clear-records branch", `.quiet`, help "The repository has no clear-records branch, so the list shows no reports
    or approvals"; of `.unreadable("A git object on clear-records is damaged.")` → "Can't read clear-records",
    `.warning`, help "A git object on clear-records is damaged.", the reader's reason as it gives it.
  - Example: in the running app, a copy of a CLEAR project without its `.git` folder shows "No git repository"
    above its specs, and "No report" on each clause. (Checked by hand in the running app.)
  - Decided: 2026-12-08. Proposed in CV-13 and taken by the owner (2026-12-08): before it, a project whose records
    weren't read showed "No report" and "No Gate 2 approval" on every row, with no reason. One line says it once.

- [15.16] WHILE the current tab shows an evidence file, its page or that it can't be read (15.6, 15.17), THE Viewer
  SHALL watch that file (project-files, Requirement 6), and WHEN the watcher reports that it changed, SHALL read it
  again (evidence#4.1) and show its page (15.8) as 5.8 shows a listed file: scrolled where it was
  (markdown-view#1.9), with the tab's find bar, the sidebar and its rows left as they are; or, when it can't be read,
  say so as 15.6 does.
  - Must not: watch an evidence file that the current tab doesn't show, or read one again for a report about
    another file.
  - Example: in a folder whose tree lists `clear/rules.md`, after `showEvidence(.test(t1))`, the reader having
    given the text "one" for `units/u/tests/audit/a/ATests.swift` → the model watches
    `/tmp/P/units/u/tests/audit/a/ATests.swift`; the reader now gives "two", and the watcher reports that file →
    `detail` is `.evidenceFile` with "two", and the tabs, `sidebarMode` and `expandedEvidence` are as they were.
  - Example: then the reader throws `.unreadable("Gone")`, and the watcher reports the file → `detail` is the
    message "Can't Read “ATests.swift”" with the text "Gone"; the reader then gives "back", and the watcher reports
    the file again → `detail` is `.evidenceFile` with "back".
  - Example: then selecting `README.md` in the same tab → the model has stopped watching `ATests.swift`, and
    watches `/tmp/P/README.md`.
  - Example: in the running app, with a test's file shown, a change saved to that file in Xcode shows within 2
    seconds, scrolled where it was. (Checked by hand in the running app.)
  - Decided: 2026-12-08. Proposed in CV-13 and taken by the owner (2026-12-08): before it, a page showed its file as
    read when it was shown, so a test edited in Xcode showed its old text until its tab was made again.

- [15.17] WHEN a tab showing an evidence file's page is made again, by New Tab (10.3) or by Move Tab to New Window
  (10.14), THE Viewer SHALL show that file's page, read again, as those clauses show a listed file; and, when it can
  no longer be read, SHALL say so in that tab, naming the file, as 15.6 does, the tab keeping the file's path.
  - Must not: show another file in its place, such as the one that opening the folder shows.
  - Example: in a folder whose tree lists `clear/rules.md`, with the tabs [units/u/tests/audit/a/ATests.swift*]
    showing that file's page: `newTab()` → the tabs are [units/u/tests/audit/a/ATests.swift,
    units/u/tests/audit/a/ATests.swift*], the new one's `detail` `.evidenceFile` for it, and the reader asked for it
    again.
  - Example: `movedTab` of one of two such tabs → its `isEvidenceFile` is true; `open` of it in a new model → that
    model's tabs are [units/u/tests/audit/a/ATests.swift*], showing that file's page, with the find bar hidden.
  - Example: the same, the reader throwing `.unreadable("Gone")` for the file when the new model reads it → that
    model's tabs are [units/u/tests/audit/a/ATests.swift*], and its `detail` is the message "Can't Read
    “ATests.swift”" with the text "Gone".
  - Example: `newTab()` on such a tab, the reader then throwing `.unreadable("Permission denied")` → the tabs are
    [units/u/tests/audit/a/ATests.swift, units/u/tests/audit/a/ATests.swift*], and the new one's `detail` is the
    message "Can't Read “ATests.swift”" with the text "Permission denied".
  - Decided: 2026-12-08. Proposed in CV-13 and taken by the owner (2026-12-08). 15.14 had Move Tab to New Window
    show what opening the folder shows when the file couldn't be read, where New Tab said so: a new window showing
    another file hid that the file couldn't be read. The CV-11 auditor asked what such a tab keeps: the file's path,
    so the tab bar names the file.

- [15.18] WHEN the Viewer says that it can't read an evidence file (15.6, 15.16, 15.17), THE message's text SHALL be
  the Evidence_Reader's reason: for a file it can't read, the reason it gives; when the opened folder no longer
  holds `clear/rules.md`, "The folder no longer holds clear/rules.md."; and for a file outside
  `units/<unit>/tests/audit/`, "It isn't in a units/<unit>/tests/audit folder.".
  - Example: a reader that throws `.notACLEARProject` for `units/u/tests/audit/a/ATests.swift` → after
    `showEvidence(.test(t1))`, `detail` is the message "Can't Read “ATests.swift”" with the text "The folder no
    longer holds clear/rules.md."; one that throws `.notAnEvidenceFile` → the text "It isn't in a
    units/<unit>/tests/audit folder.".
  - Decided: 2026-12-08. The CV-11 auditor asked: 15.6 says "with the Evidence_Reader's reason", which only an
    unreadable file gives in words. These are the texts 1.2.2 shows.

- [15.19] THE Evidence list SHALL show, in the row of a clause whose report says how its check on the built product
  stands (evidence#2.5), after its result, in the secondary colour and with a symbol, who checked it: "By hand", with
  a hand ("hand.point.up.left"), when a person did; "Observed", with an eye ("eye"), when the auditor did; or "By W",
  with a circle ("circle"), for another word W; or, when no one did, whom it waits for: "Waits for a person", "Waits
  for the auditor" or "Waits for W", with an hourglass ("hourglass"); and nothing when it says neither. Its help tag
  SHALL say "Checked by a person on the built product"; "Observed by the auditor on the built product, in <its
  observation's file>. Click to see the observation.", or "Observed by the auditor on the built product" when the
  report names none; "Checked by W on the built product"; or "Not checked on the built product yet: it waits for a
  person", "… for the auditor" or "… for W". The row's clause ID SHALL stay whole, its statement giving way to what
  follows it.
  - Must not: show it for a clause whose report row has no `product_check`, as in a report from before PROC-18.
  - Example: `evidenceProductCheckLabel` of a clause whose result is PASS, checked by a person → "By hand",
    "hand.point.up.left", help "Checked by a person on the built product", and no observation; checked by the auditor
    with the observation `specs/a/observed/1.5-11.md` → "Observed", "eye", help "Observed by the auditor on the built
    product, in specs/a/observed/1.5-11.md. Click to see the observation.", and that observation; checked by the
    auditor with no observation named → "Observed", "eye", help "Observed by the auditor on the built product", and
    no observation; checked by "team" → "By team", "circle".
  - Example: of a clause whose result is NOT RUN, checked by no one and waiting for the auditor → "Waits for the
    auditor", "hourglass", help "Not checked on the built product yet: it waits for the auditor"; waiting for no one
    either, or with no product check → nil.
  - Example: in the running app, in a demo CLEAR project whose report has a clause checked by hand, one observed by
    the auditor and one waiting for a person, opening their spec in the Evidence list shows "By hand", "Observed" and
    "Waits for a person" after their results, in grey, each with its symbol and help tag. (Checked by hand in the
    running app.)
  - Decided: 2026-12-10 (delta CV-16). CLEAR 0.5 has a person check on the built product the NOT RUN clauses that a
    release's deltas add or change, and the auditor observe the rest (PROC-16). The report's PASS is the same either
    way, so the row says which, from the report's own field (PROC-18), and not from the words of its notes, which
    stay its result's help tag (15.3).

- [15.20] WHEN the user clicks the "Observed" of a clause whose report names the file of its observation (15.19), THE
  Viewer SHALL show the observation: that file in the current tab, as a link to it shows it (5.11), with the find bar
  shown holding the observation's heading, "C pass" or "C fail" for the clause C, or "C" when the file holds no
  observation of it or can't be read; and ⌘-click SHALL show it so in a new tab. A file holds the auditor's
  observation of C when one of its lines reads `## C pass` or `## C fail`, with nothing after it but spaces and tabs,
  as the auditor writes it (PROC-16); the observation is the lines after the first such line, up to the next line
  that starts `## ` or the end, without the blank lines, those that hold nothing but spaces and tabs, at either end.
  A file that the tree doesn't list SHALL change nothing.
  - Example: `clauseObservation("1.1", in: "---\nbuild: 1.5 (11)\n---\n## 1.1 pass\nSteps: Opened the demo.\nSeen:
    Its page.\n\n## 1.12 fail\nSeen: Nothing.\n")` → the heading "1.1 pass" and the text "Steps: Opened the
    demo.\nSeen: Its page."; of "1.12" → "1.12 fail" and "Seen: Nothing."; of "1.1" in "## 1.1 pass\n\t\nSeen: It.\n
    \t\n" → "1.1 pass" and "Seen: It."; of "1.1" in "## 1.1 pass \t\nSeen: It.\n" → "1.1 pass" and "Seen: It."; of
    "1.2", or of "1.1" in a text whose heading reads `## 1.1 passed` or `### 1.1 pass` → nil.
  - Example: in a folder whose tree lists `specs/a/observed/1.5-11.md`, with the tabs [README.md*]:
    `showObservation("1.1", in: "specs/a/observed/1.5-11.md")` → the tabs are [specs/a/observed/1.5-11.md*], with the
    find bar shown holding the search "1.1 pass"; with the path `specs/a/observed/gone.md`, which the tree doesn't
    list → nothing changes.
  - Example: in the running app, clicking "Observed" on an observed clause shows its observation file, scrolled to
    the clause's heading, with the find bar holding it. (Checked by hand in the running app.)
  - Decided: 2026-12-10 (delta CV-16). The brief for CLEAR 0.5 asks the Evidence list to open the observation. It
    shows the file as a link shows it, at the clause, as a clause is shown at its ID (15.7). The backward check asked
    (2026-12-10) about a heading with spaces after it, which `clear/bin/clear` takes as an observation, as a
    CommonMark heading drops them, and about a file that can't be read.

- [15.21] THE Evidence list SHALL mark its selected row, a spec, a clause or a test, by a light tint of the accent
  colour behind the row while the list has keyboard focus in the active window, and by a grey one otherwise, the
  row's text, symbols and labels keeping their colours (15.2 to 15.5, 15.19), as the Tasks list marks its selected
  task (16.7).
  - Must not: draw the selected row in the accent colour with its text in white.
  - Example: in the running app, clicking a clause whose result is PASS and that was checked by hand marks its row
    with a light tint of the accent colour, its ID and statement in the primary colour, PASS in green and "By hand"
    in grey; clicking in the page then turns the tint grey. (Checked by hand in the running app.)
  - Decided: 2026-12-13 (delta CV-17). The owner found (2026-12-13) the list's own selection, the accent colour, hard
    to read with PASS in green and "By hand" in grey on it, and chose the Tasks list's light tint.

### Requirement 16: Tasks

The Tasks section (12.12) shows what remains to be done in a CLEAR project, as `clear/bin/clear todo` last wrote it
(evidence, Requirement 6), for the person who asks: what is waiting on me? It also lets the person check a task off.
Once they allow it for the project, the Viewer runs the project's own `clear/bin/clear` (evidence, Requirement 7) to
bring the list up to date and, after they confirm what will run, to carry out a task, first asking it what it can do
(16.17). Each task still names its command, to copy and run elsewhere. Examples use the model made by
`makeModel(scanner:reader:watcher:editor:searcher:revealer:evidence:clear:xcode:)`, its evidence reader and its clear
runner under the test's control.

- [16.1] SUPERSEDED by 16.14 on 2026-12-09 (delta CV-14)

- [16.2] SUPERSEDED by 16.18 on 2026-12-10 (delta CV-16)

- [16.3] SUPERSEDED by 16.15 on 2026-12-09 (delta CV-14)

- [16.4] WHEN the user clicks a task's copy button, or chooses Copy Command from its shortcut menu, THE Viewer SHALL
  put the task's command on the general pasteboard as plain text, in place of what it held. After a click, the
  button SHALL show a green checkmark in place of its symbol, with the help tag "Copied", for 1.5 seconds, then its
  symbol again, and VoiceOver SHALL say "Copied"; a click in that time copies again and keeps the checkmark for 1.5
  seconds from then. A task with no command SHALL have no copy button and no Copy Command, and one with neither a
  command nor an action (16.11) no shortcut menu.
  - Example: `copyCommand("clear/bin/clear todo", to: pasteboard)`, with a pasteboard holding other text → it holds
    the string "clear/bin/clear todo", and nothing else.
  - Example: in the running app, clicking a task's copy button turns it into a green checkmark, whose help tag is
    "Copied", for a moment, then back into the copy symbol; pasting in Terminal then gives its whole command. Copy
    Command from the task's shortcut menu copies it too, and shows no checkmark. (Checked by hand in the running
    app.)
  - Decided: 2026-12-09. The owner asked (2026-12-09) for a sign that a click on the copy button copied the
    command. Copy Command shows none: its menu closes as it's chosen, as every menu does.

- [16.5] WHEN the user clicks a task, THE Viewer SHALL show what it is about in the current tab: for a task with a
  spec and a clause, the spec's `requirements.md` at that clause, as 15.7 shows a clause; else, for one with a path
  the tree lists, that file or folder, as a link to it shows it (5.11); else, for one with a spec, the spec in the
  Evidence list: the sidebar showing Evidence with the spec's row open, and the spec's `requirements.md` shown, as
  15.7 shows a spec. ⌘-click and double-click SHALL show it in a new tab, as for a listed file (10.4). A task with
  none of these, or whose path the tree doesn't list and that has no spec, SHALL change nothing.
  - Example: in a folder whose tree lists `clear/rules.md` and `specs/a/deltas/CV-1-add.md`, with the tabs
    [README.md*]: `showTask` of a task with the path `specs/a/deltas/CV-1-add.md` → the tabs are
    [specs/a/deltas/CV-1-add.md*], `detail` is `.document` with its text, and `sidebarMode` is still `.tasks`.
  - Example: `showTask` of a task with the spec `a` and the clause 1.1 → the current tab shows
    `specs/a/requirements.md`, with the find bar shown holding the search "[1.1]".
  - Example: `showTask` of a task with the spec `a` and no clause or path → `sidebarMode` is `.evidence`,
    `expandedEvidence` holds "a", and the current tab shows `specs/a/requirements.md`.
  - Example: `openTaskInNewTab` of the first task, with the tabs [README.md*] → [README.md,
    specs/a/deltas/CV-1-add.md*].
  - Example: `showTask` of a task with the path `specs/a/gone.md`, which the tree doesn't list, and no spec →
    nothing changes.
  - Decided: 2026-12-08. From the owner's proposal (2026-12-08): a Gate 2 task opens its spec's evidence, a Gate 1
    task its delta, which names its clauses, and a process delta's task the delta. The fields a task holds say which
    (PROC-9), so that a kind the app doesn't know still shows what it names.

- [16.6] SUPERSEDED by 16.16 on 2026-12-09 (delta CV-14)

- [16.7] WHEN the user clicks in the Tasks list, THE list SHALL take keyboard focus wherever it was, and then Up and
  Down SHALL select the task above or below, passing over the headings and lines that aren't tasks, without showing
  it; Return SHALL show the selected task as a click does (16.5); and Right and Left SHALL change nothing. The
  selected task SHALL be marked by a light tint of the accent colour behind its row while the list has keyboard focus
  in the active window, and by a grey one otherwise, its text and buttons keeping their colours.
  - Must not: take keyboard focus without a click in the list; show a task that Up or Down selects; draw the
    selected task in the accent colour with its text in white.
  - Example: in the running app, after a click in the page and then on the first task, Down selects the next task,
    in the next section when the first was the last of its own, leaving the tab as it was; Return then shows it.
    (Checked by hand in the running app.)
  - Example: in the running app, clicking a task marks its row with a light tint of the accent colour, its title,
    why and command in their usual colours and its buttons as 16.11 colours them; clicking in the page then turns
    the tint grey. (Checked by hand in the running app.)
  - Decided: 2026-12-08. Showing a task may move the sidebar to Evidence (16.5), so the keys only select, unlike the
    Files list's (5.14), and Return shows. The owner found (2026-12-09) the table's own selection, the accent colour
    with the row's text and buttons in white on it, hard to read, and chose a light tint.

- [16.8] THE Viewer SHALL run no program but the opened project's `clear/bin/clear`, through the Clear_Runner
  (evidence#7.2), and that only to refresh the list (16.6, 16.9) or to carry out an action the person has confirmed
  (16.12), and only while the project is allowed (16.10). No button, key or menu item of the Tasks section SHALL
  itself write `clear/todo.json`, a record or any other file.
  - Must not: carry out an action without the person's confirmation.
  - Example: with an evidence reader whose list isn't out of date, a clear runner that allows the folder, a Markdown
    Studio editor and an Xcode under the test's control, in a folder whose tree lists `clear/rules.md`: choosing
    Tasks, then `showTask` of each task in the list → the runner ran nothing, and neither Markdown Studio nor Xcode
    was asked to open anything.
  - Decided: 2026-12-08. The owner's rule (2026-12-08, in the proposal): no one-click approve. `clear approve` and
    `clear handcheck` are the person's steps, and the gates exist so that the person looks before approving. The
    owner then asked (2026-12-08) to check tasks off in the list, and chose to turn the App Sandbox off (7.7) so
    that the app runs `clear` itself; each action still waits for the person's confirmation, which shows what will
    run (16.12).

- [16.9] WHEN the user clicks the Refresh button (16.1, 16.3), THE Viewer SHALL refresh the list: once the project is
  allowed (16.10), run `clear/bin/clear todo` (evidence#7.2) in its turn (16.13), then read the list again, whether or
  not the run succeeded; and SHALL show "Updating…" (16.3) from the click until the list has been read. A refresh
  asked for while another runs or waits (16.13) SHALL join it, and run nothing more. WHEN `clear/bin/clear todo`
  doesn't succeed, it SHALL show an alert titled "Couldn't refresh the Tasks list", whose text is the last 20 lines of
  its output, where a line break at its end starts no line, or why it didn't run.
  - Example: with a clear runner that allows `/tmp/P`: `refreshTasks()` → the runner ran ["todo"] in `/tmp/P` once,
    and then the list was read. `refreshTasks()` twice before that run ends → the runner ran ["todo"] once, and
    both tasks finish once the list has been read.
  - Example: a run that exits with 1, with the output "line 1" to "line 30", one per line → `alert` is titled
    "Couldn't refresh the Tasks list", with the text "line 11" to "line 30", one per line; a runner that throws
    `.noClearCommand` → an alert with that title, saying that the project has no `clear/bin/clear`.
  - Example: in the running app, in an allowed demo CLEAR project with no list yet, clicking Refresh shows
    "Updating…", then the list. (Checked by hand in the running app.)

- [16.10] WHEN the Viewer is about to run the project's `clear/bin/clear` for a click (16.9, 16.13) and the project
  isn't allowed (evidence#7.1), THE Viewer SHALL first ask, in a sheet titled "Run this project's clear command?",
  with the text "CLEARView runs clear/bin/clear in <the folder's name> to bring the Tasks list up to date and to carry
  out the tasks you check off. It's a script in the project, so allow it only for a project you trust.", and the
  buttons Cancel, the default, and Allow. Allow SHALL allow the project and go on; Cancel SHALL run nothing. WHILE the
  project is allowed, the shortcut menu of 16.3's line SHALL hold "Don't Run This Project's clear", which stops
  allowing it, and stops what runs and drops what waits, as opening another folder does (16.13).
  - Must not: run the project's `clear/bin/clear` before it is allowed.
  - Example: with a clear runner that doesn't allow `/tmp/P`: `refreshTasks()` → `clearPermissionQuestion` is "P",
    and nothing ran; `answerClearPermissionQuestion(allow: true)` → the runner allows `/tmp/P`, and then ran
    ["todo"]; with `allow: false` instead → nothing ran, `/tmp/P` isn't allowed, and `clearPermissionQuestion` is
    nil.
  - Example: with a runner that allows `/tmp/P`: `isClearAllowed` is true; `setClearAllowed(false)` → the runner no
    longer allows it, and `isClearAllowed` is false. With an action running and another waiting,
    `setClearAllowed(false)` → the run is stopped, `runningTask` is nil, `waitingTasks` is empty, `alert` is nil,
    and nothing more runs, not ["todo"] either.
  - Example: in the running app, the first Refresh in a demo CLEAR project asks, and Allow refreshes the list; after
    the app is quit and opened again, Refresh doesn't ask; after Don't Run This Project's clear, it asks again.
    (Checked by hand in the running app.)
  - Decided: 2026-12-08 (delta CV-12). A project's `clear/bin/clear` is the project's own code, so the person allows
    it once for each project they trust (evidence#7.1). Until then, the list shows what was written last, and
    nothing runs without a click.

- [16.11] SUPERSEDED by 16.25 on 2026-12-22 (delta CV-26)
- [16.12] SUPERSEDED by 16.19 on 2026-12-10 (delta CV-16)

- [16.13] SUPERSEDED by 16.24 on 2026-12-21 (delta CV-25)

- [16.14] SUPERSEDED by 16.20 on 2026-12-10 (delta CV-16)

- [16.15] THE Tasks list SHALL show above its sections one line saying how current the list is (evidence#6.2), with
  a Refresh button at its end (16.9), an arrow going round with the help tag "Refresh the list with clear/bin/clear
  todo": "Up to date" in the secondary colour, with the help tag "Written by clear/bin/clear todo at <written_at>";
  "Out of date" in orange, with the help tag "Files or branches have changed since clear/bin/clear todo wrote this
  list at <written_at>. Refresh to bring it up to date."; or, with no list, "No list yet" in the secondary colour,
  with the help tag "Refresh to write the list with clear/bin/clear todo". While the list is being refreshed (16.9),
  the line SHALL say "Updating…" in the secondary colour, with the help tag "Bringing the list up to date with
  clear/bin/clear todo", and a small progress indicator in place of the button. WHEN the opened folder holds no git
  repository (evidence#6.4), the line SHALL say "No git repository" in the secondary colour, with the help tag "The
  opened folder holds no .git, so clear/bin/clear can't list what remains to be done", and no Refresh button.
  - Must not: be a row of the list: the line can't be selected or shown, and the arrow keys (16.7) pass over it.
  - Example: `tasksListNote` of a list written at "2026-12-08T21:04:05Z" that isn't out of date → "Up to date",
    `.quiet`, help "Written by clear/bin/clear todo at 2026-12-08T21:04:05Z"; of the same list out of date → "Out of
    date", `.warning`, help "Files or branches have changed since clear/bin/clear todo wrote this list at
    2026-12-08T21:04:05Z. Refresh to bring it up to date."; of nil → "No list yet", `.quiet`, help "Refresh to write
    the list with clear/bin/clear todo".
  - Example: in the running app, after a spec of a demo CLEAR project that isn't allowed (16.10) is edited in
    another app, coming back to the window shows "Out of date" in orange, with the Refresh button; in a copy of the
    project with no `.git`, the line says "No git repository" in grey, with that help tag and no Refresh button.
    (Checked by hand in the running app.)
  - Decided: 2026-12-09 (delta CV-14). With no `.git`, `clear/bin/clear` can't run (16.16), so a Refresh button
    would only show its error; the line says why instead, in the words of the Evidence list's line (15.15).

- [16.16] WHEN the sidebar's Tasks section is chosen, WHEN a CLEAR project is opened in a window whose sidebar shows
  Tasks, and WHEN the window becomes the key window while the sidebar shows Tasks, THE Viewer SHALL ask the evidence
  reader whether the opened folder holds a git repository (evidence#6.4) and, when it does, read the list (evidence,
  Requirement 6), showing what it read last until then; and when the list it reads then is out of date, or there is
  none, and the project is allowed (16.10), it SHALL refresh the list (16.9), unless a refresh already runs or waits
  (16.13), or, since the folder was opened in the window, a refresh has ended with 16.9's alert and none has
  succeeded after it. WHILE the sidebar shows Tasks, THE Viewer SHALL watch the project's `clear/todo.json`
  (project-files, Requirement 6) and, WHEN the watcher reports that it changed, ask and read the list again in the
  same way, without refreshing it. WHEN the reader says that the opened folder holds no git repository, THE Viewer
  SHALL stop what runs, with no alert, and drop what waits and any question 16.10 asks, as when another folder
  opens (16.13).
  - Must not: watch `clear/todo.json`, read the list or refresh it while the sidebar shows another section; refresh
    the list of a project that isn't allowed but for a click (16.9); refresh it after a reading that follows a
    refresh (16.9) or a report of the watcher, whatever that reading gives; once a refresh has ended with 16.9's
    alert, refresh it but for a click (16.9) or an action (16.13), until a refresh succeeds or a folder is opened in
    the window; in a folder that the evidence reader last said holds no git repository, read the list, run
    anything, even for a click (16.9) or an action (16.13), or ask 16.10's question.
  - Example: with a reader that counts its readings of the list, in the folder `/tmp/P`, whose tree lists
    `clear/rules.md`: setting `sidebarMode` to `.tasks` → 1 reading, and the model watches `/tmp/P/clear/todo.json`;
    `windowDidBecomeKey()` → 2; the watcher reports that file → 3; setting `sidebarMode` to `.files` → the model no
    longer watches it, and `windowDidBecomeKey()` → still 3.
  - Example: with a reader whose list is out of date, and a clear runner that allows `/tmp/P` and counts its runs:
    setting `sidebarMode` to `.tasks` → the runner ran ["todo"] in `/tmp/P` once, and the list was read again after
    it; the watcher then reporting `clear/todo.json` → no other run. With a list that isn't out of date, or a runner
    that doesn't allow `/tmp/P` → no run.
  - Example: with a reader that gives no list, and a runner that allows `/tmp/P` and whose ["todo"] exits with 1:
    setting `sidebarMode` to `.tasks` → the runner ran ["todo"] once, and `alert` is titled "Couldn't refresh the
    Tasks list"; then, three times, setting `alert` to nil and calling `windowDidBecomeKey()` → still once, and no
    alert; `refreshTasks()` → twice, with the alert again. With ["todo"] then exiting with 0, and the reader giving
    a list that is out of date: `refreshTasks()` → three times; `windowDidBecomeKey()` → four times.
  - Example: with a reader that says `/tmp/P` holds no git repository, and a runner that allows `/tmp/P`: setting
    `sidebarMode` to `.tasks`, then `windowDidBecomeKey()` → `tasks` is `.noRepository`, the list was read 0 times,
    nothing ran, and `clearPermissionQuestion` is nil; the same with a runner that doesn't allow `/tmp/P`. Then
    `refreshTasks()`, or `perform` of a task's action → still nothing ran, and `clearPermissionQuestion` is nil.
  - Example: with a reader that says `/tmp/P` holds a git repository, and a runner that doesn't allow `/tmp/P`:
    setting `sidebarMode` to `.tasks`, then `refreshTasks()` → `clearPermissionQuestion` is "P"; the reader then
    saying that it holds none, and `windowDidBecomeKey()` → `clearPermissionQuestion` is nil, and
    `answerClearPermissionQuestion(allow: true)` → nothing ran. With a runner that allows `/tmp/P` and holds its
    runs, a `refreshTasks()` that runs and an action that waits after it: the reader saying that `/tmp/P` holds
    none, and `windowDidBecomeKey()` → the run is stopped, with no alert, and the action never runs.
  - Example: in the running app, with Tasks shown for an allowed demo CLEAR project, recording in Terminal an
    approval that the list asks for, then coming back to the window, shows "Updating…" and then the list without
    that task, within 5 seconds. (Checked by hand in the running app.)
  - Example: in the running app, in an allowed clone of a demo CLEAR project whose `clear/bin/clear` was made not
    executable (`chmod -x`), choosing Tasks shows the alert "Couldn't refresh the Tasks list" once: after OK it
    doesn't come back, coming back to the window runs nothing, and clicking Refresh shows it again. (Checked by hand
    in the running app.)
  - Decided: 2026-12-09 (delta CV-14). On another Mac, a project downloaded from GitHub as a ZIP, with no `.git`,
    showed the alert again each time it was closed: its `clear/bin/clear` stops at once there, as it first asks git
    for the repository's top folder, and closing the alert made the window key, which refreshed the list again. A
    refresh that ends with the alert now waits for a click, whatever made it fail, and a folder with no git
    repository runs nothing (16.14, 16.15). The backward check found (2026-12-09) that a question 16.10 asked before
    a folder lost its `.git` stayed open, with only an untested check keeping its Allow from running; a folder found
    to hold none now stops what runs and drops what waits and its question, as another folder does (16.13).

- [16.17] WHEN the Viewer is about to run the project's `clear/bin/clear` with the arguments of a refresh, `todo`
  (16.9), or of an action (16.13), THE Viewer SHALL first run it with the argument `capabilities`, as part of that
  run, in its turn, and read what it lists (evidence#8.1); and SHALL then run those arguments only when it lists a
  subcommand that covers them, or when it lists nothing or what it lists can't be read. The run with `capabilities`
  SHALL be part of that run: "Updating…" (16.15) or "Running…" (16.13) SHALL show during it, and what stops that run
  (16.10, 16.13, 16.16) SHALL stop it, after which nothing more SHALL run. WHEN it doesn't run, as when the project
  has no `clear/bin/clear` or it can't be started (evidence#7.2), THE Viewer SHALL run the arguments as it would
  without it, so that the alert of 16.9 or 16.13 says why. A subcommand covers the arguments when its words, split at
  spaces, are their first words, each the same (`clearCovers`). WHEN it lists subcommands, none of which covers the
  arguments, or no subcommands at all (evidence#8.1), THE Viewer SHALL run nothing more, and say which subcommand
  this project's command lacks, the arguments' first, in place of the alert of 16.9 or 16.13: for a refresh, the line
  (16.15) SHALL say "No todo" in the secondary colour, with the help tag "This project's clear/bin/clear has no todo,
  so CLEARView can't bring this list up to date", in place of what 16.15 says, until a refresh finds `todo` or
  another folder opens; the list SHALL stay as it was read; and the refresh SHALL count, for 16.16, as one that ended
  with 16.9's alert. For an action, the alert "Couldn't carry out the task" SHALL say "This project's clear/bin/clear
  has no S, so CLEARView can't carry out this task." for the subcommand S, and no refresh SHALL follow (16.13). WHILE
  what the command listed last is nothing, or can't be read, THE line SHALL have under it, in the secondary colour,
  "This project's clear/bin/clear doesn't say what it can do, so CLEARView runs it as before.", with the help tag
  "clear/bin/clear capabilities didn't succeed, as in a command from before CLEAR 0.5", or why what it printed can't
  be read.
  - Must not: run `capabilities` but just before a refresh's or an action's run, or in a folder that isn't allowed
    (16.10) or holds no git repository (16.16); run arguments that no listed subcommand covers; read the command's
    help text or version numbers.
  - Example: `clearCovers("todo", ["todo"])` → true; `clearCovers("worktree auditor", ["worktree", "auditor", "a"])`
    → true; `clearCovers("worktree auditor", ["worktree", "builder"])`, `clearCovers("todo", ["todos"])`,
    `clearCovers("todo", [])` and `clearCovers("", ["todo"])` → false.
  - Example: with a clear runner that allows `/tmp/P`, whose ["capabilities"] gives the status 0 and `{"format": 1,
    "subcommands": ["todo", "handcheck"]}`: `refreshTasks()` → the runner ran ["capabilities"], then ["todo"], and
    then the list was read; `perform` of a task's pass action ["handcheck", "a#1.1", "--result", "pass", "--note"]
    with the note "ok" → it ran ["capabilities"], the action with "ok" after it, then ["capabilities"] and ["todo"]
    for the refresh after it.
  - Example: with that runner's ["capabilities"] listing only ["handcheck"]: `refreshTasks()` → it ran only
    ["capabilities"], `alert` is nil, `tasksLack` is "todo", and `tasksLackNote("todo")` is "No todo", `.quiet`, with
    that help tag; `perform` of an approve action ["approve", "CV-1"] → it ran only ["capabilities"], and `alert` is
    titled "Couldn't carry out the task", with the text "This project's clear/bin/clear has no approve, so CLEARView
    can't carry out this task." The same with `{"format": 1, "subcommands": []}`: `refreshTasks()` → it ran only
    ["capabilities"], and `tasksLack` is "todo".
  - Example: with a runner whose ["capabilities"] exits with 2: `refreshTasks()` → it ran ["capabilities"], then
    ["todo"]; `clearCapabilities` is `.listsNothing`, and `clearCapabilitiesNote(.listsNothing)` is "This project's
    clear/bin/clear doesn't say what it can do, so CLEARView runs it as before.", `.quiet`; of `.lists(["todo"])` or
    nil → nil.
  - Example: with a runner whose ["capabilities"] and ["todo"] throw `.noClearCommand`: `refreshTasks()` → it ran
    ["capabilities"], then ["todo"], and `alert` is titled "Couldn't refresh the Tasks list", saying that the project
    has no `clear/bin/clear`. With a runner that holds ["capabilities"]: while it's held after `refreshTasks()`,
    `isRefreshingTasks` is true; then `setClearAllowed(false)` → nothing more runs, and `alert` is nil. While it's
    held after `perform` of an action, `runningTask` is the task's id; then `stopRunningTask()` → the action doesn't
    run, no refresh follows, and `alert` is nil.
  - Example: in the running app, in an allowed clone of this project at a commit from before CLEAR 0.5, such as
    main's 8326154, Refresh lists the tasks, with the note under the line; in an allowed demo project whose
    `clear/bin/clear capabilities` lists no `todo`, Refresh shows "No todo" in grey, with its help tag, and no alert.
    (Checked by hand in the running app.)
  - Decided: 2026-12-10 (delta CV-16). CLEAR 0.5: a tool runs `clear capabilities` and uses only what it lists, and
    for anything missing says which subcommand the project's command lacks, and carries on with the rest. The brief
    asked for that in place of the alert that showed the command's own error, as Markdown Studio's command gave
    before it had `todo` ("invalid choice: 'todo'"). The owner chose (2026-12-10) that the Viewer runs a command that
    has no `capabilities` as before, with a note, in place of showing no Tasks: a departure from 0.5, which the delta
    records. It asks before each run, so that a branch checked out since, with another command, is asked again. The
    evidence auditor asked (2026-12-10) what a `capabilities` run that doesn't run, is stopped, or lists an empty
    array does: one that doesn't run leaves the alert of 16.9 or 16.13 to say why, as before CLEAR 0.5; one that's
    stopped stops the whole run; and an empty array lists no subcommand that covers anything.

- [16.18] THE Tasks list SHALL show each task as a row holding its kind's symbol, its title, under it its `why` in
  the secondary colour, and, when it has a command, the command on one line in a monospaced font, cut in the middle
  when it doesn't fit, with the whole command as its help tag. A task's title (`taskTitle`) SHALL be its `subject`
  (evidence#6.5), or its `what` when it has no subject or one that holds nothing but white space, which here and in
  16.19 is Unicode's: a space, a tab, a line break, a no-break space and the like. The symbols SHALL be: for gate1
  "checkmark.seal", gate2 "checkmark.diamond", handcheck "hand.point.up.left", process "signature", report
  "doc.text.magnifyingglass", observe "eye", findings "exclamationmark.bubble", backlog "tray", and any other kind
  "circle".
  - Example: `taskSymbol(.gate1)` → "checkmark.seal"; `taskSymbol(.handCheck)` → "hand.point.up.left";
    `taskSymbol(.observe)` → "eye"; `taskSymbol(.other("lint"))` → "circle".
  - Example: `taskTitle` of a task whose what is "Gate 1 for CV-1 (a), as spec" and whose subject is "CV-1 (a), as
    spec" → "CV-1 (a), as spec"; of one with no subject, or with the subject " " → "Gate 1 for CV-1 (a), as spec".
  - Example: in the running app, a Gate 1 task shows the seal, its subject, such as "CV-1 (demo), as spec", its why
    in grey under it, and its command under that, cut in the middle when the sidebar is narrow, with the whole
    command in its help tag. (Checked by hand in the running app.)
  - Decided: 2026-12-10 (delta CV-16). An observation the auditor makes on the built product (evidence#6.5) has an
    eye, as the Evidence list marks an observed clause (15.19).

- [16.19] SUPERSEDED by 16.26 on 2026-12-22 (delta CV-26)
- [16.20] WHILE the sidebar shows Tasks, THE Viewer SHALL show the opened project's remaining tasks list
  (evidence#6.5) in a section for each kind that has tasks, each under its title with its count, in this order: "Gate
  1" (gate1), "Gate 2" (gate2), "Hand checks" (handcheck), "To sign" (process), "Reports" (report), "Observations"
  (observe), "Findings" (findings), "Backlog" (backlog), then "Other", for every kind the Viewer doesn't know; each
  section's tasks in the list's order. A list with no tasks SHALL show "Nothing is outstanding" in place of the
  sections. While the list is read for the first time, the sidebar SHALL show "Reading the list…" with a progress
  indicator; when it can't be read, why, with a Refresh button (16.9); when there is none, under 16.15's line,
  "Refresh to list what remains to be done" in the secondary colour; and when the opened folder holds no git
  repository (evidence#6.4), under 16.15's line, "Open a git clone of the project to list what remains to be done" in
  the secondary colour, and no list.
  - Example: `taskGroups` of a list holding, in order, the tasks h1 (handcheck), g1 (gate1), o1 (observe), r1
    (report), h2 (handcheck) and l1 (of the kind "lint") → "Gate 1" with [g1], "Hand checks" with [h1, h2], "Reports"
    with [r1], "Observations" with [o1], then "Other" with [l1]; of a list holding no tasks → no sections.
  - Example: with an evidence reader giving that list, and a folder open whose tree lists `clear/rules.md`: setting
    `sidebarMode` to `.tasks` → `tasks` is `.read` with that list. A reader giving no list → `tasks` is `.noList`;
    one that throws `.unreadable("Permission denied")` → `.failed`, with a message holding "Permission denied"; one
    that says the folder holds no git repository → `.noRepository`, whatever list it would give.
  - Example: in the running app, with a demo CLEAR project whose list holds two Gate 1 tasks, a process delta to sign
    and a report, choosing Tasks shows the title Gate 1 with 2 and its two tasks, To sign with 1 and its task, then
    Reports with 1 and its task; with a list holding observations, Observations after Reports, each task with an eye
    and no button; with a list holding no tasks, it shows "Nothing is outstanding"; in a copy of the project with no
    `.git`, it shows "Open a git clone of the project to list what remains to be done" and no list, whatever its
    `clear/todo.json` holds. (Checked by hand in the running app.)
  - Decided: 2026-12-09. The owner asked (2026-12-09) for a section for each kind, in place of the groups "Needs you"
    and "Needs an agent", so that each row names only what its task is about (16.2). The person's kinds come first,
    as `clear todo` lists them. 2026-12-09 (delta CV-14): in a folder with no `.git`, such as a project downloaded
    from GitHub as a ZIP, `clear/bin/clear` can neither bring the list up to date nor carry out a task (16.16), so
    the Viewer shows no list there, and says what would make one. 2026-12-10 (delta CV-16): observations come after
    reports, as `clear todo` lists them. They wait on the auditor, and `todo` gives them no action, as a person can't
    make them.

- [16.21] THE Tasks list SHALL show, in the row of a hand check whose path the tree lists, which names the file of
  the auditor's observation of its clause (PROC-18), a plain button, as Run… is (16.11), showing an eye ("eye"),
  named "Observation" for accessibility, after its actions' buttons, whose help tag is "Show the auditor's
  observation of <spec>#<clause>"; and its shortcut menu SHALL hold "Show Observation", after its actions. WHEN the
  user clicks it or chooses it, THE Viewer SHALL show the observation (15.20) of the task's clause, in that file.
  - Example: `showObservation("1.1", in: "specs/a/observed/1.5-11.md")` of a hand check of a#1.1 with that path, as
    in 15.20 → the current tab shows the file, with the find bar holding "1.1 pass".
  - Example: in the running app, a hand check drawn from the auditor's observations shows an eye after Passed… and
    Failed…, whose help tag names its clause; clicking it shows the observation file at the clause's heading.
    (Checked by hand in the running app.)
  - Decided: 2026-12-10 (delta CV-16). The brief for CLEAR 0.5 asked for the auditor's observation beside the hand
    check of a clause drawn from them, so that the person sees what the auditor did and saw. A hand check's path
    names that file (PROC-18); the sheet shows the observation as its steps (16.19). An eye alone, as the
    Observations section marks an observation (16.18), keeps the row's buttons on one line in a narrow sidebar.
    "Plain" is 16.11's word for Run…: a button not filled with a colour. The backward check asked what it means
    (2026-12-10).

- [16.22] WHEN the user clicks the selected task, as one that Up or Down selected (16.7), THE Viewer SHALL show what
  it is about in the current tab, as a click on a task does (16.5), though the click leaves the selection as it was.
  - Must not: show a task for a click on one of its buttons, which does only what the button does (16.4, 16.11,
    16.21).
  - Example: in the running app, in a demo CLEAR project with tasks, selecting a task with Down and then clicking its
    title shows what it is about in the current tab; once another file is shown, clicking the still selected task's
    title shows it again. (Checked by hand in the running app.)
  - Decided: 2026-12-11 (delta CV-16). The auditor saw a click on a task that Up or Down had selected show nothing
    (16.5, observed on 1.5 (11)): the list tells of a click only when it changes the selection. A bug fix, so an Add.

- [16.23] THE Viewer SHALL join a refresh (16.9) only to another of its own window's: each window runs its project's
  `clear/bin/clear` one at a time on its own (16.13), and a refresh asked for in one window SHALL join none that runs
  or waits in another. The refresh that follows an action's run (16.13) SHALL be part of that action's turn: it SHALL
  join no other refresh, and no other SHALL join it, so that a refresh asked for while the action runs or waits runs
  in a turn of its own after the action's, unless it joins another refresh of the window (16.9).
  - Example: two models opened on `/tmp/P`, sharing a clear runner that allows it: `refreshTasks()` on each before
    either run ends → the runner ran ["todo"] twice, once for each.
  - Example: with a clear runner that allows `/tmp/P`: `perform` of an approve action, then `refreshTasks()` before
    its run ends → the runner ran the action's arguments, then ["todo"], then ["todo"] again; `refreshTasks()` twice
    before the action's run ends → the same, ["todo"] twice in all.
  - Decided: 2026-12-11 (delta CV-16). The auditor saw two windows on one project each run a refresh at once, and a
    Refresh asked for while an action ran come after that action's own refresh (16.9, observed on 1.5 (11)), and read
    16.9 as asking that they join. 16.9 joins a refresh to another of its window's, as each window has a viewer model
    of its own, and 16.13 makes an action's refresh part of its run, the task still "Running…" during it; this clause
    says so. The app's behaviour doesn't change.

- [16.24] SUPERSEDED by 16.27 on 2026-12-22 (delta CV-26)

- [16.25] THE Tasks list SHALL show, under each task's why and command, a button for each of its actions
  (evidence#6.6) of a kind the Viewer knows, in their order: "Approve…" for approve, "Passed…" for pass, "Failed…" for
  fail, "Renew…" for renew, "Sign…" for sign and "Run…" for run; and the task's shortcut menu SHALL hold the same
  items, after Copy Command. Approve…, Passed… and Renew… SHALL be filled in green, Failed… in red, Sign… in the
  accent colour (7.4), and Run… plain. An action of another kind SHALL have neither. WHILE one of a task's actions
  runs or waits (16.13), the task SHALL show none of them, in its row or in its menu.
  - Example: `taskActionTitle(.approve)` → "Approve…"; `.pass` → "Passed…"; `.fail` → "Failed…"; `.renew` → "Renew…";
    `.sign` → "Sign…"; `.run` → "Run…"; `.other("lint")` → nil.
  - Example: in the running app, a Gate 1 task shows Approve… in green under its command, a hand check Passed… in
    green and Failed… in red, a renewal Renew… in green, a process delta to sign Sign… in the accent colour, coral, a
    report Run…, plain, and a findings task none. (Checked by hand in the running app.)
  - Decided: 2026-12-09. The owner asked (2026-12-09) for the buttons in colour: green for what records a yes, red
    for a failure. Their titles keep the …, which Apple's guidelines give a button that asks for more before it acts
    (16.12). Then the owner asked (2026-12-09) for Sign… in colour too, and chose the accent colour, the app's tint:
    signing is neither a yes nor a no, and the sheet's Sign, its default button, is in that colour already. Run…
    stays plain, as it records nothing of the person's.
    2026-12-22 (delta CV-26): CLEAR 0.8's `clear renew` renews, with one record, hand checks that a backward check's
    finding clears (PROC-24). Renew… is green, as it records a yes, as Approve… does.

- [16.26] WHEN the user clicks an action's button, or chooses its menu item, THE Viewer SHALL first ask, in a sheet
  holding: the title and text that `taskConfirmation` gives, and under the text its detail, where it gives one, in
  the secondary colour; for a pass or fail action of a hand check, its steps, under "Steps", as text that can be
  selected, in a box at most 220 points tall that scrolls when they're taller; the command it gives, in a monospaced
  font; for an action with a note (evidence#6.6), a note field holding the note, which goes after the command; and
  the buttons Cancel and the confirming button it gives, which is the default, green for approve, pass and renew and red
  for fail, as 16.25 colours their buttons, and otherwise in the accent colour, as a default button is, and SHALL be
  disabled while the note field holds nothing but white space, or more than one line. Cancel SHALL change nothing;
  confirming SHALL carry the action out (16.27). A hand check's steps SHALL be, when its path names a file that holds
  the auditor's observation of its clause (15.20), "The auditor's observation:", then that observation; else the
  steps of each NOT RUN test of its clause (evidence#1.5), in the index's order, each a paragraph of its own; and
  else none, the sheet then showing no Steps. Until they have been read, the sheet SHALL say "Reading the steps…"
  there. `clearCommandLine` SHALL write "clear/bin/clear", then each argument after a space: as it is when it isn't
  empty, holds only the ASCII letters and digits and `@%+=:,./#_-`, and doesn't start with `#` or `=`; and otherwise
  between single quotes, with each `'` in it written `'\''`. For a task with the what W, in the folder named F,
  `taskConfirmation` SHALL give the title W, the detail nil but for sign, the command that `clearCommandLine` writes
  of the action's arguments, and, by the action's kind, a text, which for an action with times (evidence#6.6) ends
  with " It also records, in UTC, when this sheet appeared and when you confirm it.", and a button:
  - approve: "CLEARView will run this in F. It records your approval.", and "Approve";
  - pass: "CLEARView will run this in F, with your note after it. It records that the hand check passed.", and
    "Record Pass";
  - fail: "CLEARView will run this in F, with your note after it. It records that the hand check failed: say what you
    saw.", and "Record Failure";
  - renew: "CLEARView will run this in F. It renews, with one record, the hand checks that the finding named in the
    command clears.", and "Renew";
  - sign: "CLEARView will run this in F. It records your approval of the delta, and of the files it names, as they
    are now, with your name, as git's user.name gives it.", the task's why as its detail, which says whether the
    delta changed since it was signed, and "Sign";
  - run: "CLEARView will run this in F. It runs the evidence and records the report, which can take a few minutes.",
    and "Run";
  - any other kind, which is never offered (16.25): "CLEARView will run this in F.", and "Run".
  - Example: `taskConfirmation` of the approve action ["approve", "CV-1", "--spec", "a", "--as", "spec", "--gate",
    "1"] of a task whose what is "Gate 1 for CV-1 (a), as spec", in the folder "P" → the title "Gate 1 for CV-1 (a),
    as spec", the command "clear/bin/clear approve CV-1 --spec a --as spec --gate 1", the text "CLEARView will run
    this in P. It records your approval.", the button "Approve", and no note.
  - Example: the pass action ["handcheck", "a#1.1", "--result", "pass", "--note"] with the note "Checked by hand in
    the running app" → the command "clear/bin/clear handcheck a#1.1 --result pass --note", the button "Record Pass",
    and the note "Checked by hand in the running app"; with times as well → the text "CLEARView will run this in F,
    with your note after it. It records that the hand check passed. It also records, in UTC, when this sheet appeared
    and when you confirm it."
  - Example: `taskConfirmation` of the renew action ["renew", "a", "--finding", "specs/a/findings/CV-1.md"] of a task
    whose what is "Renew 3 hand checks of a", in the folder "P" → the title "Renew 3 hand checks of a", the command
    "clear/bin/clear renew a --finding specs/a/findings/CV-1.md", the text "CLEARView will run this in P. It renews,
    with one record, the hand checks that the finding named in the command clears.", the button "Renew", and no note.
  - Example: `taskConfirmation` of the action "lint", with no arguments, in the folder "P" → the command
    "clear/bin/clear", the text "CLEARView will run this in P.", the button "Run", and no note.
  - Example: `clearCommandLine(["note", "two words", "it's", ""])` → "clear/bin/clear note 'two words' 'it'\''s' ''".
  - Example: `clearCommandLine(["a#1.1", "#1", "=x", "x=1", "é"])` → "clear/bin/clear a#1.1 '#1' '=x' x=1 'é'".
  - Example: `taskConfirmation` of the sign action ["sign", "clear/deltas/PROC-20-x.md"] of a task whose what is
    "Sign PROC-20" and whose why is "Changed since Sam signed it on 2026-12-10", in the folder "P" → the title "Sign
    PROC-20", the text "CLEARView will run this in P. It records your approval of the delta, and of the files it
    names, as they are now, with your name, as git's user.name gives it.", the detail "Changed since Sam signed it on
    2026-12-10", the command "clear/bin/clear sign clear/deltas/PROC-20-x.md", the button "Sign", and no note; of an
    approve action → no detail.
  - Example: in a folder whose tree lists `specs/a/observed/1.5-11.md`, holding `## 1.1 pass` then "Seen: Its page.":
    `taskSteps` of a hand check of a#1.1 with that path → `.observation("Seen: Its page.")`; of one with no path,
    with an evidence reader whose index gives 1.1 the tests t1, disabled with the steps "Open the demo.", t2, not
    disabled, and t3, disabled with the steps "Close it." → `.tests(["Open the demo.", "Close it."])`; with neither →
    `.none`.
  - Example: in the running app, Approve… on a Gate 1 task shows the sheet with its title, text and command, and the
    buttons Cancel and Approve, in green; Cancel closes it, and the task is as it was. Failed… shows an empty note,
    and Record Failure, in red, is disabled until something is typed in it. Sign… on a process delta changed since it
    was signed shows, under the text, "Changed since", its signer and the day, in grey. Passed… on a hand check drawn
    from the auditor's observations shows, under Steps, "The auditor's observation:" and what the auditor did and
    saw; on another, the steps of its NOT RUN test; its note holds what the list gives, which is empty from CLEAR 0.8's
    command on, and Record Pass waits for a note; and its text ends by saying it records when the sheet appeared and
    when you confirm it. Renew… on a renewal shows the sheet with Renew in green. (Checked by hand in the running
    app.)
  - Decided: 2026-12-08 (delta CV-12). The sheet shows the exact command, so that the person still looks before
    approving (16.8). The note goes last, as `clear/bin/clear handcheck --note` takes it. A word that starts with `#`
    is a comment to a shell, and one that starts with `=` a command's path to zsh, so those are quoted. 2026-12-10
    (delta CV-16): the owner chose (2026-12-10) that the sheet of a hand check shows the steps to take, and keeps its
    note. CLEAR 0.5 has `clear sign` record a process owner's approval (PROC-14), so the sheet says so, and the brief
    asked that a delta changed since it was signed say so: the sheet shows the task's why, which `clear todo` writes,
    as it is. The backward check found (2026-12-10) that the steps scroll in a box of their own, which the clause
    didn't say: without it, a long observation pushes the command and the buttons out of the sheet.
    2026-12-22 (delta CV-26): CLEAR 0.8 has a hand check record when its clause was put in front of the person and when
    they answered (PROC-24): the sheet is where the clause is put in front of them, so it says that these times are
    recorded, and CLEAR 0.8's renewal gets a sheet of its own.

- [16.27] WHEN the person confirms an action, THE Viewer SHALL, once the project is allowed (16.10), run
  `clear/bin/clear` with the action's arguments, followed by the note field's text for an action with a note, then,
  for an action with times (evidence#6.6) whose sheet's time of showing is given (`perform(_:of:note:shown:)`), by
  `--shown` and that time and `--answered` and the time the person confirmed it, each in UTC written
  `YYYY-MM-DDTHH:MM:SSZ`, and by nothing else (evidence#7.2); for an action with a note, given no note or one that
  16.26's button doesn't take, it SHALL run nothing. It SHALL run one `clear/bin/clear` at a time, refreshes too, in
  the order they were asked for: the task whose action runs SHALL show "Running…" in the secondary colour, with a
  small progress indicator and a Stop button, and one whose action waits for its turn "Waiting…"; `waitingTasks` SHALL
  hold a task once for each of its actions that waits. WHEN the action's run ends, whether it succeeded or not or was
  stopped, and no other action of the window waits, THE Viewer SHALL refresh the list (16.9), the task still showing
  "Running…", and only once the list has been read show the task as the list has it, or not at all; a run that
  couldn't start SHALL be followed by no refresh. WHEN another action of the window waits as the run ends, THE Viewer
  SHALL put that refresh off and run what comes next in its turn; a task whose action succeeded SHALL then show in no
  section, unless one of its actions runs or waits, until the list is next read after a run of `clear/bin/clear todo`
  (`finishedTasks` holds it meanwhile), and one whose action didn't succeed or was stopped SHALL show as the list has
  it. WHEN an action's turn ends with no other action of the window waiting, and a refresh has been put off since the
  list was last refreshed, THE Viewer SHALL refresh the list in that turn, even when the action's own run couldn't
  start or was stopped before it ran. WHEN the run didn't succeed, or couldn't start, it SHALL show an alert titled
  "Couldn't carry out the task", whose text is the last 20 lines of its output, as in 16.9, or why it couldn't start.
  Stop SHALL stop the action's run (evidence#7.3), with no alert. WHEN the window opens another folder or file (3.1,
  4.1), or closes (9.6), the Viewer SHALL stop what runs, with no alert and no refresh, and drop what waits, any
  refresh put off and any question 16.10 asks.
  - Example: with a clear runner that allows `/tmp/P` and the task "gate1 CV-1 a spec": `perform` of its approve
    action, with no note → the runner ran ["approve", "CV-1", "--spec", "a", "--as", "spec", "--gate", "1"] in
    `/tmp/P`, then ["todo"]; then the list was read, and `runningTask` is nil.
  - Example: `perform` of the pass action ["handcheck", "a#1.1", "--result", "pass", "--note"] with the note "Looks
    right" → the runner ran ["handcheck", "a#1.1", "--result", "pass", "--note", "Looks right"]; with the note nil,
    "", "  " or "a\nb" → nothing runs.
  - Example: `perform(_:of:note:shown:)` of that pass action with times, the note "Looks right" and the time
    2026-12-22T10:00:00Z → the runner ran ["handcheck", "a#1.1", "--result", "pass", "--note", "Looks right",
    "--shown", "2026-12-22T10:00:00Z", "--answered", T], T being the time of the call, to the second, written the
    same way; with no time given, or of the action without times → the runner ran the six arguments alone.
  - Example: a run that exits with 1, with the output "clear: no ticket" → `alert` is titled "Couldn't carry out the
    task", with the text "clear: no ticket", and ["todo"] ran after it.
  - Example: a second action confirmed while the first runs → `waitingTasks` holds the second task's id until the
    first run ends, and then the second runs.
  - Example: the pass actions of three hand checks A, B and C, confirmed while A's runs → the runner ran A's
    arguments, B's, C's, then ["todo"] once; while C's runs, `finishedTasks` holds A and B and the list shows neither;
    once the list has been read, `finishedTasks` is empty.
  - Example: A's run exits with 1 while B's waits → the alert is shown, A still shows, B's arguments run, then
    ["todo"] once.
  - Example: A's run succeeds while B's waits, and B is stopped before its action runs → ["todo"] runs once after
    it, and the list is read.
  - Example: with the first action running and a second waiting in `/tmp/P`, opening `/tmp/Q` → the first run is
    stopped, `runningTask` is nil, `waitingTasks` and `finishedTasks` are empty, `alert` is nil, and nothing more runs
    in `/tmp/P`, not ["todo"] either.
  - Example: in the running app, in an allowed demo CLEAR project, Passed… on a hand check and then Record Pass
    shows the task "Running…", then the list without it, within 5 seconds. Run… on a report shows it "Running…"
    until the report is written; Stop then ends the run and shows the task as it was. Passed… and Record Pass on
    three hand checks in a row, the second and third while the first runs, shows each leave the list once its own run
    ends, and the list read once, after the third. Each hand check's record on `clear-records` holds `shown` and
    `answered`, a few seconds apart. (Checked by hand in the running app.)
  - Decided: 2026-12-21 (delta CV-25). The owner found recording hand checks one after another slow: each ran the
    list's refresh, about 3 seconds, before the next could start. A refresh is now run once, after the last action
    waiting, and a task whose action succeeded leaves the list as it would after that refresh.
    2026-12-22 (delta CV-26): CLEAR 0.8 has a hand check record when it was shown and when it was answered, which
    `clear status` counts (PROC-24). The time it was shown is the sheet's, as 16.26 says.
### Requirement 17: What the command offers, for the CLEAR Command window

The CLEAR Command window (help, Requirement 5) shows the subcommands the project's command offers, as its
`clear/bin/clear capabilities` lists them. The window asks the model of the viewer window in front to find out.

- [17.1] WHEN asked to check what the project's command offers (`checkClearCapabilities()`) while a CLEAR project is
  open, its folder holds a git repository (16.16) and the person allows its `clear/bin/clear` to run (16.10), and no
  such check runs or waits, THE Viewer SHALL run `clear/bin/clear capabilities` in its turn, after the runs asked
  for before it (16.13), and keep what it lists in `clearCapabilities`, saying meanwhile that a check runs or waits
  (`isCheckingClearCapabilities`); WHEN the command can't be run, it SHALL keep why in `clearCapabilitiesFailure`
  until a check runs it or another folder opens; otherwise it SHALL run nothing.
  - Must not: ask whether to allow the project (16.10's question), run `todo`, or change the tasks the Tasks list
    holds or what it lacks (`tasksLack`).
  - This run is the one other time the Viewer runs `capabilities`, besides just before a refresh's or an action's run
    (16.17's Must not). What it lists is what the command listed last, as for 16.17, so the note under the Tasks
    list's line follows it.
  - Example: an allowed CLEAR project with a repository, whose runner answers `capabilities` with status 0 and
    `{"format": 1, "subcommands": ["status", "todo"]}`: `checkClearCapabilities()` → once its task has finished, the
    runner received `["capabilities"]` once, `clearCapabilities` is `.lists(["status", "todo"])`,
    `isCheckingClearCapabilities` is false and `clearCapabilitiesFailure` nil; while it ran,
    `isCheckingClearCapabilities` was true.
  - Example: the same project not allowed → the runner receives nothing, and `clearPermissionQuestion` stays nil.
  - Example: a runner that throws `.noClearCommand` → `clearCapabilitiesFailure` is not nil and `clearCapabilities`
    stays nil; a later check whose run succeeds → `clearCapabilitiesFailure` is nil.
  - Example: two calls before the first run ends → the runner receives `["capabilities"]` once.
  - Example: a folder without `clear/rules.md` → the runner receives nothing.
  - Decided: 2026-12-13. The owner chose (2026-12-13) that the CLEAR Command page lists the subcommands the
    project's own command offers once the project is allowed, and never asks to allow it. The evidence auditor found
    (2026-12-13) that 16.17's Must not allows `capabilities` only before a refresh or an action: the owner chose
    (2026-12-13) that 17.1 says it is the one other run, and 16.17 stays as it is; one `clearCapabilities` holds what
    the command listed last, from either.

### Requirement 18: Worktrees

A git repository has a main checkout and any number of linked worktrees, each a folder with a branch of its own
checked out (evidence, Requirement 9). Agents work in linked worktrees, often in hidden folders with made-up names,
such as `.claude/worktrees/<name>`, which the open panel doesn't show. The Viewer lists the worktrees of the opened
folder's repository, names what each has checked out, and opens one in a window of its own, so that the person can
watch the work in each. It reads what git keeps in its files, and runs no program for it (evidence#5.1). Examples use
the model made by `makeModel(scanner:reader:watcher:editor:searcher:revealer:evidence:xcode:)`, its evidence reader
under the test's control. A worktree is written as its folder with what it has checked out, such as `/tmp/P-fix` (on
`fix`).

- [18.1] WHEN a folder has been opened (3.1), and WHEN its window becomes the key window, whatever the sidebar
  shows, THE Viewer SHALL ask the evidence reader for the opened folder's worktrees (evidence#9.1) and hold them
  (`worktrees`), holding what it read last until then. It SHALL hold none while nothing is open, while a single file
  is open, and while a folder is loading or couldn't be opened.
  - Must not: hold one folder's worktrees once another folder is opened or loading; ask about a single file's
    folder; run a program to learn them.
  - Example: with a reader that counts how often it is asked for worktrees, and gives for `/tmp/P` the list
    [`/tmp/P` (the main checkout and the folder asked about, on `develop`), `/tmp/P/.claude/worktrees/w1` (on
    `clear-batch-3`)]: opening `/tmp/P` → asked once, and `worktrees` is that list; `windowDidBecomeKey()` → asked
    twice; the reader then giving that list with `/tmp/P-fix` (on `fix`) as well, and `windowDidBecomeKey()` →
    `worktrees` is the new list, with the sidebar showing Files, Search, Evidence or Tasks.
  - Example: then opening `/tmp/Q`, its scan held back → `worktrees` is []; the scan returning, with the reader
    giving none for `/tmp/Q` → still [].
  - Example: a new model, a model whose open failed, and one with the single file `/tmp/P/notes.md` open →
    `worktrees` is [], and `windowDidBecomeKey()` asks the reader for none.
  - Example: opening `/tmp/A`, the reader's answer for it held back, then opening `/tmp/B` → once both answers have
    come, `worktrees` is what the reader gave for `/tmp/B`.

- [18.2] THE Viewer SHALL say what a worktree has checked out (evidence#9.2) in a label (`worktreeLabel`): a
  branch's name; "detached at <commit>" for a commit; and nothing when it is unknown. It SHALL title a worktree
  (`worktreeTitle`) with its folder's name, then " — " and its label when it has one, then " (missing)" when it is
  missing (evidence#9.1).
  - Example: the labels of the branch `clear-batch-3` → "clear-batch-3"; of the branch `claude/tidy-1a2b` →
    "claude/tidy-1a2b"; of the commit `1a2b3c4` → "detached at 1a2b3c4"; of unknown → "".
  - Example: the titles of `/tmp/days` (on `develop`) → "days — develop"; of
    `/tmp/days/.claude/worktrees/project-rewrite-traced-2ce0ca` (on `clear-batch-3`) →
    "project-rewrite-traced-2ce0ca — clear-batch-3"; of `/tmp/My Fix` (on the commit `1a2b3c4`) →
    "My Fix — detached at 1a2b3c4"; of `/tmp/W`, unknown → "W"; of `/tmp/P-fix` (on `fix`), missing →
    "P-fix — fix (missing)".

- [18.3] THE App SHALL have the menu File ▸ Open Worktree, after Open…: a submenu that lists the worktrees the
  window in front holds (18.1), in their order, with a line between the main checkout and the linked worktrees;
  each item titled as 18.2 titles its worktree, with the folder's path as its help tag, and a tick on the one that
  is the folder asked about, which the window shows. The item of a missing worktree SHALL be dimmed. WHILE the
  window in front holds no worktrees, or no viewer window is open, Open Worktree itself SHALL be dimmed.
  - Example: in the running app, with a clone of a demo project open that has two linked worktrees, one of them
    under `.claude/worktrees/`, File ▸ Open Worktree lists the clone's folder with its branch, ticked; a line; then
    the two worktrees, each as its folder's name, " — " and its branch. Choosing one opens a new window that shows
    its folder, with its branch in the subtitle (6.4), and the first window is as it was. After
    `git worktree add` makes a third in Terminal, coming back to the window lists it too; after a worktree's folder
    is moved to the Trash, coming back shows its item dimmed, ending "(missing)". With a folder open that holds no
    `.git`, or a single file, Open Worktree is dimmed. (Checked by hand in the running app.)

- [18.4] WHEN the user chooses a worktree (18.3, 18.5), THE Window_Set SHALL open its folder in a new window
  (`openWorktree`), as when Finder hands the app a folder while the window in front shows one (9.3). Choosing the
  worktree that is the folder asked about, which the window already shows, or a missing one, SHALL open nothing.
  - Must not: open it in the window in front, in place of what that shows (2.3), or change what another window
    shows.
  - Example: a set whose front model shows `/tmp/P` open: `openWorktree` of `/tmp/P-fix` (on `fix`), neither the
    folder asked about nor missing → `models` holds a second model, which opens `/tmp/P-fix`;
    `modelForNewWindow()` then returns that model, whose `isOpenPanelShown` → false; and the first model still shows
    `/tmp/P`.
  - Example: the same set: `openWorktree` of `/tmp/P` (the folder asked about), or of `/tmp/G` (missing) → `models`
    still holds one model, which shows `/tmp/P`.
  - Example: `openWorktree` of `/tmp/P-fix`, whose scan then throws `.notFound`, as when the folder was removed
    after the list was read → the new model's `detail` is the message titled "Can't Open “P-fix”" (3.4).

- [18.5] WHILE the window holds worktrees (18.1), THE Viewer SHALL show at the foot of the sidebar, under whichever
  section it shows, one line: a branch symbol (`arrow.triangle.branch`), then the label (18.2) of the folder asked
  about, or "No branch" when it has none, in the secondary colour, with the help tag "Open a worktree of this
  repository". The line SHALL be a menu: a click on it SHALL list the worktrees as File ▸ Open Worktree lists them
  (18.3), with the same titles, line, tick, dimmed items and help tags, and choosing one SHALL open it (18.4).
  The section's list SHALL end above the line, under a hairline, so that no row shows through it. WHILE the window
  holds no worktrees, the sidebar SHALL show no such line.
  - Must not: be a row of a list: the line can't be selected, and the arrow keys (5.14, 12.10, 15.12, 16.7) pass
    over it; lie over the list, its rows scrolling behind it.
  - Example: in the running app, with the clone of 18.3's Example open, the foot of the sidebar shows the branch
    symbol and the clone's branch in grey, under Files, Search, Evidence and Tasks alike; a click on it lists the
    same worktrees as File ▸ Open Worktree, the clone's ticked, and choosing another opens it in a new window,
    whose line names its own branch. With a list longer than the sidebar, scrolled to any place, no row shows on
    or behind the line. With a folder open that holds no `.git`, the sidebar ends with its list, and shows no such
    line. (Checked by hand in the running app.)

- [18.6] WHILE a folder is open whose tree doesn't list `clear/rules.md`, the folder asked about is a linked
  worktree, and the worktrees the window holds (18.1) list a main checkout that is a CLEAR project (evidence#9.3),
  THE Viewer SHALL show that main checkout's Evidence and Tasks in the window (`sectionsCheckout` is the main
  checkout then, and nil otherwise): the sidebar has the two sections (12.15), and the Evidence section lists the
  evidence index (15.1), and the Tasks section the remaining tasks list (16.20), that the evidence reader gives
  for the main checkout's folder, read when 15.11 and 16.16 read an opened project's, with the main checkout's
  folder in the opened folder's place.
  - Must not: show the main checkout's while the opened folder's own tree lists `clear/rules.md`, as a worktree
    that is a CLEAR project shows its own; show another linked worktree's; ask the evidence reader for the index
    or the list of the opened folder then.
  - Example: with a reader that gives for `/tmp/W` the worktrees [`/tmp/P` (the main checkout, a CLEAR project, on
    `develop`), `/tmp/W` (the folder asked about, on `fix`)], for `/tmp/P` an index with the spec `a` and a list
    with one task, and that counts what it is asked: opening `/tmp/W`, whose tree lists only `README.md` →
    `sectionsCheckout` is `/tmp/P`'s; setting `sidebarMode` to `.evidence` → `evidence` is `/tmp/P`'s index;
    setting it to `.tasks` → `tasks` is `/tmp/P`'s list; and the reader was asked for no index or list of
    `/tmp/W`.
  - Example: the same reader, `/tmp/W`'s tree listing `clear/rules.md` → `sectionsCheckout` is nil, and Evidence
    lists the index the reader gives for `/tmp/W`.
  - Example: `sectionsCheckout` is nil, and `sidebarModes` is [.files, .search], with `/tmp/P` itself open, its
    tree not listing `clear/rules.md`; with `/tmp/W` open and the reader giving `/tmp/P` as not a CLEAR project;
    with it giving no main checkout, as for a bare repository's worktree (evidence#9.1); and with it giving no
    worktrees.

- [18.7] WHILE the window shows its main checkout's Evidence and Tasks (18.6), THE Viewer SHALL start each of the
  two sections with a line above whatever the section shows: "From " and the main checkout's title (18.2), such as
  "From days — develop", in the secondary colour, cut in its middle when it doesn't fit; and, at its end, an Open
  button, which opens the main checkout in a new window (18.4), with the help tag "Open " and its folder's path.
  WHILE it doesn't, the sections SHALL show no such line.
  - Must not: be a row of a list: the line can't be selected, and the arrow keys (15.12, 16.7) pass over it.
  - Example: in the running app, with a clone of a demo CLEAR project open in a linked worktree made from a commit
    before the project had `clear/rules.md`, the sidebar's pill holds four symbols; Evidence and Tasks each start
    with "From ", the clone's folder's name, " — " and its branch, in grey, with an Open button, above the
    clone's specs and tasks; Open opens the clone in a new window, which shows no such line. A worktree made from
    the clone's newest commit shows its own Evidence and Tasks, with no such line. (Checked by hand in the
    running app.)

- [18.8] WHILE the window shows its main checkout's Evidence and Tasks (18.6), the two sections SHALL be for
  reading. Their rows open and close and are selected as elsewhere (15.1, 15.12, 16.7), but choosing a row of the
  Evidence list or a task, by a click, a ⌘-click, a double-click or the arrow keys, SHALL show nothing in a tab.
  The Tasks section SHALL show its line saying how current the list is (16.15) without the Refresh button; no
  task SHALL have the buttons that carry it out or show its observation (16.11, 16.21), or a shortcut menu; and
  where there is no list it SHALL say "Open the main checkout to list what remains to be done". THE Viewer SHALL run no `clear/bin/clear` there, for a click, by itself (16.16)
  or to check what the command offers (17.1), and SHALL not ask to allow one (16.10).
  - Must not: read a document of the main checkout into a tab of the worktree's window, whose documents are its
    own folder's; run the main checkout's `clear/bin/clear` from another folder's window.
  - Example: 18.6's first Example, with Tasks shown: `showEvidence` of `a`'s row, `showTask` of the task,
    `refreshTasks()` and `checkClearCapabilities()` → the tabs are as they were, the runner has run nothing, and
    `clearPermissionQuestion` is nil; `windowDidBecomeKey()`, with the list out of date and `/tmp/P` and `/tmp/W`
    both allowed → the list is read again, and the runner has still run nothing.
  - Example: in the running app, in 18.7's worktree, clicking a spec, a clause, a test and a task changes nothing
    in the tab; the Tasks section shows how current the list is with no Refresh button, and its tasks show no
    buttons but the one that copies a command; in the clone's own window, opened with Open, each of them works as before. (Checked by hand in the
    running app.)

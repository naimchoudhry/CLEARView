---
clear: 1.3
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

CLEARView's one window: a sidebar listing the opened folder's Markdown files (project-files) and, beside it, the
selected file rendered (markdown-view). This spec covers launching, opening a folder or a single file, selecting,
folders opening and closing, what the window shows when there is nothing to show, the window's title, showing a
file's changes, and editing a file in Markdown Studio.

The window's state is held by the viewer model (`ViewerModeling`), which the window's views show. Examples drive
the model made by `ViewerWindowEntryPoint.makeModel(scanner:reader:watcher:editor:)` with a scanner, a reader, a
file watcher and an editor under the test's control; `makeModel(scanner:reader:)` makes one that watches nothing
and finds no Markdown Studio. "Opening X" means `open([X])` and waiting for the task it returns; "selecting X"
means `select(X)` and waiting likewise; "the watcher reports X" means that the sequence the model got from
`changes(of:)` for X's URL yields a report, and the model has acted on it. Trees are written as in project-files;
`/tmp/P` stands for a folder.

Subjects: THE Viewer (the model and its window), THE App (CLEARView as a whole).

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

- [2.5] WHEN an item is opened, THE Viewer SHALL keep access to it for as long as it is open, as the sandbox
  requires for an item the user chose (its security scope), and SHALL give up access to the item opened before.
  - Example: in the running app, opening a folder from the open panel lists and shows its files, and its images
    load; opening a second folder, then the first again through the open panel, shows the first again. (Checked by
    hand in the running app.)
  - Decided: 2026-12-02. CLEARView runs in the App Sandbox (7.5), which lets it read an item the user chose only
    while it says it is using it.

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

- [3.3] WHEN the opened folder has no Markdown files, THE Viewer SHALL select nothing and say so in the detail pane,
  naming the folder by its own name, with an Open… button.
  - Example: opening `/tmp/Empty`, whose scan returns no items → selection nil; `detail` is `.message` with title
    "No Markdown Files", text "Empty has no .md or .markdown files.", and the Open… button.
  - Example: the scan of `/tmp/Empty` returns no items and the name "Tools" (from `Tools.xcodeproj`) → the same
    text, "Empty has no .md or .markdown files."; selecting nil then → the same message.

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

### Requirement 4: Opening a single file

- [4.1] WHEN a Markdown file is opened, THE Viewer SHALL list just that file in the sidebar and select it, so both
  panes show it.
  - Example: opening `/tmp/P/notes.md`, whose scan returns a single-file tree → selection `notes.md`, and `detail`
    is `.document` with the file's text at path `notes.md`.

### Requirement 5: Sidebar and selection

- [5.1] THE Viewer's sidebar SHALL list the opened tree in order (project-files#2.6) under a heading with the
  project's name: each folder as a row with a folder icon and a disclosure triangle, and each file as a row with a
  document icon.
  - Example: opening a folder whose tree is named "Markdown Studio" and lists `README.md`, `specs`,
    `specs/a/requirements.md` → the sidebar shows the heading "Markdown Studio", the row `README.md`, and a
    closed folder row `specs`. (Checked by hand in the running app.)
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

- [5.3] WHEN the user selects a file in the sidebar, THE Viewer SHALL read it (project-files#5.1) at that moment and
  show it in the detail pane; only files listed in the tree can be selected.
  - Example: selecting `specs/a/requirements.md` → the reader is asked for that file's URL once, and `detail` is
    `.document` with the text it returned, at path `specs/a/requirements.md`.
  - Example: selecting `specs` (a folder) or `nope.md` (not listed) → selection and detail unchanged.
  - Example: selecting `a.md` (reader returns "one"), then `b.md`, then `a.md` again (reader now returns "two") →
    `detail` shows "two".
  - Example: `a.md` selected (the reader returned "one"); the reader now returns "two"; selecting `a.md` again →
    the reader is asked again, and `detail` shows "two".
  - Example: `a.md` selected (the reader returned "one"); selecting `a.md` again, the reader still returning "one"
    → `detail` is the same `.document` as before, which the page leaves as it is, scrolled where the reader left it
    (markdown-view#1.7).
  - Example: while `/tmp/P` is loading, selecting `README.md` → selection nil, and the reader isn't asked.

- [5.4] WHEN a link in the shown document leads to a file the tree lists (markdown-view#4.2), THE Viewer SHALL
  open the folders that hold it, leaving the other folders as they are, select it and show it; a link to anything
  else SHALL change nothing.
  - Example: with `expandedFolders` {`clear`}, `openLinkedFile("specs/b/x.md")` → selection `specs/b/x.md`,
    `expandedFolders` {`clear`, `specs`, `specs/b`}, and `detail` is `.document` with its text.
  - Example: `openLinkedFile("src/main.swift")` (not listed) → selection, detail and `expandedFolders` unchanged.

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

- [5.7] WHILE the opened tree lists files and none is selected, THE Viewer SHALL ask for one in the detail pane.
  - Example: selecting nil → `detail` is `.message` with title "No File Selected", text "Select a file in the
    sidebar.", and no Open… button.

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

### Requirement 6: Title

- [6.1] THE Viewer SHALL title the window with the project's name (project-files#4.1) while a folder is open; with
  the file's name while a single file is open; with the folder's or file's name while it is loading; and
  "CLEARView" when nothing is open or opening failed.
  - Example: a folder tree named "Markdown Studio" → `windowTitle` "Markdown Studio".
  - Example: a single-file tree for `/tmp/P/notes.md` → "notes.md"; loading `/tmp/P` → "P"; a new model → "CLEARView";
    a failed open → "CLEARView".

- [6.2] THE Viewer SHALL give the window a subtitle: the selected file's path relative to the opened folder while a
  folder is open, and nothing otherwise.
  - Example: selection `specs/a/requirements.md` in a folder tree → `windowSubtitle` "specs/a/requirements.md".
  - Example: a single-file tree, or nothing selected, or nothing open → "".

### Requirement 7: The app

- [7.1] THE App SHALL have one window, and SHALL quit when it is closed.
  - Example: closing the window quits CLEARView. (Checked by hand in the running app.)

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

- [7.6] THE App SHALL run in the App Sandbox, with read-write access to the folders and files the user opens and
  outgoing network connections, and no other entitlement.
  - Example: `Support/CLEARView.entitlements` → `com.apple.security.app-sandbox` true,
    `com.apple.security.files.user-selected.read-write` true, `com.apple.security.network.client` true, and no
    other key.
  - Decided: 2026-12-05. CLEARView only reads, but Markdown Studio is sandboxed too, and macOS gives it no more
    access to a file CLEARView hands it (8.2) than CLEARView has. With read-only access, a file from a folder chosen
    in the open panel opened Locked in Markdown Studio. The network is for web images (markdown-view#3.2). Asked
    for by the owner (2026-12-05).

### Requirement 8: Editing in Markdown Studio

- [8.1] WHILE Markdown Studio is installed (8.4), THE Viewer SHALL show an “Edit in Markdown Studio” button at the
  right-hand end of the window's toolbar, above the detail pane, which can be pressed only while a file is shown in
  the detail pane.
  - Must not: show the button while Markdown Studio isn't installed.
  - Example: with an editor that says Markdown Studio is installed: a new model → `editButton` is `.disabled`;
    opening a folder whose first file `README.md` is read → `.enabled`; the reader throwing `.notFound` for it
    instead → `.disabled`; while a folder is loading → `.disabled`.
  - Example: with an editor that says it isn't installed → `editButton` is `.hidden`, whatever is shown.
  - Example: in the running app, with Markdown Studio installed, the toolbar shows the button at its right-hand
    end, with a pencil symbol and the words "Edit in Markdown Studio", dimmed while no file is shown. (Checked by
    hand in the running app.)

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

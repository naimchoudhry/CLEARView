# CLEARView 1.0: hand checks

The release is held until a person records these 20 checks in the installed app, `/Applications/CLEARView.app`.
They are the clauses the evidence reports as NOT RUN (needs app). Install the current build first with
`./install.sh`.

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

Record one check per clause. Use `--result fail` and say what you saw if a check fails:

```bash
clear/bin/clear handcheck viewer-window#7.1 --result pass --note "one window; closing it quits"
```

Each check is keyed to the spec, contract and code as they are now. A later change to the unit makes its checks
stale.

## The checks

"Seen" is what Claude saw while testing on 2026-12-02, or on 2026-12-03 for live updates and Markdown Studio. It is
not a record: only your own check counts.

### Opening

**viewer-window#1.1, #2.1 and #2.2: the open panel**
- Check: at launch with nothing to open, and after File ▸ Open… or ⌘O, the open panel appears.
- Check: it lets you choose one folder or one Markdown file, not several, and not a `.txt` file or an app.
- Check: closing it without choosing leaves the window as it was, and a second File ▸ Open… shows it again.
- Seen: the panel appears at launch and from File ▸ Open…. Cancel left the "No Folder Open" message. Choosing
  only one item, and which file types can be chosen, were not tried.

**viewer-window#1.2: launched by Finder**
- Check: quit CLEARView, then in Finder drag a folder onto CLEARView in Applications (Finder offers no Open With
  for folders). The folder opens, and the open panel never appears, not even briefly.
- Seen: a cold `open -a` on a folder, watched every 15 ms. The window came up on the folder, and no open panel
  window appeared.

**viewer-window#1.3, #3.3 and #3.4: the Open… button**
- Check: the button shows under "No Folder Open", "No Markdown Files" and "Can't Open …".
- Check: it does not show under "No File Selected", "Can't Read …" or "Opening …".
- Check: pressing it shows the open panel.
- Seen: the button shows under "No Folder Open". The other messages were not tried in the app.

**viewer-window#2.5: sandbox access**
- Check: open a folder from the open panel. Its files are listed and shown, and its images load.
- Check: open a second folder, then the first again through the open panel. The first shows again.
- Seen: a folder opened from the panel listed and showed its files. Its images and reopening were not tried.

### The sidebar

**viewer-window#5.1: the sidebar's rows**
- Check: open a folder, then another whose first file is different, then select another file. Only that file's
  row is selected, and no row from the first folder shows.
- Seen in the app: the heading, document and folder rows, and closed folders. After a second open, the
  accessibility tree held only the new folder's rows.
- Seen offscreen: the same window view, rendered offscreen, showed only the newly selected row. A copy without
  the sidebar fix left the first folder's selection highlighted too, so two rows showed as selected.

### Live updates and Markdown Studio

**viewer-window#5.8: live updates**
- Check: open a folder, select a long file and scroll down. Change the file in another app, such as Markdown Studio
  or TextEdit, and save it. Within 2 seconds the pane shows the change, still scrolled where it was.
- Seen: an edit saved in Markdown Studio showed in CLEARView. A long file scrolled to paragraph 41, then replaced on
  disk as editors save, showed the edited paragraph by the next screenshot, still scrolled to paragraph 41. Moved
  away, it showed "Can't Read “guide.md”"; put back, it showed again.

**viewer-window#8.1: the Edit in Markdown Studio button**
- Check: with Markdown Studio installed, the right-hand end of the toolbar shows a pencil symbol and the words
  "Edit in Markdown Studio".
- Check: it's dimmed while no file is shown, such as under "No File Selected" or "Can't Read …", and can be pressed
  while a file is shown.
- Seen: the button at the right-hand end of the toolbar, with the pencil symbol and its words, dimmed under
  "Can't Read “guide.md”" and pressable again when the file came back. "No File Selected" was not tried.

**viewer-window#8.2: editing in Markdown Studio**
- Check: open a folder from the open panel, select a file and press the button. Markdown Studio opens the shown file
  and comes to the front, without "Locked" under its name.
- Check: change the file there and save it. CLEARView shows the change.
- Seen: Markdown Studio saved an edit to a file from a folder opened with `open`, and CLEARView then showed the new
  heading. A folder chosen in the open panel wasn't tried; on 2026-12-05 the owner's check found its files opened
  Locked in Markdown Studio, which CV-3 fixed (7.6).

### The window and the app

**viewer-window#7.1: one window**
- Check: there is a single window. File ▸ Open… replaces its content rather than opening a second window.
- Check: closing the window quits the app.
- Seen: closing the window quit the app.

**viewer-window#7.2: the Open command**
- Check: File ▸ Open… has the shortcut ⌘O. Choosing it and pressing ⌘O each show the open panel.
- Seen: both showed the panel.

**viewer-window#7.3: Finder hands it items**
- Check: drop a folder on CLEARView's Dock icon, and it opens.
- Check: Open With ▸ CLEARView on a `.md` file opens it.
- Check: double-clicking a `.md` file still opens it in its usual app.
- Seen: folders and single files opened through `open -a`. The Dock drop and double-click were not tried.

**viewer-window#7.4: the look**
- Check, launching with nothing to open:
  - the window is 1100 × 760 points, and can't be made smaller than 640 × 400;
  - the sidebar is 260 points wide, and resizes between 180 and 420;
  - the folder symbol shows above "No Folder Open";
  - the selected sidebar row is #D97757, or #E08A6D in dark appearance;
  - the Dock shows the CLEARView icon: frosted glass panes on a coral tile.
- Check: each message shows its symbol:
  - an empty folder: a document with a question mark;
  - "No File Selected": a sidebar;
  - a failed open or read: a warning triangle.
- Seen:
  - the window opened at 1100 × 760, and the sidebar rows are 260 points wide;
  - the folder symbol showed above "No Folder Open";
  - the icon macOS gives the installed app, as Finder shows it, is the frosted-panes icon;
  - dark appearance, the size limits, the Dock itself and the other symbols were not tried.

### Links and the page

**markdown-view#4.2: web links**
- Check: click an https link in a document. Your default browser opens the address, and nothing else opens.
- Seen: not tried. Claude doesn't click web links.

**web-content-safety#2.1: menus don't navigate**
- Check: right-click in the pane and try Reload, Open Link and Go Back, if they're there. The pane stays on the
  same document.
- Seen: not tried. Right-clicking needs full-screen control.

**web-content-safety#2.2: no new windows**
- Check: right-click a link in the pane. No "Open Link in New Window" works, and no new window appears.
- Seen: not tried.

**web-content-safety#2.4: the context menu**
- Check: right-click a link, an image and plain text. The menu may offer Copy Link and similar commands.
- Check: it offers none of Open Link, Open Link in New Window, Download Linked File, Open Image in New Window,
  Download Image or Reload.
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

3. Read the "Open questions for Gate 1" in each `specs/*/deltas/CV-1-add.md`. If you agree, approve. Gate 1 is the
   spec, and the product as well, except for markdown-view:

   ```bash
   clear/bin/clear approve CV-1 --spec project-files --as spec --gate 1
   ```

   - Repeat for `markdown-view`, `viewer-window` and `web-content-safety`.
   - Run it again with `--as product` for project-files, viewer-window and web-content-safety.
   - Then approve Gate 2, the evidence, for the same three:

   ```bash
   clear/bin/clear approve CV-1 --spec project-files --as evidence --gate 2
   ```

   Then do the same for CV-2 (hidden folders, live updates and Edit in Markdown Studio). Read the open questions in
   `specs/project-files/deltas/CV-2-*.md`, `specs/markdown-view/deltas/CV-2-supersede.md` and
   `specs/viewer-window/deltas/CV-2-add.md`. If you agree, approve:

   ```bash
   clear/bin/clear approve CV-2 --spec project-files --as spec --gate 1
   ```

   - Repeat for `markdown-view` and `viewer-window`.
   - Run it again with `--as product` for project-files and viewer-window.
   - Then approve Gate 2, the evidence, for project-files and viewer-window.

   Then CV-3 (read-write access, so Markdown Studio can save). Read the open questions in
   `specs/viewer-window/deltas/CV-3-supersede.md`. If you agree, approve it for viewer-window as spec and as product
   (Gate 1), then as evidence (Gate 2):

   ```bash
   clear/bin/clear approve CV-3 --spec viewer-window --as spec --gate 1
   ```

   Then CV-4 (CLEARView never changes a file). Read the open questions in `specs/project-files/deltas/CV-4-add.md`
   and `specs/markdown-view/deltas/CV-4-add.md`. If you agree, approve it for project-files as spec and as product,
   and for markdown-view as spec (Gate 1), then for project-files as evidence (Gate 2):

   ```bash
   clear/bin/clear approve CV-4 --spec project-files --as spec --gate 1
   ```

4. Put the records on GitHub. The hand checks, reports and approvals are all on the `clear-records` branch, which
   `clear` creates with the first record:

   ```bash
   git push origin clear-records
   ```

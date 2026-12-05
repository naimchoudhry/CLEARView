<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="CLEARView icon">
</p>

<h1 align="center">CLEARView</h1>

<p align="center">
  A native Mac app for reading all the Markdown files in a project in one window: its folders and files in a
  sidebar, and the selected file rendered beside it, the way Markdown Studio's rendered pane shows it.
  Made for CLEAR projects, with their specs, deltas and findings, and just as good for any folder of <code>.md</code> files.
</p>

## What's new

### 1.0

- First release: open a folder or a single Markdown file, browse its Markdown files in a sidebar of collapsible
  folders, and read each one rendered beside it.
- Hidden folders, such as Kiro's `.kiro` and GitHub's `.github`, are listed with the rest. Only `.git` is left out.
- Edit in Markdown Studio: when it's installed, a toolbar button opens the shown file in Markdown Studio.
- The shown file updates by itself when it changes on disk, and stays scrolled where you were.

## Features

- **A whole project in one window.** Open a folder and the sidebar lists every `.md` and `.markdown` file in it, at
  any depth, inside the folders that lead to it. Hidden files and folders, such as Kiro's `.kiro` folder, are listed
  like any others. Folders without Markdown files, the `.git` folder, packages (such as `.xcodeproj` and `.app`) and
  symbolic links are left out.
- **Collapsible folders.** Open and close any folder from its disclosure triangle. In each folder its files come
  first, then its subfolders, each in Finder's name order, so a spec's `requirements.md` sits right above its
  `deltas` and `findings`.
- **Starts at the first file.** Opening a folder selects and shows the first file in the sidebar, with its folders
  opened.
- **The project's name in the title bar.** CLEARView names the project after the first `#` heading in its README,
  or else its Xcode workspace or project, its `Package.swift` or `package.json` name, or the folder's own name. The
  selected file's path is shown under the name.
- **Single files too.** Open one Markdown file to read it on its own: the sidebar lists just that file, and the
  title bar shows its name.
- **Markdown Studio's rendering.** Documents are converted with Markdown Studio 2.0's converter and styled like its
  rendered pane, in Light and Dark Mode: CommonMark plus GitHub-Flavored Markdown tables, strikethrough, task lists
  and automatic links, with fenced code coloured in Xcode's colours.
- **Always the latest version.** When the shown file changes on disk, saved from Markdown Studio or any other app,
  CLEARView shows the new version within a second or two, scrolled where you were. Files added to or removed from
  the folder show when you open it again.
- **Links that stay in the project.** Click a link to another Markdown file in the project to show it and select it
  in the sidebar. Web and email links open in your browser or mail app. Images load from the project folder, with
  relative addresses resolved against the document's own folder, from the web over HTTPS, or inline as `data:`
  addresses.
- **Read-only and safe.** CLEARView never changes a file. Scripts in documents never run, a page can't navigate
  away or open windows, and it can load only the files inside the opened folder.
- **Edit in Markdown Studio.** When Markdown Studio is installed, the Edit in Markdown Studio button at the right of
  the toolbar opens the shown file in it. Your edits show in CLEARView each time you save.
- **Asks what to open.** Started on its own, CLEARView shows the open panel. It also opens folders and Markdown
  files from Finder's Open With menu or dropped on its Dock icon, without becoming the default app for Markdown
  files.

## Requirements

- macOS 15 or later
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

> If your account can't write to `/Applications` (for example a standard, non-admin user, or an existing copy owned
> by another user), the script uses `sudo` for the move into `/Applications` and asks for an administrator password.
> Run the script itself without `sudo`, so the `build/` folder stays owned by you.

> The app is signed to run locally ("Sign to Run Locally"). To share a build with others without macOS security
> warnings, sign it with a Developer ID certificate and notarize it.

## Keyboard shortcuts

| Action | Shortcut |
| --- | --- |
| Open a folder or a Markdown file | ⌘O |
| Close the window (and quit) | ⌘W |

## How it's built

CLEARView is a SwiftUI app. The window is a `NavigationSplitView`: the sidebar is a `List` of the opened folder's
Markdown files, with a `DisclosureGroup` for each folder, and the detail pane is a `WKWebView` showing the selected
file. The page runs Markdown Studio 2.0's `markdown.js` and `syntax.js`, unmodified, under a content security policy
that allows no scripts of the page's own; images are served from the opened folder by a `WKURLSchemeHandler` that
refuses anything outside it.

The shown file is watched by a Swift task that compares the file's `stat` (device, inode, size and modification
time) twice a second, so a save, an editor's atomic replace, a delete or a move is seen within a second. The page
then swaps in the new text and keeps its scroll offset. The Edit in Markdown Studio button finds Markdown Studio by
its bundle identifier with `NSWorkspace` and asks it to open the file. Markdown Studio is sandboxed too, and macOS
gives it the same access to the file that CLEARView has. So CLEARView's sandbox gives it read-write access to what
you open, though it never writes, and Markdown Studio can save the file.

### Built under CLEAR

CLEARView follows CLEAR 1.3 (`clear/rules.md`). Each feature has a spec of numbered clauses
(`specs/<feature>/requirements.md`, changed only through deltas in `specs/<feature>/deltas/`) and a unit in the
`units/` Swift package with a narrow contract, an implementation, and audit tests written by an independent auditor
from the spec and contract alone. `app/` only wires the units together. `clear/bin/clear` runs the checks and the
evidence and reports each spec's verdict.

```
app/                         App entry, window, menus and wiring (no feature logic)
specs/                       One spec per feature: requirements.md (clauses), deltas/, findings/
├── project-files/           Which files a folder lists, in what order, the project's name, reading and watching a file
├── markdown-view/           Rendering a document: its look, images and links
├── viewer-window/           The window: opening, the sidebar, selection, the title, live updates and editing
└── policies/
    └── web-content-safety/  What the rendered page may never do
units/                       Swift package: one folder per unit, each with contract/, src/ and tests/audit/
├── Package.swift
├── project-files/
├── markdown-view/
└── viewer-window/
vendor/                      Markdown Studio 2.0's markdown.js and syntax.js, pinned by SHA-256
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

The evidence can't run clauses that need the running app. A person checks those by hand before a release, from the
list in [docs/hand-checks.md](docs/hand-checks.md).

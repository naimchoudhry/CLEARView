---
kind: supersede
clauses: { supersede: ["2.1", "2.2", "2.6", "2.8", "2.9"], add: ["2.13", "2.14", "2.15", "2.16", "2.17"] }
ticket: CV-27
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: a CLEAR project's `clear` folder holds the process's own files: its rules and roles in Markdown, but also
`VERSION`, the YAML and JSON settings and records, and the command itself, `clear/bin/clear`, a Python script. The
Files list shows only the Markdown ones, so the rest can be read only in another app. The owner asked (2026-12-22)
for CLEARView to open every file in that folder, the script among them, as text, and chose (2026-12-23) that folder
only, in 1.5.5 (16).

- 2.13 is 2.1 with every file of the CLEAR folder, the folder named `clear` directly inside the scanned folder, at
  any depth, except hidden ones (names starting with `.`, such as Finder's `.DS_Store`). Elsewhere, as before, only
  Markdown files.
- 2.14 is 2.2 with "a file it lists" for "a Markdown file", so `clear/bin` is listed for `clear/bin/clear`.
- 2.15 is 2.6 with "files" for "Markdown files", so the CLEAR folder's files sort among its Markdown files.
- 2.16 is 2.8 with "no Markdown file" for "no files": the first file is still the first Markdown file in list order,
  so a folder whose only files are the CLEAR folder's has none.
- 2.17 is 2.9 with "lists no files" for "has no Markdown files", so such a folder's tree isn't empty.

What can be opened on its own (Requirement 3) and the project's name (Requirement 4) stay as they are: a single file
opened on its own is still a Markdown file. 2.13 says that a hidden folder inside the CLEAR folder hides its other
files, as a hidden name does, while Markdown files are listed hidden or not (2.12).

Contract: in `units/project-files/contract/ProjectFilesContract.swift`, `ProjectFile`'s doc comment says a listed file
is a Markdown file or any file of the CLEAR folder (2.13), and the folder and tree comments cite 2.15. No type or
member changes.

Expected radius: `units/project-files/src/ProjectScanner.swift`, which picks the files to list; its consumer, the
viewer-window unit, which shows them (viewer-window CV-27-add); and the auditor's tests for 2.13 to 2.15, which
follow those of 2.1, 2.2 and 2.6.

Product checks: none.

Hazards:
- H1: doesn't apply, the scan lists more files; windows and tabs show them as any listed file.
- H2: 2.13: a folder that isn't a CLEAR project has no `clear` folder, or one that is just a folder, whose files are
  listed all the same; the rule is by the folder's name, not by `clear/rules.md`.
- H3: doesn't apply, no menu item or shortcut changes.
- H4: doesn't apply, the scanner shows nothing.
- H5: doesn't apply, the scanner touches no focus or selection.
- H6: doesn't apply, the scanner runs no `clear/bin/clear`.
- H7: doesn't apply, the folder is scanned once, when it is opened, as before.
- H8: 2.13: a `clear` folder holding many files, such as a large `sandbox`, lists them all; the scan's cost grows with
  them as with any Markdown files.
- H9: doesn't apply, no actions are queued.
- H10: doesn't apply, the scanner shows nothing.

Version: CLEARView 1.5.5 (16), as the owner chose (2026-12-23).

Open questions for Gate 1:
- The rule is by the folder's name, so any project with a top-level `clear` folder, CLEAR or not, lists its files.
  The alternative, only while the tree lists `clear/rules.md` (viewer-window#5.9), would tie the scanner to CLEAR.

Answers to the backward check (`findings/CV-27.md`, 2026-12-23):

- Open, `ProjectScanner.swift`'s comment citing 2.8: now cites 2.16.

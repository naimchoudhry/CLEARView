---
kind: add
clauses: { add: ["7.1"] }
ticket: CV-4
tier: 2
emergency: false
visible: false
---
Why: CV-3 gave CLEARView read-write access to what the user opens (viewer-window#7.6), so the sandbox no longer
makes sure CLEARView doesn't change a file, as the README promises. The CV-3 backward check found no code that
writes (`specs/viewer-window/findings/CV-3.md`), and flagged that no clause or test says so. The owner chose
(2026-12-05) to make it a clause in the two units that touch the user's files: project-files (7.1) and markdown-view
(markdown-view#5.1).

Expected radius: project-files (spec, evidence, and a `clear-implements` tag for 7.1 in the scanner, name finder,
reader and watcher). No behaviour changes.

Open questions for Gate 1:
- The evidence can show that scanning, reading and watching a test folder leave it as it was. It can't show that no
  other path writes: each change's backward check reads the code for that.
- Last-opened dates and other extended attributes aren't compared; macOS can change them whoever reads a file.

Backward check (`findings/CV-4.md`), as answered in this change:
- No flags. The auditor read all of `units/project-files/src/` and its callers and found only `fileExists`,
  `contentsOfDirectory`, `resourceValues`, `Data(contentsOf:)` and `stat`: nothing that creates, changes, moves or
  deletes a file or folder, or changes its permissions.
- Open 1 and 4: a change undone before the last snapshot, access dates and extended attributes can't be seen by the
  evidence, as the open questions above say. The code makes none of them.
- Open 2: the locked file and folder stay readable only when the tests run as root. The evidence runs as the
  owner's user, where they are locked.
- Open 3: the watcher is watched on files nobody changes, which is all 7.1 asks. Changes during a watch are 6.1's
  evidence.

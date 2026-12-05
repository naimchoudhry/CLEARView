---
kind: add
clauses: { add: ["5.1"] }
ticket: CV-4
tier: 3
emergency: false
visible: false
---
Why: CV-3 gave CLEARView read-write access to what the user opens (viewer-window#7.6), so the sandbox no longer
makes sure CLEARView doesn't change a file, as the README promises. The CV-3 backward check found no code that
writes (`specs/viewer-window/findings/CV-3.md`), and flagged that no clause or test says so. The owner chose
(2026-12-05) to make it a clause in the two units that touch the user's files: markdown-view (5.1) and project-files
(project-files#7.1).

Expected radius: markdown-view (spec, evidence, and a `clear-implements` tag for 5.1 in the file server). No
behaviour changes.

Open questions for Gate 1:
- The evidence can show that showing a document and loading its image leave a test folder as it was. It can't show
  that no other path writes: each change's backward check reads the code for that.
- Last-opened dates and other extended attributes aren't compared; macOS can change them whoever reads a file.

Backward check (`findings/CV-4.md`), as answered in this change:
- No code writes. The auditor read all of `units/markdown-view/src/` and its callers: the only reads of the opened
  folder are `realpath`, `resourceValues` and `Data(contentsOf:)` in the file server. WebKit may keep its own caches
  in the app's container, outside the opened folder.
- Flag 1 (evidence weaker than clause): the snapshot left out the opened folder itself, so a `chmod` or `touch` of
  it would have passed. The evidence auditor fixed it: the snapshot records the folder as ".", both tests compare
  it, and the evidence passes.
- Open 1: the scheme handler in `MarkdownPage.swift` reads no file. It hands each request to the file server, which
  does the read and carries the tag.
- Open 2: the tests need a display, like the unit's other page tests. The evidence runner provides one.
- Open 3 and 4: no link or unreadable file in the test folder, and `outside.txt` checked by contents only. The
  auditor counts neither as weaker evidence, since the code only reads.
- Open 5 and 6: access dates, extended attributes and a change undone before the last snapshot can't be seen by the
  evidence, as the open questions above say. The code makes none of them.

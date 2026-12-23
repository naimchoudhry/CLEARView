---
kind: supersede
clauses: { supersede: ["3.3", "5.14"], add: ["3.8", "5.16", "5.17"] }
ticket: CV-27
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: the Files list now holds every file of a project's `clear` folder (project-files CV-27, 2.13), not only its
Markdown files, and a file that isn't Markdown can't be shown as a Markdown document: YAML, JSON and the command's
Python script would be run together into paragraphs. The owner asked (2026-12-22) for them to be shown as text, the
script among them, in 1.5.5 (16).

- 5.17 is new: a file that isn't a Markdown file is shown as a page of its name, its path and its whole text in a
  code block, coloured for its language where the page knows it (YAML, JSON, Swift, Python, shell), as an evidence
  file's page (15.8) is shown without its "Uses:" line. It is read and watched as a Markdown file is.
- 3.8 is 3.3 for a tree that lists no files (project-files#2.17), with a sentence for one that lists files but
  has no first file, as when its only files are the CLEAR folder's: "No File Selected" (5.12), as the app shows today.
- 5.16 is 5.14 with its running-app Example's walk through `clear` changed: Down from `clear` now selects the first
  file it holds in list order, which in a CLEAR project is no longer `clear/rules.md`.

Contract: in `units/viewer-window/contract/ViewerWindowContract.swift`, `ViewerWindowEntryPoint` gains
`textFileDocument(relativePath:text:)`, the page's document, and `textFileLanguage(name:text:)`, the language that
names its code block, or nil. The sandbox stub `clear/sandbox/stubs/viewer-window/ViewerWindowUnit.swift` gains both.

Expected radius: `units/viewer-window/src/ViewerModel+Window.swift` and the files tagged with 3.3, retagged for 3.8,
`units/viewer-window/src/ViewerModel+Reading.swift` (which document a read file is shown as),
`units/viewer-window/src/ViewerEvidencePage.swift` (the page, shared with 15.8) and
`units/viewer-window/src/ViewerWindowUnit.swift` (the entry point); and the auditor's tests for 5.16 and 5.17, those
of 5.16 following 5.14's.

Product checks: viewer-window#3.8 observe, viewer-window#5.16 observe, viewer-window#5.17 eye (needs app: the Open… button on a folder with no listed file, walking into `clear` with the keys, and a YAML file and the command's script shown in their colours)

Hazards:
- H1: 5.17: the same non-Markdown file in two tabs or windows is read and shown in each, as a Markdown file is.
- H2: 5.17: the page is by the file's name and first line alone, in a CLEAR project or not.
- H3: doesn't apply, no menu item or shortcut changes.
- H4: 5.17: the text is a code block, one element WebKit renders, so finds and highlights reach it (13.x), as on an
  evidence file's page.
- H5: 5.16: the keys move through the list as before; only which file follows `clear` changes.
- H6: doesn't apply, nothing runs `clear/bin/clear`; the page only reads it.
- H7: 5.17: a file that changes while shown is read again and shown again (5.8), such as `clear/todo.json` after a
  refresh.
- H8: 5.17: a large file, such as `clear/bin/clear` (about 3,800 lines), is one code block; the page colours it as
  it colours a large Swift file on an evidence page.
- H9: doesn't apply, no actions are queued.
- H10: 5.17: the page is a heading, a path and a code block, which VoiceOver reads as it reads an evidence file's page.

Version: CLEARView 1.5.5 (16), as the owner chose (2026-12-23).

Open questions for Gate 1:
- Edit in Markdown Studio stays in the toolbar for these files (8.8, 11.2), as Markdown Studio opens any text file.
  Open in Xcode, as on an evidence file's page (15.9), would supersede 11.2 and 15.9.
- A folder page (Requirement 14) gives a non-Markdown file a summary as for any file (14.3), its opening text, such as
  "pin: exact" for `models.yaml`. Left as it is.
- The project search (12.4) searches every listed file, so it now finds text in the CLEAR folder's files too.

Changed after Gate 1 (2026-12-23), from the auditor's round: 3.3 is superseded too (3.8), 5.17 names every way a
file comes to be shown (12.6 among them) and says which `#!` lines name Python and shell (a word of the line), and
project-files 2.8 and 2.9 are superseded (2.16, 2.17).

Answers to the backward check (`findings/CV-27.md`, 2026-12-23):

- FLAG (no clause), CRLF: fixed. The first line now ends at any line break (`Character.isNewline`), so
  `#!/bin/sh` with CRLF line ends is `bash`, as 5.17 says; the code was wrong, not the clause.
- FLAG (untagged), `ViewerWindowUnit.swift`: tagged `viewer-window#5.17`.
- FLAG (evidence weaker than clause), CRLF and Markdown characters in a name: the auditor adds a CRLF test and a
  heading test with `__init__.py`.
- Clauses that cite a superseded clause in passing (3.1, 5.15 and 8.7 cite project-files#2.6 or #2.8; 15.5 and
  15.6's running-app Examples name 5.14's tests, now 5.16's) keep their text: each tombstone names the clause that
  took its place, and changing their words would take a clarify delta, with hand checks, for no change in behaviour.
  A departure from the rule that cross-references stay current, written here for the owner (input for CLEAR 0.9).

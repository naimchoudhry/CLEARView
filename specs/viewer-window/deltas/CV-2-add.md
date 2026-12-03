---
kind: add
clauses: { add: ["5.8", "8.1", "8.2", "8.3", "8.4"] }
ticket: CV-2
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner asked (2026-12-03) for a button at the top right of the window that opens the shown document in
Markdown Studio, when it is installed, so it can be edited there; and for CLEARView to watch the shown document
and update the view when it changes. This replaces CV-1's "files aren't watched" for the selected file.

Contract: `ViewerFileEditing`, `ViewerEditButton`, the model's `editButton`, `alert` and `editInMarkdownStudio()`,
and the entry point's `makeModel(scanner:reader:watcher:editor:)` and `makeMarkdownStudioEditor()`.
`makeModel(scanner:reader:)` stays, for a model that watches nothing and finds no Markdown Studio.

Expected radius: viewer-window (contract, model, window view, a Markdown Studio editor in src), app/ (wiring), the
viewer-window sandbox stub in `clear/sandbox/stubs/`, which follows the contract, and README.md.

Open questions for Gate 1:
- 5.8: only the selected file is watched. The sidebar isn't scanned again when files are added, renamed or
  removed; open the folder again to see them.
- 8.1: the button shows only while Markdown Studio is installed, and is dimmed while no file is shown. It has no
  menu command or keyboard shortcut.
- 8.4: Markdown Studio is found by its bundle identifier, `com.example.MarkdownStudio`, a placeholder that will
  change when Markdown Studio gets a real one.
- 8.2: Markdown Studio is sandboxed. The file is handed to it through macOS, which gives it access to that file;
  CLEARView itself still never writes.
- Raised by the evidence auditor, and not stated by any clause; the code does as follows:
  - 8.4: only a file read and shown counts as "a file is shown", not a message. If Markdown Studio is installed
    while CLEARView is open, the button appears when the next file is shown.
  - 8.2: `editInMarkdownStudio()` does nothing while the button is hidden, even with a file shown.
  - 8.3: when Markdown Studio opens the file, `alert` is left as it was.
- Raised by the backward check, and not stated by any clause:
  - 5.8: a file that can't be read when it's looked at, such as one saved by an editor that deletes it and then
    writes it again, caught between the two, shows "Can't Read" until the next look. The page is then made again,
    so it starts at the top.
  - 8.1: a shown file that is deleted stays shown, with the button pressable, until the next look, up to half a
    second later.

Backward check (`findings/CV-2.md`), as answered in this change:
- Flag 1: `install.sh` now moves the new copy in beside the old one before replacing it, so a move that fails
  leaves the installed app as it was. No spec covers the installer, so no delta can carry it; it's in this change
  because the owner asked for it with CV-2, on 2026-12-03.
- Flags 2 and 3: removed: the button's tooltip, and the model's check that skipped a detail equal to the one shown.
- Flag 4: `MarkdownStudioEditor.swift` is tagged 8.3, and `ViewerWindowUnit.swift` 8.1.
- Flags 5 to 7 are accepted. 8.4's test means something only on a Mac with Markdown Studio installed, as the
  owner's is. 8.3's alert is checked in the model, not in the window; it shows only when macOS can't open Markdown
  Studio. 8.2's opening in Markdown Studio is its hand check.

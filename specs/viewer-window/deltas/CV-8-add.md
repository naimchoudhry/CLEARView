---
kind: add
clauses: { add: ["8.5", "8.6", "8.7"] }
ticket: CV-8
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.2.1. The owner asked (2026-12-08) for the sidebar's shortcut menu to offer Edit in Markdown Studio
for a file, opening it there, and Edit All Files in Markdown Studio for a folder, opening every file in the folder
but none in its sub-folders, both only while Markdown Studio is available, as the toolbar button is (8.5–8.7).

Contract:
- `ViewerFileEditing.edit(_:)` takes a list of file URLs, which Markdown Studio is asked to open in one request: the
  toolbar button's one file (8.2), a sidebar file (8.6) or a folder's files (8.7).
- New: `ViewerEditMenuItem`, the item a sidebar row's shortcut menu offers: `.hidden`, `.editFile` or
  `.editAllFiles`.
- `ViewerModeling` gains `editMenuItem(for:)` and `editInMarkdownStudio(_:)`.

Expected radius: viewer-window (contract, model, sidebar and the Markdown Studio editor) and app/ only if the
editor's wiring changes. The sandbox stub stubs only the entry point, which doesn't change. help lists the release in
Version History (help CV-8-supersede), and its Guide names the new items. The release sets the app's version,
1.2.1 (build 5), in `CLEARView.xcodeproj/project.pbxproj`, which makes every hand check stale, so
`docs/hand-checks.md` lists them all again, with 8.5, 8.6 and 8.7 among them; README's What's new and Features
change with it.

Open questions for Gate 1:
- 8.5: a folder whose files are all in its sub-folders leaves Edit All Files in Markdown Studio out of its menu
  rather than showing it dimmed.
- 8.5: like the toolbar button, the items follow 8.4's check, made when the model is made and each time a file is
  shown, not each time a menu opens: Markdown Studio installed while a window is open shows them from the next
  file shown.
- 8.7: Markdown Studio places each file it opens as its own File ▸ Open Documents In setting says; with Ask Each
  Time it asks about every file after the first, as when several files are opened from Finder.
- 8.7: a folder's files open however many there are, with no confirmation.
- 8.5–8.7: the items are only in the Files section's shortcut menu, not on the project search's results or the
  tabs.

Backward check (`findings/CV-8.md`), answered (2026-12-08):
- Flag, untagged (the fuzz test's tag names 8.7, 8.6 and 8.5): allowed. `clear/rules.md` (Tags) writes an audit
  test's tag as `// clear-clause: <spec>#<id>[, …]`, and the auditor's role file has a test that checks several
  clauses list them all; one clause per line is the rule for implementation tags.
- Flag, evidence weaker than clause (the menu's order, titles and wiring): stays a hand check, as for 5.13's and
  10.4's menus: `swift test` can't read a hosted SwiftUI view's menu.
- Open, the closed-window guard: as in CV-6, `editInMarkdownStudio(_:)` does nothing once the window has closed
  (9.6), as the button's action doesn't. A closed window has no menu, so nothing observable depends on it.
- Open, `paths.first`: the sidebar selects one row at a time, so its menu always acts on one path, as Open in New
  Tab and Show in Finder do.
- Open, no confirmation for many files: the Gate 1 question above.
- Open, the "Seen" lines: they record what Claude saw while trying the installed 1.2.1 (build 5), as every "Seen"
  line does; `docs/hand-checks.md` says they aren't a record and only the owner's own check counts.
- Open, the shortest `makeModel`'s items: the evidence holds them `.hidden`, as its doc comment says.

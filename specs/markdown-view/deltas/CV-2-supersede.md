---
kind: supersede
clauses: { supersede: ["1.4"], add: ["1.8", "1.9"] }
ticket: CV-2
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView now shows the shown file's changes as they're saved (viewer-window#5.8, asked for by the owner on
2026-12-03). Under 1.4 every new text scrolled back to the top, so each save in Markdown Studio would have jumped the
reader to the start. 1.8 keeps 1.4's behaviour for another file (another path, or another opened folder); 1.9 keeps
the reader's place when the same file is shown with new text.

Expected radius: markdown-view (the page's Swift side and `view.js`). The contract doesn't change.

Open questions for Gate 1:
- 1.9: the place kept is the scroll offset. An edit above the part being read moves that part down by the height
  of what was added.

Backward check (`findings/CV-2.md`), as answered in this change:
- Flag 1: `MarkdownPageView.swift` keeps its 1.8 and 1.9 tags and gains 1.7. It keeps one page for the view's
  lifetime, which is what keeps the reader's place (1.9), and gives the page its configuration before the document,
  which is how the page tells a document from another opened folder (1.8). Its comment now says so.
- Flags 2 and 3: the evidence auditor added tests through `makeView` for 1.8 and 1.9, among them the same path and
  text from another opened folder. Through the view that case didn't scroll to the top before, since the page
  skipped any document equal to the last one, whatever its folder; it now shows it again when the folder changes.
- The open question on a file that can't be read for a moment is in viewer-window's `CV-2-add.md` (5.8).

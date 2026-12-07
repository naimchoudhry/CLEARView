---
kind: supersede
clauses: { supersede: ["14.3"], add: ["14.6"] }
ticket: CV-7
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.2 shows front matter as Markdown Studio 2.1's converter reads it (markdown-view CV-7-add,
markdown-view#1.11). A folder's page summarizes each file after passing over its front matter (14.3), but by a
looser rule: any white space before or after a `---` or `...` line counted. A first line " ---" or a closing line
"  ..." therefore started or ended front matter for the summary and not on the page. The owner chose (2026-12-07) to
read front matter as the converter does. 14.6 is 14.3 with the converter's rule (a first line `---` and a later
`---` or `...`, each with nothing after it but spaces or tabs) and three Examples for it; the rest is unchanged.

Contract: the doc comments of `ViewerFolderEntry.line` and `ViewerWindowEntryPoint.fileSummary(_:)` cite 14.6
instead of 14.3.

Expected radius: viewer-window's `ViewerFileSummary.swift` and the tags that cite 14.3. Besides the front matter
rule, the summary now reads a heading underline, a thematic break or a list item's marker with only spaces or tabs
around its marks, as the converter does. It took any white space, so a line `---` with a no-break space after it
underlined a heading for the summary and not on the page, an edge case that 14.6's evidence found. For the same
reason the summary reads a vertical tab as a space before reading emphasis: the converter takes it as white space,
Foundation's Markdown parser didn't, so `*`, a vertical tab and `*` was emphasis only in the summary.

Backward check (`findings/CV-7.md`), answered (2026-12-07):
- Flag, no clause (a heading underline or thematic break with other white space): 14.6 now says that, as in the
  converter, only spaces or tabs may stand there or after a list item's marker, and a new Example fixes three such
  lines.
- Flag, evidence weaker than clause (nothing held that rule): the evidence now tests underlines and thematic breaks
  with a no-break space and other white space after their marks, and with spaces or tabs.
- Flag, tombstone (14.1, 14.4's Decided line and 14.5 cite 14.3): kept. A live clause can't change in place (the
  ids check refuses it), and superseding 14.1 and 14.5 only to renumber a reference would make their evidence and
  hand checks stale with nothing changed. 14.3's tombstone names 14.6, as 7.5's does for 2.5's Decided line.
- Flag, evidence weaker than clause (summaries checked with `contains`): those tests now expect the exact summary.
- Open, line endings: the summary and the converter both turn CRLF and CR into LF first, so they agree.
- Open, the indented `...` Example: the converter ends front matter only at a line that starts with `---` or `...`,
  so "  ..." is text on the page too, and both read "title: X ...".
- Open, searching for "kind: add": the summary passes over front matter, so 14.6 doesn't meet that question (the
  markdown-view delta's Gate 1 question).

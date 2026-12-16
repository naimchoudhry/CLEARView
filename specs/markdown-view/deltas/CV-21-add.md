---
kind: add
clauses: { add: ["6.12"] }
ticket: CV-21
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: a bug. The owner saw (2026-12-16, 1.5.2 (13)) that choosing some tasks in the Tasks list finds the clause, "1 of
1", and scrolls to it, but shows no yellow: find-replace#1.6 in Markdown Studio, for one. The clause violated is 6.9,
whose last Example says that the matches show yellow in the running app.

Cause: WebKit paints no CSS highlight on text that lies directly in an element that also holds a block. A list item
with a nested list is one, where no blank line separates the items: its text lies in the `li`, above the nested list. With
blank lines between the items, the converter gives the text a `p`, and it paints. 28 of the 38 clauses in Markdown Studio's
backlog showed no yellow, 84 of 114 finds over three rounds, the same ones each time. Any find that matches such text
is hit: the find bar, the project search, the Evidence list and links to a clause. 6.9's evidence reads
`CSS.highlights`, which held the right ranges all along, so it passed; 6.12 is about what is painted.

The fix: as a document is shown, the page puts each such text in a `span` of its own (`wrapLooseText` in `view.js`).
A find still changes no markup, as 6.9 has it. With it, 114 of 114 finds painted, in a test program outside the app,
with the app's page and scripts. The place and size of every item, paragraph, heading and code element, and the length
of the text, were the same with and without it, in six of Markdown Studio's specs.

Contract: no change.

Expected radius: `units/markdown-view/src/Resources/view.js`; the auditor's evidence for 6.12, whose regression test
cites 6.9 too; README, Version History (help CV-21-supersede), `docs/hand-checks.md` and the version.

Product checks: none. The evidence can measure the pixels of a picture of the page (`clear-needs: display`). A web view in no window, or in a process without a running event loop, updates its highlights late or never, so the test needs a window on screen and a wait for a frame, and first measures a match in a plain paragraph as its reference.

Trial: none was made. 6.12 sets no new look: the colours are 6.9's.

Version: CLEARView 1.5.3 (14), after 1.5.2 (13), which is released (tag `v1.5.2`). The owner chose (2026-12-16) to
release this fix by itself, without CV-20.

Open questions for Gate 1:
- `view.js` is tagged with 24 clauses, so editing it lapses the checks on the built app of markdown-view#4.3 and #6.9
  and web-content-safety#2.2, as CV-18's edit did.
- A document's own HTML can lay out a little differently: a quote whose last thing is bare text after a paragraph
  gains that paragraph's bottom margin, as the paragraph is then no longer the quote's last element. Markdown makes
  no such quote. The clause's Must not leaves it out.
- Markdown Studio's rendered pane shows its matches the same way and may have the same fault. It wasn't checked; its
  pane is edited, so the same fix may not suit it.

Backward check (`findings/CV-21.md`), answered (2026-12-16). No behaviour without a clause.
- Flag, evidence weaker than clause (the place of the text): the auditor's layout test now also compares the client
  rects of every piece of text with those in the converter's HTML.
- Flag, evidence weaker than clause (a document shown while a search is active): a new test finds, shows four more
  documents and checks the paint in each.
- Open, the kinds of element beside the text: a probe found that WebKit also leaves the paint out beside a child laid
  out as a table's row, cell, row group or caption, and beside a `display: contents` child that holds a block, which
  only a document's own HTML makes. `view.js` now treats every child that isn't laid out inline as a block, and a
  regression test covers these.
- Open, text that is only white space: left as it is. 6.12 is about the text `#document` shows, and nothing is
  shown there.
- Open, `#document > :first-child`: like the quote above, only a document's own HTML meets it. One that starts with
  bare text above a block keeps that block's top margin.

`swift test` without `--no-parallel` runs this spec's tests all at once, and the paint tests can then make an older
test wait past its 5 seconds. `clear/bin/clear evidence` runs them one at a time, and they pass.

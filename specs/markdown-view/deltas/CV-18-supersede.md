---
kind: supersede
clauses: { supersede: ["4.2"], add: ["4.3", "4.4"] }
ticket: CV-18
tier: 3
emergency: false
visible: true        # user docs change in the same change
---
Why: the CLEAR Command page's table links to each command's section (help CV-18-supersede), and the owner chose
(2026-12-13) a page in the Markdown view, which follows the app's zoom, over a native one. Until now a link such as
`#usage` did nothing (4.1, 4.2), and headings had no ids. 4.4 gives each heading GitHub's id; 4.3 is 4.2 with a link
to an element of the document scrolling to it, so a table of contents works in every document CLEARView shows.
4.1 is unchanged: it still reads `#usage` as `.ignored`, as the page scrolls before it asks.

Contract: no change. The front matter's `clear:` moves to 0.5 with this delta.

Expected radius: the markdown-view unit's page script (`Resources/view.js`) and its tags; the auditor's evidence for
4.3 and 4.4, which follows 4.2's; the guide's Links & Images section; README.

Product checks: markdown-view#4.3 (needs app: with no opener, an external link opens in the default browser, as 4.2's
did). The in-page scrolling runs in a WebKit view in the evidence, as 4.2's other tests do (`clear-needs: display`).

Trial: settled with help CV-18 on `trial/CV-18` (the owner: "Looks right", 2026-12-13).

Version: part of CLEARView 1.5.1 (12), as the owner chose (2026-12-13).

Open questions for Gate 1:
- `view.js` is tagged with 23 clauses, so editing it lapses the hand checks of markdown-view#6.9 and
  web-content-safety#2.2, whose tags it holds; 4.2's goes with it, superseded by 4.3, which takes its place.

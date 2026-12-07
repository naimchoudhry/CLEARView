---
kind: add
clauses: { supersede: ["1.1"], add: ["1.10", "1.11", "2.6"] }
ticket: CV-7
tier: 3
emergency: false
visible: true        # user docs change in the same change
dependencies: { update: ["MarkdownStudioScripts (vendor/): markdown.js from Markdown Studio 2.1 (commit b602c3c)"] }
---
Why: CLEARView 1.2. Every CLEAR spec and delta starts with front matter. Markdown Studio 2.0's converter showed it as
a rule and then one heading of its lines run together, such as "clear: 0.3 spec: markdown-view tier: 3 …".
Markdown Studio 2.1 (its MS-1) reads front matter and shows its fields in a quiet panel, names beside values. The
owner asked (2026-12-07) for CLEARView to take that change. 1.10 is 1.1 without a version named, as
`clear/dependencies.yaml` pins it; 1.11 is what the panel holds and 2.6 how it looks. The front matter moves to
`clear: 0.3` (PROC-2).

Dependency: `vendor/MarkdownStudioScripts/Resources/markdown.js` becomes Markdown Studio 2.1's, copied unmodified
from its commit b602c3c (MS-1), the last commit to change it. The only change since 2.0 is front matter (Markdown
Studio's markdown-conversion Requirement 15, whose evidence lives in Markdown Studio). `syntax.js` is unchanged
since 2.0. `clear/dependencies.yaml` names the new upstream and SHA-256. A minor upgrade, so an Add. The new
converter also writes front matter back when an edited page is turned into Markdown (`fromDOM`); CLEARView never
edits a page and calls only `toHTML`, so that code is unused here.

Contract: the doc comment of `MarkdownPageNames.contentElementID` cites 1.10 instead of 1.1.

Expected radius: vendor/ (`markdown.js` and `vendor/README.md`), `clear/dependencies.yaml`, markdown-view's
stylesheet (`page.html`, for 2.6), the tags that cite 1.1 and a comment in `view.js`; the user docs (README, the
Guide, Version History) and `docs/hand-checks.md`; and the app's version, 1.2 (4), in
`CLEARView.xcodeproj/project.pbxproj`, which no clause sets (`clear/rules.md`, Project docs).

Open questions for Gate 1:
- A project search (viewer-window Requirement 12) matches a file's lines as written, so "kind: add" finds a delta's
  front matter line. Clicking that result runs the same search in the page (viewer-window#12.6), where a field's
  name and value are separate blocks (6.2), so the page finds no match for "kind: add". Searching for the name or
  the value alone finds it. 2.0 showed the line inside one heading, where it matched.
- The panel's text can be selected and copied here (1.11), and not in Markdown Studio, whose pane is edited.

Backward check (`findings/CV-7.md`), answered (2026-12-07):
- Flag, no clause (2 px between fields): 2.6 now says it, as Markdown Studio's stylesheet has it, and its first
  Example names the `dl`'s gaps; the evidence measures them.
- Flag, no clause (`fromDOM` writes front matter back): accepted. It's part of the unmodified vendored file and
  unused here, as the Dependency paragraph now says.
- Flag, untagged (the vendored file's tag line names Markdown Studio's clauses, four on a line): accepted. Vendored
  files are copied unmodified, so their tags cite the upstream's clauses; the tags check reads only this
  repository's own code (`units/`, `app/`).
- Flag, untagged (`view.js` cites 1.11): kept. `view.js` puts the converter's HTML into `#document`, so the front
  matter block is its first child, as 1.11 says, and it drops the block's `contenteditable`. A comment on `show`
  now says so.
- Flag, no clause (the version in `project.pbxproj`): release housekeeping, now named in the radius, as in CV-6.
  No clause sets the version; `clear/rules.md` (Project docs) does.
- Flag, evidence weaker than clause (a long value): 2.6's Example now fixes that the value wraps, and its right
  edge at least 15 px (the border and padding) inside the box's; the evidence checks both.
- Flag, evidence weaker than clause (`data-raw`): 1.11's Must not now says the source stays, unshown, in that
  attribute; the evidence checks what's shown.
- Flag, evidence weaker than clause (how fields are listed): 1.11 now states the converter's rule, with Examples
  for added lines, a comment, a `key:value` line and a first `-` line; the evidence covers them, with a property
  test.
- Open, 2.1 names Markdown Studio 2.0's stylesheet: it stays. 2.1's stylesheet differs from 2.0's only by the
  front matter rules, which 2.6 states; `page.html`'s comment names 2.1 because the file now holds both.
- Open, `data-raw` in the page: answered by 1.11's Must not.
- Open, searching for "kind: add": the Gate 1 question above. The Guide's Limitations line says how it is now; if
  Gate 1 changes it, the line changes.
- Open, Markdown Studio's clauses and the SHA-256: the hygiene check confirms the pin, and b602c3c is the last
  Markdown Studio commit to change `markdown.js`. 1.11 now states the listing rule itself, so this spec no longer
  leans on reading markdown-conversion#15.2.
- Open, hand checks: 1.11's and 2.6's evidence runs in the evidence runner, which has a display, and passes, so
  they need no hand check; the 76 are unchanged.

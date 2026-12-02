---
kind: add
clauses: { add: ["1.1", "1.2", "1.3", "1.4", "1.5", "1.6", "1.7", "2.1", "2.2", "2.3", "3.1", "3.2", "3.3", "4.1", "4.2"] }
ticket: CV-1
tier: 3
emergency: false
visible: true
dependencies: { add: ["MarkdownStudioScripts (vendor/): markdown.js and syntax.js from Markdown Studio 2.0"] }
---
Why: CLEARView 1.0 renders the selected file the way Markdown Studio's rendered pane does, as the owner asked.

Dependency: Markdown Studio 2.0's converter (`markdown.js`) and code tokenizer (`syntax.js`) are copied unmodified
into `vendor/` (sources and SHA-256 in `clear/dependencies.yaml`). They bring behaviour these clauses don't list
one by one: the full Markdown dialect of Markdown Studio's markdown-conversion spec (CommonMark with GitHub's
tables, task lists, strikethrough and autolinks), its sanitising of raw HTML, and its list of languages. Their own
evidence lives in Markdown Studio. `Markdown.fromDOM` and the other editing functions are present but unused.

Expected radius: markdown-view (new unit), vendor/, units/Package.swift.

Open questions for Gate 1:
- 3.2: images with https addresses load from the web, as in Markdown Studio (and on GitHub). This tells the image's
  server that the document was opened. Plain http images don't load; allowing them needs an App Transport
  Security exception for web content.
- 1.6, 1.7, 3.3 and the wider 2.1 come from the backward check (`findings/CV-1.md`): behaviour the code had that
  no clause asked for, kept and written down.
- `vendor/MarkdownStudioScripts/MarkdownStudioScripts.swift` is a small hand-written wrapper that hands the unit
  Markdown Studio's two scripts. It isn't listed in `clear/dependencies.yaml`, which is the person's file. Should
  it be listed there, or moved into `units/markdown-view/src/`?
- Known limit: a single file opened on its own can't show images beside it, because the sandbox gives CLEARView
  that one file only. Opening its folder shows them.

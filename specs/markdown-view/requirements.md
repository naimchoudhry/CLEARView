---
clear: 0.5
spec: markdown-view
tier: 3
owners:
  spec: "@naimchoudhry"
units: [markdown-view]
evidence: tests/audit/markdown-view/
run: "cd units && swift test --filter 'MarkdownViewAudit'"
setup: none
time_limit: 60
---

# Markdown view

The right-hand pane: one Markdown document at a time, rendered the way Markdown Studio's rendered pane shows it,
read-only, at the app's zoom, and searchable with the window's find bar. What document content and links may do is
limited by the web-content-safety policy.

The view is the app's own page in a `WKWebView` (`MarkdownPageHosting`, made by `MarkdownViewEntryPoint.makePage`).
Markdown is converted by Markdown Studio's converter (`markdown.js`, Markdown Studio 2.1's since delta CV-7) and code
is tokenized by its `syntax.js`, both copied unmodified (delta CV-1); `clear/dependencies.yaml` names the version
and pins each file. Examples give a document's text as a JSON-style string and describe what the
page's content element, `#document`, then holds. A document's path is relative to the opened folder (the
configuration's `root`); `/tmp/P` stands for a temporary folder.

Subjects: THE Markdown_View (the page and the view that hosts it).

### Requirement 1: Rendering

- [1.1] SUPERSEDED by 1.10 on 2026-12-07 (delta CV-7)

- [1.2] WHEN a document is shown, THE Markdown_View SHALL make every checkbox in it read-only (disabled), keeping
  whether it is checked.
  - Example: "- [x] done\n- [ ] todo" → two checkboxes, both disabled, the first checked and the second not.
  - Example: "<div><input type=\"checkbox\" checked> <input type=\"checkbox\"></div>" → both disabled, the first
    checked and the second not.

- [1.3] THE Markdown_View SHALL show documents read-only: their text can be selected and copied, not edited.
  - Must not: make `#document` or anything in it editable.
  - Example: after showing "text", `document.getElementById('document').isContentEditable` → false, and
    `document.designMode` → "off".
  - Example: after showing "Some *text*.", selecting all of `#document` → `getSelection().toString()` is
    "Some text.".
  - Example: "<div><input type=\"text\" value=\"a\"><textarea>b</textarea><select><option>c</option></select>
    <button>d</button></div>" → every one of these controls is disabled.

- [1.4] SUPERSEDED by 1.8 on 2026-12-03 (delta CV-2)

- [1.5] WHEN the document is empty, THE Markdown_View SHALL show an empty `#document`.
  - Example: "" → `#document` has no child nodes.

- [1.6] WHEN the converter fails on a document, THE Markdown_View SHALL show the document's text as plain text.
  - Must not: keep showing the previous document, or show nothing.
  - Example: with the page's `Markdown.toHTML` replaced by a function that throws, showing "# Title" → `#document`
    holds one text node, "# Title".
  - Decided: 2026-12-02. A document the converter can't handle is still worth reading.

- [1.7] WHEN the window updates while showing a document, and the document to show is the same (the same text and
  path), THE Markdown_View SHALL leave the page as it is, scrolled where it was.
  - Must not: render the document again, or scroll back to the top.
  - Example: showing 200 paragraphs through the view, scrolling to y = 2000, then updating the view with the same
    document → `window.scrollY` is still 2000.
  - Decided: 2026-12-02. The window updates for many reasons, such as becoming active; only a changed document
    should move the reader back to the top.

- [1.8] WHEN a document at another path, or from another opened folder (the configuration's `root`), is shown, THE
  Markdown_View SHALL replace the content and scroll back to the top.
  - Example: show 200 paragraphs at `docs/a.md`, scroll to y = 2000, then show "# Next" at `docs/b.md` →
    `#document` holds only that heading, and `window.scrollY` → 0.
  - Example: with root `/tmp/P`, show 200 paragraphs at `docs/a.md` and scroll to y = 2000; then, with root
    `/tmp/Q`, show 300 paragraphs at `docs/a.md` → `#document` holds 300 paragraphs, and `window.scrollY` → 0.

- [1.9] WHEN the shown document is shown again with other text, at the same path and from the same opened folder,
  THE Markdown_View SHALL replace the content and keep the page scrolled where it was, as far as the new content
  reaches.
  - Must not: scroll back to the top.
  - Example: show 200 paragraphs at `docs/a.md`, scroll to y = 2000, then show the same 200 paragraphs and a 201st
    at `docs/a.md` → `#document` holds 201 paragraphs, and `window.scrollY` is still 2000.
  - Example: show 200 paragraphs at `docs/a.md`, scroll to y = 2000, then show "# Short" at `docs/a.md` →
    `#document` holds only that heading, and `window.scrollY` is as far down as the page now scrolls (its
    `scrollHeight` less `innerHeight`, and 0 if that is less than 0).
  - Decided: 2026-12-03. A file that changes while it is shown, such as one being edited in Markdown Studio
    (viewer-window#5.8), keeps the reader's place; only another file starts at the top.

- [1.10] WHEN a document is shown, THE Markdown_View SHALL convert its text with the converter it copies from
  Markdown Studio (`markdown.js`, of the version `clear/dependencies.yaml` names) and show the result as the content
  of the page's `#document` element.
  - Example: "# Title\n\nSome *text*." → `#document` holds an `h1` whose text is "Title", then a `p` holding
    "Some ", an `em` with "text", and ".".
  - Example: "| a | b |\n|---|---|\n| 1 | 2 |" → a `table` whose header cells are "a" and "b", with one row of
    cells "1" and "2".
  - Example: "```swift\nlet x = 1\n```" → a `pre` whose text is "let x = 1".
  - Decided: 2026-12-02. The converter is Markdown Studio's, so documents look as they do there. 2026-12-07 (delta
    CV-7): 1.1 named Markdown Studio 2.0's converter. This clause names no version, as `clear/dependencies.yaml`
    pins it, so taking a newer converter needs no new clause.

- [1.11] WHEN a document starts with front matter, as Markdown Studio's converter reads it (its
  markdown-conversion#15.1: a first line `---` and a later line `---` or `...`, each with nothing after it but
  spaces or tabs), THE Markdown_View SHALL show the converter's front matter block first in `#document`: a `div`
  with the classes `md-raw` and `md-front-matter`, holding one `dl` that lists the fields as the converter lists
  them (its markdown-conversion#15.2), each name a `dt` and its value the `dd` after it. The rest of the document
  follows the block. A line that starts with none of a space, a tab, `#` and `-`, and has a `:` with a space, a tab
  or the line's end after it, starts a field: its name is the text before the first such `:`, and its value the
  rest, without spaces or tabs at its ends. A line that starts with a space, a tab or `-` adds a line to the entry
  before it; the added lines lose the indent they all share, and an empty value with lines added is just those
  lines. A blank line is passed over. Any other line, such as a `#` comment, or a `-` line with no entry before it,
  is an entry of its own with an empty name.
  - Must not: show the front matter's lines as Markdown, such as a rule and a heading, or show its source, which
    the block keeps, unshown, in its `data-raw` attribute.
  - Example: "---\nkind: add\nticket: CV-7\n---\n\n# Title" → `#document`'s first child is a `div` whose classes
    include `md-front-matter`, holding a `dl` whose `dt`s are "kind" and "ticket" and whose `dd`s are "add" and
    "CV-7"; its second child is an `h1` whose text is "Title".
  - Example: "---\nclear: 0.3\nowners:\n  spec: \"@a\"\n  product: \"@b\"\n---" → the `dd` after the `dt` "owners"
    has the text "spec: \"@a\"\nproduct: \"@b\"".
  - Example: "---\ntags:\n  - draft\n  - notes\n---" → one `dt`, "tags", whose `dd` has the text "- draft\n-
    notes"; "---\ntitle:   Spaced out  \t\n---" → the `dd` "Spaced out".
  - Example: "---\n# a comment\nurl: https://x\n\nkey:value\n---" → the `dt`s "", "url" and "", with the `dd`s
    "# a comment", "https://x" and "key:value"; "---\n- x\n---" → one `dt`, "", whose `dd` is "- x".
  - Example: "---\nno end" and " ---\na: 1\n---" → `#document` holds no `md-front-matter` element, and its first
    child is an `hr`.
  - Example: after showing "---\nkind: add\n---\n\nWhy", selecting all of `#document` → `getSelection().toString()`
    contains "kind", "add" and "Why".
  - Decided: 2026-12-07. The owner asked (2026-12-07) for front matter, which every CLEAR spec and delta starts
    with, to show as Markdown Studio 2.1 shows it (its MS-1), in place of the rule and heading that 2.0's converter
    made of it. Its text can be selected and copied like the rest of the page (1.3); Markdown Studio stops that only
    because its pane is edited.

- [1.12] WHEN the page's first document, or a document at another path or from another opened folder (1.8), is
  shown, and the page hasn't shown it within the configuration's `loadingDelay` (0.2 seconds unless it is set), THE
  Markdown_View SHALL cover the page, until it has shown and drawn the last document asked for, with an empty pane in the page's background colour that shows a
  spinning progress indicator and "Loading <name>…", `<name>` being the last part of the document's path; and it
  SHALL tell the configuration's `onLoading` that text when it covers the page, and nil when it uncovers it.
  - Must not: show the previous document once the delay has passed, or let it be clicked, scrolled or
    Control-clicked under the cover; cover the page when the shown document is shown again with other text (1.9),
    or when the page shows the document within the delay, counted from when it was asked for.
  - Example: with `loadingDelay` 0, after "# One" at `docs/a.md`, showing `docs/b.md`, `docs/c.md` and `docs/b.md`
    again one after the other, without waiting → the last thing `onLoading` is told is nil, only once the second
    `docs/b.md` has shown.
  - Example: with `loadingDelay` 0, after "# One" at `docs/a.md`, showing "# Next" at `docs/b.md` → `onLoading` is
    told "Loading b.md…", then nil, both before `show` returns.
  - Example: with `loadingDelay` 10 seconds, the same → `onLoading` is told nothing.
  - Example: with `loadingDelay` 0, after "# One" at `docs/a.md`, showing "# One\n\nTwo" at `docs/a.md` → told
    nothing (1.9); the first document a page shows, "# One" at `docs/a.md`, → told "Loading a.md…", then nil.
  - Example: with `loadingDelay` 0, after "# One" at `docs/a.md`, showing "# B" at `docs/b.md` and "# C" at
    `docs/c.md` one after the other, without waiting → told "Loading b.md…", "Loading c.md…", then nil.
  - Example: in the running app, choosing `clear/bin/clear` in CLEARView's own folder after `README.md` shows, after
    a moment, an empty page with a spinner and "Loading clear…", then the script; choosing `README.md` again shows
    it with no empty page in between. (Checked by hand in the running app.)
  - Decided: 2026-12-23 (delta CV-27). The owner found, trying 1.5.5 (16), that `clear/bin/clear` (about 3,800
    lines, coloured as Python) took a while to show, the previous file staying on screen meanwhile. The delay keeps
    quick documents from flashing an empty page on every click.

### Requirement 2: Look

- [2.1] THE Markdown_View SHALL use Markdown Studio 2.0's rendered-pane stylesheet (its layout and its styles for
  headings, lists, quotes, tables, code and links), without its editing, folding and find styles: the system font at
  15 px with a line height of 1.6, in a column at most 880 px wide, centred, with 16 px of padding at the top, 28 px
  at the sides, and 40% of the view's height at the bottom, and at least as tall as the view.
  - Example: computed style of `#document`: `font-size` "15px", `line-height` "24px", `max-width` "880px",
    `padding-top` "16px", `padding-left` "28px", `padding-right` "28px"; its `font-family` starts with
    "-apple-system".
  - Example: in a web view 1600 px wide, `#document`'s bounding box, padding included, is 880 px wide and starts
    360 px from the left.
  - Example: in a web view 500 px tall, showing "text" → `#document`'s `padding-bottom` is "200px" and its height is
    at least 500 px; showing "# Title" → the `h1`'s `font-size` is "30px".

- [2.2] SUPERSEDED by 2.5 on 2026-12-05 (delta CV-5)

- [2.3] WHEN a fenced code block names a language that Markdown Studio's tokenizer knows, THE Markdown_View SHALL
  colour its code with Markdown Studio's syntax colours, as named CSS highlights `syntax-<type>` over ranges of the
  code's text; code blocks without a known language stay uncoloured.
  - Must not: change the code's text.
  - Example: "```swift\nlet x = 1\n```" → the highlight `syntax-keyword` holds a range whose text is "let", and
    `syntax-number` one whose text is "1"; the `pre`'s text is still "let x = 1".
  - Example: "```javascript\nlet x = 1\n```", "```js\nlet x = 1\n```" and "```JavaScript\nlet x = 1\n```" → the
    highlight `syntax-keyword` holds a range whose text is "let".
  - Example: "```\nlet x = 1\n```" or "```nosuchlanguage\nlet x = 1\n```" → no `syntax-` highlight holds a range.
  - Example: showing "```swift\nlet x = 1\n```" and then "plain" → no `syntax-` highlight holds a range.
  - Example: the colours are Markdown Studio's: `syntax-keyword` is `#9B2393` (rgb(155, 35, 147)) with the web
    view's appearance `.aqua` and `#FF7AB2` (rgb(255, 122, 178)) with `.darkAqua`; `syntax-string` is `#C41A16`
    (rgb(196, 26, 22)) and `#FF8170` (rgb(255, 129, 112)).

- [2.4] THE Markdown_View SHALL show the page at the configuration's zoom, as `WKWebView`'s `pageZoom` does, so
  that at zoom z the text, the images and the column's widest width (2.1) are z times their size at 1, and lines
  wrap again to fit; WHEN the configuration's zoom changes, it SHALL apply the new zoom without rendering the
  document again. A zoom that isn't a finite number above 0 shows the page at 1.
  - Must not: magnify the page as an image, or scroll back to the top when the zoom changes.
  - Example: `makePage` with zoom 1.5 → `webView.pageZoom` → 1.5; with zoom 0, -1, `.infinity` or `.nan` → 1.
  - Example: a web view 1600 points wide: at zoom 1, `window.innerWidth` → 1600; at zoom 2 → 800.
  - Example: a page at zoom 1 showing "text"; a property set on `#document`'s first child through JavaScript; the
    page's configuration then set with zoom 2 → `webView.pageZoom` → 2, and `#document`'s first child still has
    the property.
  - Example: through `makeView`, a view made with zoom 1 and then updated with zoom 1.25 → the `pageZoom` of the
    `WKWebView` inside the view → 1.25.
  - Decided: 2026-12-05. The owner asked (2026-12-05) for zoom buttons and pinch to zoom as in Markdown Studio
    (view-options, Requirements 1–3), whose rendered pane zooms this way.

- [2.5] THE Markdown_View SHALL take the appearance of the window it is in, which follows the app's Dark Mode
  setting (view-options, Requirement 4) and, under System Default, the system's, with Markdown Studio's colours:
  in light appearance, text `#1f2328` on `#ffffff` and links `#0969da`; in dark appearance, text `#e6edf3` on
  `#1e1e1e` and links `#4493f8`; and it SHALL change colours as that appearance changes.
  - Example: with the web view's appearance `.aqua`, the computed `color` of `body` → "rgb(31, 35, 40)" and its
    `background-color` → "rgb(255, 255, 255)"; a link's `color` → "rgb(9, 105, 218)".
  - Example: with `.darkAqua` → "rgb(230, 237, 243)" on "rgb(30, 30, 30)"; a link's `color` → "rgb(68, 147, 248)".
  - Example: the web view's own appearance nil, in a window whose appearance is `.darkAqua` → `body`'s `color` →
    "rgb(230, 237, 243)"; the window's appearance then set to `.aqua` → "rgb(31, 35, 40)".
  - Decided: 2026-12-05. The owner asked (2026-12-05) for Dark Mode buttons as in Markdown Studio. 2.2 followed
    the system's appearance only; the page now follows the window, which follows the app's setting.

- [2.6] WHEN a document has front matter (1.11), THE Markdown_View SHALL draw its block as Markdown Studio 2.1's
  rendered pane does: a box with a 1 px border in the border colour (`#d1d9e0`, dark `#3d444d`), 6 px rounded
  corners, and 8 px of padding at the top and bottom and 14 px at the sides; its text at 0.85 of the page's size
  with a line height of 1.5; each field's name in the muted colour (`#59636e`, dark `#9198a1`), in a column as wide
  as the widest name, 16 px before its value, with 2 px between one field and the next; and each value in the code
  font (`ui-monospace`) and the text colour (2.5), keeping its line breaks and spaces and wrapping long lines inside
  the box's padding. A front matter with no fields SHALL show no box.
  - Example: "---\nkind: add\n---\n\nWhy" with the web view's appearance `.aqua` → the computed style of the
    `md-front-matter` element: `border-top-width` "1px", `border-top-color` "rgb(209, 217, 224)",
    `border-top-left-radius` "6px", `padding-top` "8px", `padding-left` "14px", `font-size` "12.75px"; a `dt`'s
    `color` → "rgb(89, 99, 110)"; a `dd`'s `color` → "rgb(31, 35, 40)", its `white-space` "pre-wrap", and its
    `font-family` starts with "ui-monospace"; the `dl`'s `row-gap` "2px" and `column-gap` "16px".
  - Example: the same with `.darkAqua` → the border colour "rgb(61, 68, 77)", a `dt`'s `color` "rgb(145, 152,
    161)" and a `dd`'s "rgb(230, 237, 243)".
  - Example: "---\nkind: add\nemergency: false\n---" → both `dd`s start at the same left edge, 16 px (± 1) right of
    the right edge of the `dt` "emergency", the wider name.
  - Example: "---\nlong: " then 300 "x"s, then "\n---" → the `dd` is more than one line tall, and its right edge is
    at least 15 px (the box's border and padding) left of the box's right edge.
  - Example: "---\n---\n\ntext" → the `md-front-matter` element's computed `display` is "none"; "---\n# a
    comment\n---" (one entry, with an empty name) → it is shown.
  - Decided: 2026-12-07. Markdown Studio's look for front matter (its rendered-editing#1.9), so a file looks the
    same in both apps.

### Requirement 3: Images

- [3.1] WHEN a document shows an image with a relative address, THE Markdown_View SHALL load it from the opened
  folder, resolving the address against the document's own folder, with the opened folder as the top: a path
  can't climb above it.
  - Example: root `/tmp/P` holding `docs/img/a.png`; showing `docs/guide.md` with "![a](img/a.png)" → the image
    loads (`complete` and a natural width above 0).
  - Example: root `/tmp/P` holding `docs/sub dir/a.png`; showing `docs/guide.md` with "![a](sub%20dir/a.png)" or
    "![a](<sub dir/a.png>)" → the image loads.
  - Example: showing `docs/guide.md` with "![a](missing.png)" → the image doesn't load, and the rest of the
    document shows.
  - Example: root `/tmp/P` holding `img/a.png`; showing `docs/guide.md` with "![a](/img/a.png)" → the image loads
    (a path starting with `/` starts at the opened folder, as links do in 4.1).
  - Decided: 2026-12-02. The opened folder acts as a web server's root: `../../img/a.png` from `docs/guide.md`
    loads `/tmp/P/img/a.png`.

- [3.2] WHEN a document shows an image with an `https` address, THE Markdown_View SHALL load it from the web.
  - Must not: load an image over plain `http`.
  - Example: "![b](https://www.apple.com/favicon.ico)" → the image loads, given a network connection.
  - Example: "![b](http://www.apple.com/favicon.ico)" → the image doesn't load, and the rest of the document shows.
  - Decided: 2026-12-02. https only: macOS's App Transport Security refuses plain http by default, and an http
    image would tell anyone on the network what is being read. Gate 1 question: allow http images (it needs an
    App Transport Security exception for web content)?

- [3.3] WHEN a document shows an image given inline as a `data:` address, THE Markdown_View SHALL show it.
  - Example: "![d](data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==)"
    → the image loads, with a natural width of 1.
  - Decided: 2026-12-02. Inline images need no file and no network, and Markdown Studio shows them.

### Requirement 4: Links

- [4.1] THE Markdown_View SHALL work out where a link leads from its address as written and the path of the
  document it is in (`linkTarget(forHref:inDocumentAt:)`), after trimming white space from the address's ends:
  - an address has a scheme when it starts with a letter, then any letters, digits, `+`, `-` or `.`, then `:`;
  - an address whose scheme is `http`, `https` or `mailto`, in any letter case → `.external` with that address as
    `URL(string:)` reads it, or `.ignored` when `URL(string:)` can't read it;
  - a path (an address with no scheme) → `.localFile` with the path of what it names, relative to the opened
    folder: everything from its first `#` or `?` is dropped, then its percent-escapes are decoded, then it is
    split into names at each `/` and its empty, `.` and `..` names applied; a path starting with `/` starts at the
    opened folder, any other starts at the document's folder;
  - anything else → `.ignored`: other schemes, addresses starting `//`, addresses that are empty once the
    fragment and query are dropped (such as `#intro` and `?x=1`), paths with a malformed percent-escape or one
    that doesn't decode to UTF-8 text, paths that climb above the opened folder, and paths that lead to the
    opened folder itself.
  - Example: `("https://example.com/docs", "docs/guide.md")` → `.external(https://example.com/docs)`;
    `"MAILTO:me@example.com"` → `.external(MAILTO:me@example.com)`; `"HTTP://Example.com"` → `.external`.
  - Example: `("../clear/rules.md", "docs/guide.md")` → `.localFile("clear/rules.md")`;
    `("other.md#part", "docs/guide.md")` → `.localFile("docs/other.md")`; `("other.md?raw=1", "docs/guide.md")` →
    `.localFile("docs/other.md")`.
  - Example: `("sub%20dir/x.md", "docs/guide.md")` and `("sub dir/x.md", "docs/guide.md")` →
    `.localFile("docs/sub dir/x.md")`; `("%E2%9C%93.md", "a.md")` → `.localFile("✓.md")`.
  - Example: `("/specs/a.md", "docs/guide.md")` → `.localFile("specs/a.md")`; `("./x.md", "README.md")` →
    `.localFile("x.md")`; `("a/../../b.md", "docs/guide.md")` → `.localFile("b.md")`; `("./", "docs/guide.md")` →
    `.localFile("docs")`; `("  x.md  ", "a.md")` → `.localFile("x.md")`.
  - Example: `("a%2Fb.md", "docs/guide.md")` → `.localFile("docs/a/b.md")`; `("a%23b.md", "a.md")` →
    `.localFile("a#b.md")`; `("./a:b.md", "a.md")` → `.localFile("a:b.md")`; `("notes/v1:2.md", "a.md")` →
    `.localFile("notes/v1:2.md")`.
  - Example: `"https://example.com/a b"` → `.external(https://example.com/a%20b)`; `"https://exa mple.com"` →
    `.ignored`.
  - Example: `("../x.md", "README.md")`, `("..", "docs/guide.md")`, `("#intro", "a.md")`, `("", "a.md")`,
    `("//example.com/x.md", "a.md")`, `("%zz.md", "a.md")`, `("%FF.md", "a.md")`, `("?x=1", "a.md")`,
    `("a:b.md", "a.md")` → `.ignored`.
  - Example: `"ftp://example.com/f"`, `"file:///etc/hosts"`, `"javascript:alert(1)"`, `"JavaScript:alert(1)"`,
    `"tel:123"`, `"data:text/html,hi"`, `"x-apple.systempreferences:"` → `.ignored`.
  - Decided: 2026-12-02. A path starting with `/` starts at the opened folder, as a link in a repository's README
    does on GitHub.

- [4.2] SUPERSEDED by 4.3 on 2026-12-13 (delta CV-18)

- [4.3] WHEN the user clicks a link in a shown document, THE Markdown_View SHALL, once per click: for an address
  that starts with "#" and, after it, names, once percent-decoded, the id of an element inside the document's
  content (4.4), scroll the page so that element is at the top, as far as the page reaches; for any other address,
  act on where it leads (4.1): hand an `.external` address to the configuration's link opener, which opens it in the
  default app; report a `.localFile` path to the configuration's `onOpenLocalFile`; and do nothing for `.ignored`.
  - Must not: navigate the page (web-content-safety#2.1), or scroll to an element that isn't inside the document's
    content, such as the content's own container `#document`.
  - Example: in `docs/guide.md`, clicking `[docs](https://example.com/docs)` → the opener receives
    `https://example.com/docs` once, and `onOpenLocalFile` nothing.
  - Example: in `docs/guide.md`, clicking `[r](../clear/rules.md)` → `onOpenLocalFile` receives `clear/rules.md`
    once, and the opener nothing.
  - Example: "[u](#usage)", 200 paragraphs, "## Usage", then 200 more paragraphs, in a 600-point-high view:
    clicking the link → the page scrolls until the `h2`'s top is at the top of the view, and neither the opener nor
    `onOpenLocalFile` receives anything.
  - Example: "[e](#end)", 200 paragraphs, then "## End", the last thing in the document: clicking the link → the page
    scrolls as far as it reaches, to its end.
  - Example: "[c](#caf%C3%A9)", 200 paragraphs, "## Café", then 200 more paragraphs: clicking the link → the page
    scrolls until the `h2`'s top is at the top of the view.
  - Example: clicking `[i](#intro)` in a document with no element `intro`, or `[d](#document)` → the page doesn't
    scroll, and neither receives anything.
  - Example: with no opener in the configuration, an `.external` address opens with the system (`NSWorkspace`).
  - Decided: 2026-12-13. 4.3 is 4.2 with links within the document, which scroll to their heading as they do on
    GitHub, so that a table of contents works; the owner chose them (2026-12-13) for the CLEAR Command page's table
    (help#5.3).

- [4.4] WHEN it shows a document, THE Markdown_View SHALL give each of its headings (`h1` to `h6`) that has no id
  one, before the document shows (by the time `show` returns), as GitHub does: its text, trimmed of white space at either end, in lower case, less every character that isn't a letter, a
  digit, white space, "-" or "_", with each white space character made "-"; WHEN an earlier heading in the same
  document got the same one, "-1" is added to it, then "-2" for the next, and so on.
  - Must not: change a heading's text, or an id the document gave it.
  - Example: "# The CLEAR Command" → `id` "the-clear-command"; "## check-pr" → "check-pr"; "### worktree auditor"
    → "worktree-auditor"; "## What's new?" → "whats-new"; "## Café" → "café"; "## 1.5.1 — December 2026" →
    "151--december-2026".
  - Example: "## Options", "## Options", "## Options" → "options", "options-1", "options-2".
  - Example: `<h2 id="x">Y</h2>` → its `id` stays "x".
  - Decided: 2026-12-13. GitHub's ids, so that links written for a document on GitHub work here too (4.3). The
    evidence auditor asked (2026-12-13) about an id the document's own HTML gives that an id 4.4 makes repeats:
    as on GitHub, 4.4 counts only the ids it makes, and the first element with an id is the one a link reaches.

### Requirement 5: Reading only

- [5.1] WHEN a document is shown and its page loads files from the opened folder, THE Markdown_View SHALL leave
  every file and folder in it as it was.
  - Must not: create, change, move or delete a file or folder, or change its permissions.
  - Example: root `/tmp/P` holding `docs/guide.md` and `docs/img/a.png`; showing `docs/guide.md` with
    "![a](img/a.png)" until the image loads (3.1) → `/tmp/P` holds the same items, each with the same size,
    contents, modification date and permissions.
  - Decided: 2026-12-05. CLEARView has read-write access to what the user opens (viewer-window#7.6), so that
    Markdown Studio can save a file CLEARView hands it, and the sandbox no longer makes sure CLEARView doesn't
    change a file. Asked for by the owner (2026-12-05).

### Requirement 6: Finding

"Finding" means calling the page's `find(_:)` and `selectMatch(_:)` (`MarkdownFinding`), as the window's find bar
does (viewer-window, Requirement 13). A match is a non-empty range of the searched text (6.2); the current match is
the one the result's `current` names, counting from 0. A word character is a letter or a number, of any script, or
`_`. Examples show a document, then find in it; "3 matches, current 0" describes the result returned.

- [6.1] WHEN the page is asked to find a search whose query isn't empty, THE Markdown_View SHALL find every match in
  the shown document, highlight them (6.9), make current the first match that starts at or after the start of the
  page's selection (the first match when there is no selection, or no match after it), reveal it, and return the
  number of matches and the current one's index. To reveal a match, it SHALL scroll the page, when the match lies
  less than 40 px from the top or bottom of the view or outside it, so that the match's top is a third of the way
  down the view, as far as the page scrolls.
  - Must not: select the match, or scroll when the match already lies 40 px or more inside the view.
  - Example: "cat car cat cot cat", query "cat" → 3 matches, current 0, error nil.
  - Example: the same text, with the page's selection (set through JavaScript) starting at offset 4 of its text
    node → current 1; starting at offset 17 → current 0.
  - Example: query "dog" → 0 matches, current nil, error nil.
  - Example: a web view 600 px tall, showing 200 paragraphs "p1" … "p200", scrolled to the top; query "p150" → 1
    match, current 0, and then the match's `getBoundingClientRect().top` is 200 (± 1).
  - Example: the same, query "p3" (the third paragraph, more than 40 px from the top) → `window.scrollY` stays 0.

- [6.2] THE Markdown_View SHALL search the text of `#document` in document order, with "\n" added before each block
  element (P, DIV, LI, H1–H6, PRE, BLOCKQUOTE, TD, TH, TR, TABLE, UL, OL, HR, BR, DT, DD, FIGCAPTION, SUMMARY)
  unless the text so far is empty or already ends with one, and without the text inside `noscript` and `template`
  elements. Inline formatting doesn't separate text. Text that isn't shown for now, such as the inside of a closed
  `details` element, is searched like the rest: its matches count, and stay hidden until it is shown.
  - Must not: match a literal query that holds no "\n" across two blocks, or fail to match across a formatting
    boundary.
  - Example: "some **bold** text", query "bold text" → 1 match.
  - Example: "end\n\nstart" (two paragraphs), query "end start" → 0 matches; with Regular Expression on, query
    "end\\nstart" → 1 match.
  - Example: "[docs](https://example.com)", query "example" → 0 matches (the address isn't shown).
  - Example: "<div><noscript>secret</noscript>shown</div>", query "secret" → 0 matches; query "shown" → 1.
  - Example: "| a | b |\n|---|---|\n| 1 | 2 |", query "a b" → 0 matches (each cell is a block).
  - Decided: 2026-12-05. Markdown Studio's rendered pane searches its text this way (its find-replace#11.1).

- [6.3] WHILE Regular Expression is off, THE Markdown_View SHALL match the query as written, each character standing
  for itself; WHILE Match Case is off, it SHALL match whatever the letter case, as JavaScript's `i` and `u` flags
  do, and WHILE it is on, only in the same case. It SHALL never find an empty match, and SHALL find matches that
  don't overlap, from the start of the text.
  - Example: "Cat cAT cat", query "cat" → 3 matches; with Match Case on → 1.
  - Example: "a.b axb", query "a.b" → 1 match; "f(x)", query "(x)" → 1; "a$b", query "$" → 1.
  - Example: "ÉCOLE école", query "école" → 2 matches; with Match Case on → 1.
  - Example: "aaaa", query "aa" → 2 matches.
  - Decided: 2026-12-05. The owner chose (2026-12-05) Markdown Studio's search options for the find bar: Match
    Case, Regular Expression, and Contains, Starts With, Whole Word or Ends With.

- [6.4] THE Markdown_View SHALL find, in the mode Starts With, only matches with no word character just before them;
  in Ends With, only matches with none just after them; in Whole Word, only matches with neither; and in Contains,
  matches wherever they are. The mode is part of the search, around the whole query, literal or regular expression,
  as a lookbehind and a lookahead are: where the query's text fails the mode, the search goes on, so a later or
  shorter match can still be found.
  - Example: "cat concat cats _cat", query "cat": Contains → 4 matches; Starts With → 2; Ends With → 3; Whole Word
    → 1.
  - Example: "été2 été", query "été", Whole Word → 1 match.
  - Example: "x-ray", query "x", Whole Word → 1 match.
  - Example: "ab12 ab", query "ab\\d*" with Regular Expression on, Whole Word → 2 matches.
  - Example: "aaa", query "aa": Starts With → 1 match, at offset 0; Ends With → 1 match, at offset 1; Whole Word →
    0 matches.
  - Decided: 2026-12-05. Markdown Studio's find applies the mode this way, and so does the project search
    (project-files#8.3): "aaa" ends with "aa".

- [6.5] WHILE Regular Expression is on, THE Markdown_View SHALL read the query as a JavaScript regular expression
  with the `u` (Unicode) and `m` (multi-line) flags, so that `^` and `$` also match at each "\n" of the searched
  text (6.2); WHEN the query isn't a valid regular expression on its own, it SHALL remove the highlights and return
  no matches, no current match, and the error JavaScript gives, whose text starts "Invalid regular expression".
  - Example: "a1 b22", query "[a-z]\\d+" → 2 matches.
  - Example: two paragraphs, "cat" and "dog cat": query "^cat" → 1 match; query "cat$" → 2.
  - Example: query "(" → 0 matches, current nil, and an error starting "Invalid regular expression"; with Regular
    Expression off, "f(x)", query "(" → 1 match.
  - Example: query ")(" with Ends With → 0 matches, current nil, and an error starting "Invalid regular expression"
    (the mode's brackets don't make it valid).
  - Example: "axxb", query "x*" → 1 match, whose text is "xx".

- [6.6] WHEN asked to make the match at an index current, THE Markdown_View SHALL make it current, move the current
  highlight to it (6.9), reveal it (6.1) and return the result; an index with no match SHALL change nothing and
  return the result as it was.
  - Example: "cat cat cat", query "cat" (3 matches, current 0); `selectMatch(2)` → current 2; then
    `selectMatch(3)` or `selectMatch(-1)` → still current 2.
  - Example: with no search, `selectMatch(0)` → 0 matches, current nil.

- [6.7] WHEN asked to find nil, or a search whose query is empty, THE Markdown_View SHALL end the search: remove the
  highlights and return no matches, no current match and no error (`MarkdownFindResult.none`). WHEN the page's
  script can't be called for a `find` or `selectMatch`, or returns a result that can't be read, THE Markdown_View
  SHALL return `.none` for that call too, and report it (6.11).
  - Example: "cat", query "cat" (1 match), then `find(nil)` → `.none`, and the highlights `find` and
    `find-current` hold no ranges.
  - Example: query "" with Regular Expression on → `.none`.

- [6.8] WHEN a document is shown while a search is active, THE Markdown_View SHALL search the new content for it
  again and tell the configuration's `onFindResult` the result before `show` returns: for the same document (the
  same path, from the same opened folder, 1.9), keeping the current match's index, or the last match when fewer
  remain, and no current match when there was none or none remains; for another document (1.8), with no current
  match. It SHALL not reveal a match.
  - Must not: scroll to a match, or report anything while no search is active, or when the view leaves the page as
    it is (1.7).
  - Example: "cat cat cat" at `a.md`, query "cat", `selectMatch(2)`; then "cat cat" at `a.md` → `onFindResult`
    receives 2 matches, current 1; then "dog" at `a.md` → it receives 0 matches, current nil.
  - Example: "cat cat cat" at `a.md`, query "cat"; then "cat dog cat" at `b.md` → `onFindResult` receives 2
    matches, current nil; `window.scrollY` → 0.
  - Example: through `makeView`, a view showing "cat" at `a.md`, whose page (6.10) is asked to find "cat"; the
    view then updated with "cat" at `a.md` again → `onFindResult` receives nothing more.
  - Example: after `find(nil)`, showing "cat" at `b.md` → `onFindResult` receives nothing more.
  - Decided: 2026-12-05. A tab's find bar keeps its search when the file in the tab changes, or changes on disk
    (viewer-window#13.6); its highlights follow the new text.

- [6.9] WHILE a search has matches, THE Markdown_View SHALL hold every match in the CSS highlight `find` and the
  current match in the CSS highlight `find-current`, both drawn above the syntax colours (2.3): `find` as
  rgba(255, 200, 0, 0.35), and `find-current` as #FFC800 with the text in #1F2328, in either appearance. A match's
  range runs from where its first character is to where its last ends; a "\n" added before a block (6.2) lies
  between the end of the text before it and the start of the text after it, or the end of `#document` when no text
  follows.
  - Must not: change the document's text or markup to draw the highlights, or hold more than one range in
    `find-current`.
  - Example: "cat cat cat", query "cat" → `CSS.highlights.get('find')` holds 3 ranges, each with the text "cat";
    `find-current` holds 1, the first; after `selectMatch(1)`, it holds the second.
  - Example: two paragraphs, "a" and "b", Regular Expression on, query "\\n" → 1 match, whose range starts at the
    end of the text "a" and ends at the start of the text "b"; "a" then a rule (`---`), query "a\\n" → 1 match,
    whose range ends at the end of `#document`.
  - Example: `#document`'s `innerHTML` is the same before and after a find.
  - Example: in the running app, the matches show pale yellow and the current one strong yellow, in light and dark
    appearance. (Checked by hand in the running app.)
  - Decided: 2026-12-05. The colours are Markdown Studio's (its find-replace#10.1).

- [6.10] WHEN a page it makes, through `makeView` or `makePage`, has loaded and shown its first document, THE
  Markdown_View SHALL hand the page to the configuration's `onFinderReady`, once for each page.
  - Example: `makeView` with "cat" and an `onFinderReady` that keeps what it's given, shown in a window → it
    receives one page; that page's `find` for "cat" → 1 match.
  - Example: the same view, then updated with another document → `onFinderReady` isn't called again.
  - Example: `makePage` with an `onFinderReady` that keeps what it's given; `show` "cat", then `show` "dog" → it
    receives that page, once.

- [6.11] THE Markdown_View SHALL run the page's `show`, `find` and `selectMatch` calls one at a time, in the order
  they are made, and SHALL tell the configuration's `onFindResult` each find result it comes to, in that order,
  before the call that led to it returns: the result of each `find` and each `selectMatch`, and of each search it
  runs again (6.8).
  - Example: "cat car", `find` "ca" and then, before it returns, `find` "cat" → `onFindResult` receives 2 matches,
    then 1 match; the first `find` returns 2 matches and the second 1.
  - Example: "cat cat", `find` "cat" → `onFindResult` receives 2 matches, current 0, before `find` returns;
    `selectMatch(1)` → it receives 2 matches, current 1.
  - Example: `find(nil)` → it receives `.none`.
  - Decided: 2026-12-05. The window's find bar shows the result the page reported last (viewer-window#13.7), which
    is the page's state whichever call or change of document led to it.

- [6.12] WHILE a search has matches, THE Markdown_View SHALL paint the colours of 6.9 behind every match in the text
  `#document` shows, whatever elements hold it, so also where the text lies directly in an element that holds a
  block too, such as a list item's text above its nested list.
  - Must not: change the document's text, or where a document of Markdown without HTML shows it, to do so; a find
    still leaves the markup as it was (6.9).
  - Example: "- [1.6] cat\n  - dog", query "[1.6]" → in a picture of the page, the pixels behind "[1.6]" are
    #FFC800; after `find(nil)`, none are.
  - Example: "- cat\n  - cat", query "cat" → the pixels behind the first "cat" are #FFC800, and those behind the
    second are rgba(255, 200, 0, 0.35) over the page's background.
  - Example: "1. cat\n   - a", "- **b** cat\n  - a", "- cat\n  > a", "- [ ] cat\n  - a" and
    "<div>cat<div>a</div></div>", query "cat" → the pixels behind "cat" are #FFC800 in each.
  - Example: "- cat\n  - dog" → the text of `#document` is the same as the converter's HTML gives.
  - Decided: 2026-12-16. WebKit (macOS 27.0.1) paints no CSS highlight on such text, though `CSS.highlights` holds
    its range, so 6.9 alone passed while the running app showed "1 of 1" and no yellow.

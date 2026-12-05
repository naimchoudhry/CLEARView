---
clear: 1.3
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
read-only. What document content and links may do is limited by the web-content-safety policy.

The view is the app's own page in a `WKWebView` (`MarkdownPageHosting`, made by `MarkdownViewEntryPoint.makePage`).
Markdown is converted by Markdown Studio 2.0's converter (`markdown.js`) and code is tokenized by its `syntax.js`,
both copied unmodified (delta CV-1). Examples give a document's text as a JSON-style string and describe what the
page's content element, `#document`, then holds. A document's path is relative to the opened folder (the
configuration's `root`); `/tmp/P` stands for a temporary folder.

Subjects: THE Markdown_View (the page and the view that hosts it).

### Requirement 1: Rendering

- [1.1] WHEN a document is shown, THE Markdown_View SHALL convert its text with Markdown Studio 2.0's converter and
  show the result as the content of the page's `#document` element.
  - Example: "# Title\n\nSome *text*." → `#document` holds an `h1` whose text is "Title", then a `p` holding
    "Some ", an `em` with "text", and ".".
  - Example: "| a | b |\n|---|---|\n| 1 | 2 |" → a `table` whose header cells are "a" and "b", with one row of
    cells "1" and "2".
  - Example: "```swift\nlet x = 1\n```" → a `pre` whose text is "let x = 1".
  - Decided: 2026-12-02. The converter is Markdown Studio's, so documents look as they do there.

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

- [2.2] THE Markdown_View SHALL follow the system appearance, with Markdown Studio's colours: in light appearance,
  text `#1f2328` on `#ffffff` and links `#0969da`; in dark appearance, text `#e6edf3` on `#1e1e1e` and links
  `#4493f8`.
  - Example: with the web view's appearance `.aqua`, the computed `color` of `body` → "rgb(31, 35, 40)" and its
    `background-color` → "rgb(255, 255, 255)"; a link's `color` → "rgb(9, 105, 218)".
  - Example: with `.darkAqua` → "rgb(230, 237, 243)" on "rgb(30, 30, 30)"; a link's `color` → "rgb(68, 147, 248)".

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

- [4.2] WHEN the user clicks a link in a shown document, THE Markdown_View SHALL act on where it leads (4.1), once
  per click: hand an `.external` address to the configuration's link opener, which opens it in the default app;
  report a `.localFile` path to the configuration's `onOpenLocalFile`; and do nothing for `.ignored`.
  - Must not: navigate the page (web-content-safety#2.1).
  - Example: in `docs/guide.md`, clicking `[docs](https://example.com/docs)` → the opener receives
    `https://example.com/docs` once, and `onOpenLocalFile` nothing.
  - Example: in `docs/guide.md`, clicking `[r](../clear/rules.md)` → `onOpenLocalFile` receives `clear/rules.md`
    once, and the opener nothing.
  - Example: clicking `[i](#intro)` → neither receives anything.
  - Example: with no opener in the configuration, an `.external` address opens with the system (`NSWorkspace`).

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

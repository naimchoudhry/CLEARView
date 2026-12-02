---
clear: 1.3
spec: web-content-safety
tier: 2
owners:
  spec: "@naimchoudhry"
  product: "@naimchoudhry"
units: [markdown-view]
evidence: tests/audit/web-content-safety/
run: "cd units && swift test --filter 'MarkdownViewAudit'"
setup: none
time_limit: 60
---

# Web content safety (policy)

What document content may do inside CLEARView. The Markdown view is a `WKWebView` showing the app's own page, with
each document's Markdown converted to HTML inside it (markdown-view). Documents can hold raw HTML and links written
by anyone, so this policy keeps them from running scripts, from taking the view somewhere else, from opening
windows or other apps, and from reading files outside the folder the user opened.

Examples show documents in a page made by `MarkdownViewEntryPoint.makePage` and inspect it with JavaScript run by
the test. `cvRan` stands for a global a script in a document would set if it ran. `/tmp/P` stands for a temporary
folder used as the configuration's `root`.

Subjects: THE Markdown_View.

### Requirement 1: Scripts and active content

- [1.1] THE Markdown_View SHALL run only the app's own scripts in its page: document content SHALL reach the page
  only as HTML from the converter, and never run as script.
  - Must not: run a script written in a document: a `<script>` element, an `on…`, `srcdoc` or `formaction`
    attribute, or a `javascript:`, `vbscript:` or `data:text/html` address in any attribute, even with tabs or line
    breaks inside its scheme.
  - Must not: remove an attribute that only mentions a scheme's name, such as `data-lang="javascript"` or
    `alt="JavaScript logo"`.
  - Example: showing "<script>window.cvRan = 1</script>" → `typeof window.cvRan` is "undefined", and `#document`
    holds no `script` element.
  - Example: showing "<img src=\"missing.png\" onerror=\"window.cvRan = 1\">" → after the image fails, `window.cvRan`
    is undefined, and the `img` has no `onerror` attribute.
  - Example: showing "[x](javascript:window.cvRan=1)" and clicking the link → `window.cvRan` is undefined, and
    nothing reaches the opener or `onOpenLocalFile`.
  - Example: showing "<div><a href=\"javascript:window.cvRan=1\">x</a></div>" and clicking the link → the same.
  - Example: showing "<div><a href=\"java&#9;script:window.cvRan=1\">x</a></div>" → the `a` has no `href`; and
    "<div><img alt=\"JavaScript logo\" src=\"a.png\"></div>" → the `img` keeps its `alt`.

- [1.2] THE Markdown_View SHALL not show or load `iframe`, `frame`, `frameset`, `object`, `embed`, `applet`,
  `portal`, `form`, `style`, `link`, `meta` or `base` elements written in a document.
  - Must not: start loading one, even for a moment, before it is removed.
  - Example: "<iframe src=\"https://example.com\"></iframe>" → `#document` holds no `iframe`.
  - Example: "<style>body { display: none }</style>\n\ntext" → `#document` holds no `style` element, and `body` is
    displayed.
  - Example: "<form action=\"https://example.com\"><input name=\"q\"></form>" → `#document` holds no `form`.
  - Example: "<div><object data=\"clearview://project/probe.png\"></object><embed src=\"clearview://project/probe.png\">
    </div>" → `#document` holds neither, and the page never asks for `probe.png`.

### Requirement 2: Navigation and windows

- [2.1] THE Markdown_View SHALL allow one navigation only, the loading of its own page (`clearview://project/`),
  and SHALL cancel every other navigation, however it starts: a link, a form, a script, a context-menu command or a
  reload (`navigationDecision(for:pageHasLoaded:)`).
  - Must not: leave its page.
  - Example: `(clearview://project/, pageHasLoaded: false)` → `.allow`; `(clearview://project/, pageHasLoaded: true)`
    → `.cancel`; `(https://example.com/, pageHasLoaded: false)` → `.cancel`; `(clearview://project/docs/a.md,
    pageHasLoaded: true)` → `.cancel`.
  - Example: after showing "[x](https://example.com)" and clicking the link, `location.href` is still
    "clearview://project/".

- [2.2] THE Markdown_View SHALL never open a window or tab for web content.
  - Must not: create a web view, window or panel, for a link with `target="_blank"`, a context-menu "Open Link in
    New Window", or anything else.
  - Example: showing "<div><a href=\"https://example.com/\" target=\"_blank\">x</a></div>" and clicking the link →
    the app has no new window, and the opener receives `https://example.com/` once (markdown-view#4.2).

- [2.3] THE Markdown_View SHALL open addresses only by handing them to its link opener (markdown-view#4.2: the
  configuration's opener, or the system when the configuration has none), and SHALL hand it only `http`, `https`
  and `mailto` addresses.
  - Must not: hand a `file:`, `javascript:`, `data:`, `ftp:`, `tel:` or app-scheme address to the opener or to the
    system.
  - Example: clicking `[f](file:///etc/hosts)`, `[t](tel:123)`, `[a](x-apple.systempreferences:)`,
    `[d](data:text/html,hi)` or `[g](ftp://example.com/f)` → the opener receives nothing.

- [2.4] THE Markdown_View's context menu SHALL offer no command that opens, downloads or reloads anything: no Open
  Link, Open Link in New Window, Download Linked File, Open Image in New Window, Download Image, Open Frame in New
  Window, Open Media in New Window, Download Media, Reload, Back or Forward.
  - Example: right-clicking a link offers Copy Link but none of these. (Checked by hand in the running app.)
  - Decided: 2026-12-02. 2.1 and 2.2 already cancel what these commands would do; not offering them keeps the menu
    honest.

### Requirement 3: Local files

- [3.1] THE Markdown_View SHALL answer the page's requests for `clearview://project/<path>` only with regular files
  inside the opened folder, comparing real paths so that a symbolic link inside the folder can't reach outside it,
  and SHALL answer every other request as not found (`fileResponse(for:root:)`).
  - Must not: serve a file outside the opened folder, serve a folder, or serve anything when no folder is open.
  - Example: root `/tmp/P` holding `img/a.png` → `fileResponse(for: clearview://project/img/a.png, root: /tmp/P)` →
    `.file` with that file's bytes and MIME type "image/png".
  - Example: `clearview://project/missing.png` → `.notFound`; `clearview://project/img/` → `.notFound` (a folder).
  - Example: `/tmp/P/link.png → /tmp/Q/secret.png` → `clearview://project/link.png` → `.notFound`; and
    `/tmp/P/inner.png → /tmp/P/img/a.png` → `clearview://project/inner.png` → `.file` with `a.png`'s bytes.
  - Example: `clearview://project/%2E%2E/Q/secret.png` → `.notFound`.
  - Example: `clearview://other/img/a.png` → `.notFound`; any request with root `nil` → `.notFound`.

- [3.2] THE Markdown_View SHALL give a served file the MIME type macOS gives its extension (`UTType`), in any
  letter case, and "application/octet-stream" when it has no extension or macOS knows no MIME type for it.
  - Example: `a.png` → "image/png"; `a.jpg` → "image/jpeg"; `a.svg` → "image/svg+xml"; `notes` →
    "application/octet-stream".
  - Example: `B.PNG` → "image/png"; `a.gif` → "image/gif"; `a.webp` → "image/webp"; `a.xyz123` →
    "application/octet-stream".

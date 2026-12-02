# Environment facts

Facts about the platform and toolchain that every role needs, the auditor included. Facts only, never a reading
of a clause. A person changes this file through a process delta. Each fact says how it was established.

## Toolchain (2026-12-02)

- macOS 27.0.1 (26A434) on Apple silicon, Xcode 27.2 (27B52), Apple Swift 6.4.2, Python 3.9.6.
- The units package (`units/Package.swift`) builds with default actor isolation `MainActor` and the upcoming
  features `NonisolatedNonsendingByDefault` and `InferIsolatedConformances`. Swift Testing `@Test` functions in
  the audit targets are therefore main-actor isolated unless marked otherwise.
- Run the evidence with `cd units && swift test --filter '<Module>Audit'`, or through `clear/bin/clear evidence`.
  `swift test` is not sandboxed. The app itself is sandboxed; the tests are not.
- Swift Testing's `.timeLimit(_:)` trait takes whole minutes (`.minutes(1)` is the smallest).

## WebKit in tests (observed 2026-12-02 with a probe program)

- A `WKWebView` works offscreen, without a window, in a process run from a logged-in desktop session. Navigation
  delegate callbacks (`didFinish`) arrive; `evaluateJavaScript` and `callAsyncJavaScript` work.
- `loadHTMLString(_:baseURL:)` with a custom-scheme base URL such as `clearview://project/` loads the page; the
  first navigation the delegate sees has navigation type `.other` (raw value -1) and that base URL.
- A `WKURLSchemeHandler` registered on the configuration for a scheme receives requests for relative resources
  that the page resolves against a `<base href="clearview://project/docs/">` element: `<img src="img/a.png">`
  requested `clearview://project/docs/img/a.png`.
- Setting `webView.appearance = NSAppearance(named: .darkAqua)` on an offscreen web view switches the page's
  `prefers-color-scheme` to dark within about 300 ms; `.aqua` switches it back. Poll rather than assume.
- `element.click()` run through `evaluateJavaScript` dispatches a click event that page listeners receive (with
  `isTrusted` false). A listener's `preventDefault()` stops the link's navigation. A message posted with
  `window.webkit.messageHandlers.<name>.postMessage(…)` reaches the Swift handler asynchronously, on the main
  actor, after `evaluateJavaScript` returns: wait for it by polling with a time-out.
- `a.getAttribute('href')` is the address as written; `a.href` is resolved against the `<base>`, and a path that
  climbs above the host's root stops at it (`../x.md` from `clearview://project/docs/` gave
  `clearview://project/x.md`; `../../x.md` would too).
- The CSS Custom Highlight API is available: `CSS.highlights` is a map from names to `Highlight` objects, each a
  set-like collection of `Range`s (`[...CSS.highlights.get('name')].map(r => r.toString())`).

## File system (observed 2026-12-02)

- `FileManager.default.temporaryDirectory` is under `/var/folders/…`, and `/var` is a symbolic link to
  `/private/var`. Two URLs for the same folder can differ only in that prefix; compare paths only after choosing
  one form.
- `URLResourceValues.isPackage` is true for a folder named `*.app`, `*.bundle`, `*.xcodeproj` or `*.rtfd`, even
  an empty one, and false for `*.xcassets`, `*.docc` and plain folders.
- `FileManager.createSymbolicLink(at:withDestinationURL:)` makes a link; `URLResourceValues.isSymbolicLink` is
  true for the link itself, and `isDirectory`/`isRegularFile` describe the link, not its target.
- A folder whose permissions are `000` can't be listed by its owner. Restore its permissions before deleting it.
- `"a".localizedStandardCompare("b")` (Finder's order) sorted `["REV-10.md", "REV-2.md", "b.md", "A.md", "a.md",
  "Zeta", "alpha"]` as `["a.md", "A.md", "alpha", "b.md", "REV-2.md", "REV-10.md", "Zeta"]`.

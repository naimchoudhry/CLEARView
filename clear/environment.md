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

## File system (observed 2026-12-08 with a probe program)

- `FileManager.default.enumerator(at:includingPropertiesForKeys:)`, given a folder's URL under `/var/folders/…`,
  gave URLs under `/private/var/folders/…`: their `path` doesn't start with the folder's own `path`. It did the same
  when given the folder's URL after `resolvingSymlinksInPath()` or as `realpath(3)` gives it.
- For that folder, `resolvingSymlinksInPath()` and `standardizedFileURL` both gave the path under `/var/folders/…`
  (unchanged); `realpath(3)` gave it under `/private/var/folders/…`. `FileManager.default.subpaths(atPath:)` gave
  paths relative to the folder (`a`, `a/f.txt`).
- `Data.write(to:)` stored a file name holding `é` (U+00E9) decomposed, as `e` then U+0301 (the bytes `65 CC 81`),
  and `FileManager` listed it so. Python's `open()` stored the same name as given (`C3 A9`). `clear/bin/clear`
  reads names as they are stored.

## File system (observed 2026-12-08 in a scratch folder)

- The volume is APFS and ignores case in file names: writing `z.swift` into a folder that holds `Z.swift` wrote to
  `Z.swift`, and the folder listed that one file. Two files in one folder can't have names that differ only in case.

## git (observed 2026-12-08 in a scratch repository)

- git 2.54.0 (Apple Git-157) is at `/usr/bin/git`. `swift test` isn't sandboxed, so a test may run it to make a
  repository in a temporary folder.
- `git gc --aggressive` moved every branch into `packed-refs`, leaving `refs/heads/` empty, and every object into
  one pack, with a version 2 `.idx` beside it. Of two 2.8 KB JSON files that differed in one value, one was stored
  as a delta against the other's offset (pack type 6, OFS_DELTA); two 16-byte files weren't stored as deltas.
  `git verify-pack -v <idx>` lists a delta with two more columns than other objects: its depth and its base.
- `git -c repack.useDeltaBaseOffset=false repack -adf` stored the same delta against its base's object name (pack
  type 7, REF_DELTA).
- `git init --object-format=sha256` writes `objectformat = sha256` in the repository's `config`.
- git makes each loose object file read-only (`-r--r--r--`): writing one fails with a permission error until its
  permissions are changed.
- `git worktree add ../wt main` writes `../wt/.git` as a file reading `gitdir: <absolute path>/.git/worktrees/wt`;
  that folder's `commondir` reads `../..`.

## Process limits (observed 2026-12-08 with a probe program)

- `getrlimit(RLIMIT_NPROC)` gives a soft limit of 10666 (`kern.maxprocperuid`) and a hard limit of 16000
  (`kern.maxproc`). With the soft limit set to 1, `posix_spawn` and `Process.run` fail with `EAGAIN` (35), and
  threads still start.
- Any `setrlimit(RLIMIT_NPROC)` also clamps the hard limit to `kern.maxprocperuid`: after lowering, the hard limit
  reads 10666, and setting the limits read before (10666 and 16000) back fails with `EPERM`, leaving the soft limit
  at 1 for the rest of the process. Setting the old soft limit with the hard limit read after lowering works, and
  programs start again.

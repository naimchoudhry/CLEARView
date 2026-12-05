# Findings: CV-4 · 2026-12-05
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: `CHANGE.diff` against the commit in `CHANGE-base.txt` and the new files `units/markdown-view/tests/audit/fixtures/FolderSnapshot.swift`
and `units/markdown-view/tests/audit/markdown-view/ReadingOnlyTests.swift`, for markdown-view#5.1 only (the project-files half is in
`specs/project-files/findings/CV-4.md`). CV-3 and the `clear/dependencies.yaml` change were not reviewed. Because 5.1 is about everything the
unit does to the user's files, I read all of `units/markdown-view/src/` (5 Swift files, `page.html`, `view.js`), the contract, the vendor
package's Swift file, the `app/` files and the `units/viewer-window/src/` files that call the unit, and searched `units/*/src`, `app/`,
`vendor/`, `install.sh` and `Support/` for write APIs (write, createFile/Directory, removeItem, moveItem, copyItem, trashItem,
setAttributes, chmod, xattr, bookmarks, temporary directories, caches, UserDefaults, FileHandle, Process, downloads, web storage, fetch).

The diff changes no behaviour: in `units/markdown-view/src/` it adds one `// clear-implements: markdown-view#5.1` line to
`MarkdownFileServer.swift`. Radius matches the delta (markdown-view spec, evidence and tag).

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/markdown-view/src/MarkdownFileServer.swift` (tag at :1) | Answers a `clearview://project/...` request: resolves the path with `realpath` (read only), checks it is a regular file inside the real root with `resourceValues`, reads it with `Data(contentsOf:)`, returns bytes and a MIME type. No other file-system call. | markdown-view#5.1 (with web-content-safety#3.1, #3.2) |
| `units/markdown-view/src/MarkdownPage.swift:145-147, 186-197` | The scheme handler passes the request to the file server and gives WebKit the bytes; on failure it fails the task. Writes nothing. | markdown-view#3.1 (loading files), web-content-safety#3.1 |
| `units/markdown-view/src/MarkdownPage.swift:130-143` | A clicked link: external goes to the configured opener or `NSWorkspace.open` (a web or mail address); a local link goes to `onOpenLocalFile`, reporting a path only. | markdown-view#4.2 |
| `units/markdown-view/src/MarkdownPage.swift:226-231` | Reads the unit's own `page.html` and `view.js` from the bundle. Not the user's files. | markdown-view#1.1 and others |
| `units/markdown-view/src/MarkdownLinkTargets.swift`, `MarkdownViewUnit.swift`, `MarkdownPageView.swift` | String work and view plumbing; no file access. | markdown-view#4.1 and others |
| `units/markdown-view/src/Resources/page.html`, `view.js` | `<base>` and a Content-Security-Policy; the script posts link clicks to Swift. No `fetch`, storage, download, form or file API. | markdown-view#1.x, web-content-safety#1.x, #2.x |
| `units/markdown-view/tests/audit/fixtures/FolderSnapshot.swift` (new) | Test instrument: records kind, size, contents, modification date and permissions of everything under a folder (not the folder itself), link targets as text; diffs two records; `TempFolder.stamp` sets old dates and modes. | evidence for 5.1 |
| `units/markdown-view/tests/audit/markdown-view/ReadingOnlyTests.swift` (new) | Example 5.1 as written, then missing files, paths above the folder, a directory as an image, a root-relative image and three clicked links, comparing the folder before and after. | evidence for 5.1 |

Write sweep of `units/markdown-view/src/`: no call that creates, changes, moves or deletes a file or folder, or changes permissions. The
unit's only reads of the opened folder are in `MarkdownFileServer`. The page's `WKWebView` uses a default website data store, so WebKit may
keep its own caches (for example of https images) in the app's container; that is not in the opened folder, and `clearview:` responses come
from the scheme handler, not a cache file. In the callers: `app/` hands the view a root and a callback; `units/viewer-window/src/MarkdownStudioEditor.swift:21`
hands a file to Markdown Studio with `NSWorkspace.open` (Markdown Studio's write, under viewer-window#8.2); `ViewerModel.swift:252` only
starts security-scoped access. `vendor/MarkdownStudioScripts/MarkdownStudioScripts.swift` reads two bundled scripts.

## Flags
- FLAG (evidence weaker than clause) `units/markdown-view/tests/audit/fixtures/FolderSnapshot.swift:20-42` and
  `units/markdown-view/tests/audit/markdown-view/ReadingOnlyTests.swift:34,41,69`: `FolderSnapshot(of: root)` records the items under the
  opened folder but not the folder itself, so a change to `/tmp/P`'s own permissions or modification date (a `chmod` or `touch` of the
  opened folder, with nothing created or removed inside) would still pass. The clause says every file and folder in the opened folder, and
  the test even stamps `P` with mode 0o755 (`ReadingOnlyTests.swift:24`), which suggests it should be compared. The project-files snapshot
  records its root as ".". Suggest: record the root in the snapshot (as "."). This does not mean the code does it; I found no such call.

No other flags: the tag is alone on its line, cites a clause `MarkdownFileServer.swift` implements, and the file's other tags are
unchanged and live; no tag or test cites a retired or superseded clause; no file outside the unit changed apart from specs and evidence.
No behaviour without a clause was found in the unit.

## Open
- `MarkdownPage.swift` (the scheme handler, :186-197, and `response(for:)`, :145) is the route by which the page reaches the file server,
  but carries no 5.1 tag, only the file server does, as the delta asks. Say if the route should be tagged too; I take the read itself to
  be the behaviour 5.1 constrains.
- The two tests need a display (`clear-needs: display`) and are skipped when `CLEAR_PROVIDES` lacks it, so the evidence is absent in such a
  run, as for the unit's other web view tests.
- The tree has no symbolic link, unreadable file or `.markdown` file. The code only reads (`realpath`, `resourceValues`, `Data(contentsOf:)`),
  so the cases add nothing a write would show beyond what the test covers; I don't count it as weaker evidence.
- The test checks `outside.txt` by contents only and the parent folder by listing. That goes beyond the clause (which is about the opened
  folder), so I treat it as extra.
- The snapshot leaves out access dates and extended attributes; macOS can change them whoever reads (delta, open question). Nothing was
  checked about them.
- A change undone before the last snapshot (a temporary file made and removed) can't be seen by this evidence; the code read above makes none.

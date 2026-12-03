# Findings: CV-2 · 2026-12-03
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: `CHANGE.diff` against `4477459` for `units/markdown-view/` (`src/MarkdownPage.swift`,
`src/MarkdownPageView.swift`, `src/Resources/view.js`, and the audit tests, including the new
`tests/audit/markdown-view/ScrollTests.swift`), the delta `specs/markdown-view/deltas/CV-2-supersede.md` (1.4
superseded by 1.8, adds 1.8 and 1.9) and the web-content-safety policy
(`specs/policies/web-content-safety/requirements.md`, clauses 1.1 to 3.2). The contract
(`units/markdown-view/contract/`) is unchanged and so is the sandbox stub. The delta's radius is the page's Swift
side and `view.js`; every changed implementation file is inside it.

Tombstones: nothing cites 1.4 any more. The 1.4 tags are gone from `MarkdownPage.swift`, `MarkdownPageView.swift`
and `view.js`, the old 1.4 test is deleted from `RenderingTests.swift`, and `ReadOnlyTests.swift` now says 1.8.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/markdown-view/src/MarkdownPage.swift:33-37` | The page remembers the path and the opened folder (`configuration.root`) of the last document shown, and whether any was shown | markdown-view#1.8, #1.9 |
| `units/markdown-view/src/MarkdownPage.swift:88-100` | Each render works out `keepsPlace`: true only when a document was shown before, at the same relative path, from the same root; it is passed to the page as a script argument | markdown-view#1.8 (false: another path or root), #1.9 (true) |
| `units/markdown-view/src/MarkdownPage.swift:97-100` | The document text, base address and the Boolean go to the page through `callAsyncJavaScript` arguments, not interpolated into script source | web-content-safety#1.1 (document content reaches the page only as data) |
| `units/markdown-view/src/Resources/view.js:37-38, 62` | `show(markdown, base, keepPlace)` reads `window.scrollY` before replacing the content when `keepPlace`, and scrolls there afterwards, else to 0; the browser clamps to what the new content reaches | markdown-view#1.9 (and #1.8 for the 0 case) |
| `units/markdown-view/src/Resources/view.js` (rest, unchanged) | Content replacement, sanitising and read-only steps run before the scroll, as before | markdown-view#1.1, #1.2, #1.3, #1.5, #1.6, web-content-safety#1.1, #1.2 |
| `units/markdown-view/src/MarkdownPage.swift:68-72` (unchanged) | The same document again (equal text and path) leaves the page alone, so a SwiftUI update never moves the reader | markdown-view#1.7 |
| `units/markdown-view/src/MarkdownPageView.swift:1-3` | Header tags changed from 1.4 to 1.8 and 1.9; the file's code is unchanged and only passes the document to the page | see flag 1 |
| `units/markdown-view/tests/audit/markdown-view/ScrollTests.swift` (new) | 1.8: another path, another root; 1.9: added paragraph, cut short to the page's reach, three saves in a row | evidence |
| `units/markdown-view/tests/audit/markdown-view/ReadOnlyTests.swift:113-122`, `RenderingTests.swift:136` | Control step uses another path (`docs/b.md`) so it stays a 1.8 case; the 1.4 test is removed | evidence |

## Flags
1. FLAG (untagged) `units/markdown-view/src/MarkdownPageView.swift:2-3`: the header cites 1.8 and 1.9, but the file does
   not decide anything about scrolling; it hands the document and configuration to `MarkdownPage`, where 1.8 and
   1.9 live (the old 1.4 tag had the same shape). The tags also make "which file implements 1.9" point at a file
   with no relevant code. Suggest: keep only `markdown-view#1.1` (and 1.7 if the `showIfChanged` call is counted) here,
   or confirm that a tag may mark a file that carries a clause's input to the code that implements it.
2. FLAG (evidence weaker than clause) `units/markdown-view/tests/audit/markdown-view/ScrollTests.swift:37-116`: 1.8 and
   1.9 are checked on `MarkdownPageHosting` (the page), not through `makeView`. A change that kept the page right but
   made the SwiftUI side throw the place away would pass: for example giving the web view a new identity per
   update (an `.id(...)`), or re-creating the page. This is raised by the evidence auditor and covered only by the
   hand check for viewer-window#5.8, which the hand-checks file says "was not tried in the app". Until a person
   records that check, 1.9 is verified only on the page. Suggest: a test that updates a hosted `makeView` with a
   new document at the same path and reads `window.scrollY`; or leave to the hand check.
3. FLAG (evidence weaker than clause) `units/markdown-view/tests/audit/markdown-view/ScrollTests.swift:56-70`
   (1.8, another root): the test sets `rig.page.configuration.root` directly and then shows the same path with
   different text. Through the SwiftUI view the page is told its configuration in `updateNSView`
   (`context.coordinator.configuration = configuration`) before `showIfChanged`, so the order matches, but if the
   document is *equal* (same path, same text, other root) `showIfChanged` doesn't render at all (1.7), so the page
   would keep old images and the old place. 1.8's example uses different text, so the evidence doesn't reach that
   case. See Open.
No behaviour without a clause was found in the markdown-view change. The policy clauses are untouched: the new
argument is a Boolean, no navigation, window, request or script path was added.

## Open
- 1.9 / viewer-window#5.8: a shown file that becomes unreadable (deleted, then written again) turns the detail
  pane into a message and back. `ViewerDetailPane.content` switches between `documentView(...)` and a message view,
  so the web view and its page are torn down and rebuilt, and the reader lands at the top. 1.9 speaks only of "the
  shown document shown again with other text", and 5.8's example ("back") is model-level, so nothing is broken
  against the clauses; but an editor that saves by delete-then-create, seen by the 0.5 s poll between the two steps,
  would reset the place. Is that acceptable, or should 1.9 or 5.8 say so?
- 1.8 / 1.7: the same path and the same text from another opened folder compares as an equal document, so
  `showIfChanged` doesn't re-render (the page keeps the old folder's images and scroll). 1.8's examples change the
  text. Is "another opened folder, same file path and text" meant to reset to the top (as 1.8's wording suggests)?
- 1.9 keeps the scroll offset, as the delta says; an edit above the reader's place moves the content they were
  reading. Decided at Gate 1, noted so that it is not read as a defect.

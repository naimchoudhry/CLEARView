# Findings: CV-5 · 2026-12-05
Auditor: Sonnet 5.5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: markdown-view (delta CV-5-supersede: 2.2 superseded, 2.4, 2.5, 6.1–6.11 added) and the web-content-safety policy
it must keep to. Read: `CHANGE.diff` for the markdown-view files, the four implementation files and the contract in
full, the audit tests under `tests/audit/` that CV-5 adds or changes.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `src/MarkdownPage.swift:38-40,77,165-171` | Applies `configuration.zoom` as `webView.pageZoom` at make and whenever the configuration is set; a zoom that isn't finite and above 0 gives 1; no re-render, no scroll | markdown-view#2.4 |
| `src/MarkdownPage.swift:104-118` | `find` and `selectMatch` call the page script's `find` / `selectMatch` with the search passed as an argument (not built into script text), and return the decoded result | markdown-view#6.1, #6.6, #6.7 |
| `src/MarkdownPage.swift:54,98-129` | One chain (`inOrder`) runs `show`, `find` and `selectMatch` one at a time in the order made | markdown-view#6.11 |
| `src/MarkdownPage.swift:132-135,189-191` | Tells `onFindResult` each find and selectMatch result, and the re-search result after `show`, before the call returns; nothing when the script returns null (no search active) | markdown-view#6.11, #6.8 |
| `src/MarkdownPage.swift:178,184-188` | Passes `keepPlace` (same path, same root) to the script so a re-search keeps or drops the current match | markdown-view#6.8 |
| `src/MarkdownPage.swift:192-196` | Hands the page to `onFinderReady` once, after the first `show` | markdown-view#6.10 |
| `src/MarkdownPage.swift:141` | When the script call fails or its result can't be read, returns and reports `.none` | none (see Flags) |
| `src/MarkdownPageView.swift:31-34` | Sets the configuration on the page before showing the document (so zoom applies, and the root is known) | markdown-view#2.4 |
| `src/MarkdownPageView.swift` (comment only) | Leaves the web view's appearance unset so it follows its window | markdown-view#2.5 (by absence, see Flags) |
| `src/Resources/page.html:122-123` | `::highlight(find)` rgba(255,200,0,0.35); `::highlight(find-current)` #FFC800 with #1F2328 text, same in both appearances | markdown-view#6.9 |
| `src/Resources/page.html:23-39` (unchanged colours, tag moved from 2.2 to 2.5) | Light and dark colours through `prefers-color-scheme`, which follows the web view's appearance | markdown-view#2.5 |
| `src/Resources/view.js:155-164` | Builds the search expression: escapes a literal, flags `gmu` plus `i` unless Match Case, validates the query alone, then wraps it in a lookbehind / lookahead for the mode | markdown-view#6.3, #6.4, #6.5 |
| `src/Resources/view.js:148-182` | Searched text: document order, "\n" before each listed block unless empty or already ending with one, no text inside `noscript` / `template` | markdown-view#6.2 |
| `src/Resources/view.js:184-192` | Range end for a match that ends after an added "\n": start of the next text, or the end of `#document` | markdown-view#6.9 |
| `src/Resources/view.js:194-228` | Finds matches (skips empty ones), makes current the first at or after the selection's start (first when none), keeps a given index as far as matches reach | markdown-view#6.1, #6.3, #6.8 |
| `src/Resources/view.js:230-244` | Holds all matches in `find` (priority 1) and the current one in `find-current` (priority 2); removes both with no matches | markdown-view#6.9 |
| `src/Resources/view.js:246-255` | Scrolls so the match's top is a third down when it is less than 40 px from the top or bottom, or outside; never selects | markdown-view#6.1 |
| `src/Resources/view.js:257-263` | Result JSON: count, current (null for none), error | markdown-view#6.1, #6.5 |
| `src/Resources/view.js:267-282` | `find(nil)` or empty query ends the search and returns `.none`; an invalid expression clears highlights and the search state and returns the JavaScript error | markdown-view#6.7, #6.5 |
| `src/Resources/view.js:285-291` | `selectMatch(i)` moves the current highlight and reveals; an index with no match changes nothing | markdown-view#6.6 |
| `src/Resources/view.js:73,293-298` | After `show`, re-runs the active search without revealing; same document keeps the index, another has none | markdown-view#6.8 |
| `src/Resources/view.js:300` | Exposes `find` and `selectMatch` beside `show` on the frozen `window.clearView` | markdown-view#6.1, #6.6 (the page's own script; documents can't run script, web-content-safety#1.1) |
| `contract/MarkdownViewContract.swift` | `MarkdownFinding`, `MarkdownFindSearch`, `MarkdownFindMode`, `MarkdownFindResult`, `zoom`, `onFinderReady`, `onFindResult`, `findHighlight` / `currentFindHighlight` names | the delta's Contract list; markdown-view#2.4, #6.x |

Policy check (web-content-safety): the changed page adds no navigation, window, link opening, file serving or context
menu item. Search text goes to the page as a `callAsyncJavaScript` argument, so it is never script text; matching only
reads `#document` and draws with CSS highlights, so no markup reaches the page (policy 1.1, 1.2 unaffected). The
find, zoom and appearance changes touch none of policy 2.1–2.4 or 3.1–3.2. No policy finding.

## Flags
- FLAG (no clause) `units/markdown-view/src/MarkdownPage.swift:141`: when the page script can't be called, or its
  result isn't the expected JSON, `callFinding` returns `.none`, and `find` / `selectMatch` then report it to
  `onFindResult` and return it, as if the search had ended. No clause says what a failed call returns; 6.7 gives `.none`
  only for find(nil) or an empty query. Suggest: add a clause for a failed call, or remove the fallback (and report
  nothing for it).
- FLAG (untagged) `units/markdown-view/src/MarkdownPageView.swift:6-7`: the file is tagged `markdown-view#2.5` and
  `markdown-view#6.10`, but it holds no code for either. 2.5 is the colours and media queries in `page.html` (this file
  only leaves the web view's appearance unset, which is the absence of code), and 6.10 is `MarkdownPage.render`. Its own
  doc comment describes them. Suggest: drop the two tags from this file (they are on `page.html` and `MarkdownPage.swift`).
- FLAG (evidence weaker than clause) `units/markdown-view/tests/audit/markdown-view/FindMatchingTests.swift`
  (markdown-view#6.2): the clause says text inside `template` elements isn't searched. No test searches a `template`;
  the only trace is the word `<template>t</template>` in the fuzz document pieces, whose checks are measured against
  the test's own walker, which skips `template` the same way. Removing `TEMPLATE` from `UNSHOWN` in `view.js:151` would
  leave every test passing. (A `template` parsed by `innerHTML` keeps its content in `.content`, not as child nodes, so
  the page may never reach it; the clause still asks for it and nothing shows either way.) Suggest: a test with a
  `template` holding a query that is also shown elsewhere, or a note in the clause that the page can't reach it.

No tombstones: no source or test cites `markdown-view#2.2` or `#1.4` as live (the `2.2` strings in the navigation tests
are web-content-safety#2.2). No file outside the unit changes for this spec; the other changed files belong to other
specs' radius (viewer-window, view-options, project-files, help, app) and are for their auditors.

## Open
- 6.5 and 6.8: after an invalid regular expression, `view.js:276` sets the search state to none, so a later `show`
  re-searches nothing and reports nothing, and the window's find bar keeps showing the error. The clause doesn't say
  whether a search that has an error is still "active" for 6.8; no test shows a document after an invalid expression.
  Which is meant?
- 6.9, last Example (`colours`, `FindControlTests.swift:287`): the colours, and "drawn above the syntax colours"
  (`priority` 1 and 2 in `view.js:236,241`), have no automated evidence; the test is disabled and is a hand check in the
  running app. Nothing in the evidence would fail if the two `::highlight` rules in `page.html` or the priorities were
  changed. Has the hand check been done for this change, and where is it recorded?
- 6.1: the clause says "the page's selection" without saying where the selection may be. The code takes any selection
  whose start is still in the document (`view.js:195-200`), and counts a collapsed caret as one. No Example covers a
  caret that isn't inside `#document`, which the page can't have today.
- 6.2: the delta already lists text hidden by a style attribute as searched, as in Markdown Studio. The evidence doesn't
  test it either way; the fuzz pieces include `<span style="display:none">` but only against the test's own walker.
- 6.8: `MarkdownPageView` leaves the same document alone through `showIfChanged` (1.7), so no re-search is reported; the
  tests cover that (`viewSameDocument`). A view update that changes only the opened folder's root, not the document,
  does re-render and re-search with no current match; the clause calls that "another document (1.8)", which matches.
- Evidence tag lines in the CV-5 tests sometimes carry two or three clauses (`// clear-clause: markdown-view#6.4,
  markdown-view#6.3` and the like, in `FindMatchingTests.swift`, `FindControlTests.swift`). The role's one-clause rule
  is for implementation tags; is it meant to cover evidence tags too?
- Contract: the doc comment on `MarkdownFindMode` cites `markdown-view#6.3`, and the modes are 6.4 (6.3 holds Match Case
  and the literal reading). Comment only; no behaviour.

---
kind: add
clauses: { add: ["8.1", "8.2", "8.3", "8.4", "8.5", "8.6", "8.7", "8.8", "8.9"] }
ticket: CV-5
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.1. The owner asked (2026-12-05) for a search across every file in the project, in the sidebar as
Xcode has it, starting empty and listing the files that match as the query is typed (viewer-window, Requirement
12). This spec says how files are searched; the window says how the results are shown. The owner chose
(2026-12-05) Markdown Studio's full set of search options for both searches.

Contract: `ProjectSearching`, `ProjectSearchQuery`, `ProjectSearchMode`, `ProjectSearchLine`,
`ProjectSearchFileResult`, `ProjectSearchError`, and `ProjectFilesEntryPoint.makeSearcher()`.

Expected radius: project-files (contract, a searcher in src), its sandbox stub in `clear/sandbox/stubs/`, and its
consumers: viewer-window (which calls the searcher) and app/ (which passes it in).

Open questions for Gate 1:
- 8.1: the search reads the files the window listed when the folder was opened, as they are on disk at the time of
  the search. Files added since then aren't searched, as they aren't listed (viewer-window#5.8's note).
- 8.2 and 8.4: the project search uses ICU regular expressions (`NSRegularExpression`), and the find bar in a tab
  uses JavaScript's (markdown-view#6.3), as Markdown Studio's two panes do. A pattern valid in one can be invalid in
  the other, such as `(?i)a`.
- 8.1: it searches the Markdown as written, not the rendered text, so "**bold** text" holds "bold** t" and not
  "bold text", and a link's address is searched as well as its text. The find bar searches the rendered text.
- 8.1: every matching line is returned, however many there are; there is no limit.
- Clarified after the first evidence run (2026-12-05):
  - 8.3: the mode is part of the search, as a lookbehind and a lookahead around the query, as in Markdown Studio,
    so "aaa" searched for "aa" with Ends With finds [1..<3]. The first wording ("keep a match") read as a filter
    over the matches already found, which finds nothing there.
  - 8.4: a query has to be valid on its own, or the mode's brackets could make ")(" valid. A free-spacing comment,
    as in "(?x)a #b", works only with Contains, as the comment takes in the mode's closing bracket.
- From the audit:
  - 8.6 and 8.8: an empty query in a cancelled task returns [] rather than throwing `.cancelled`: 8.6 ("SHALL not
    throw, whatever its options") is taken to win.
  - 8.4 and 8.7: an invalid pattern throws `.invalidPattern` even when there are no files to search.
  - 8.2: with Match Case off, case is folded in full, as `NSRegularExpression` does: "ß" matches "SS".
  - 8.4: within a line, ICU still treats U+2028 and U+0085 as line ends for `.` and `$`, though 8.1 doesn't end a
    line there.
  - 8.3: a combining mark isn't a letter or a number, so it isn't a word character: in "cafe" followed by U+0301,
    Whole Word finds "cafe".
  - 8.1: that each search reads the files afresh, rather than using an earlier read, has no evidence.
  - 8.4: a query that is valid on its own but not with the mode's brackets around it, such as "(?x)a #b" or a `\Q`
    with no `\E`, throws `.invalidPattern` with Starts With, Ends With and Whole Word, and is searched with
    Contains.
  - 8.3: "a number" is any Unicode number (Nd, Nl and No), so "²" and "Ⅻ" are word characters. A mark never is,
    U+0345 included, which Match Case off would otherwise fold to "ι".
  - 8.5: where a pattern would rather match nothing but a match of some length starts at the same place, as "|a"
    and "a??" do at "a", which is found isn't stated; the evidence avoids such patterns.

Backward check (`findings/CV-5.md`), as answered in this change:
- Flag 1 (8.8, evidence weaker than clause): the evidence auditor tightened `cancelWhileRunning`, which now needs
  `.cancelled`, and added a test that cancels a search over 40 large files soon after it starts and needs it to
  stop in under half the time the whole search takes.
- Open 1: whether each search reads the files afresh stays as listed above, for Gate 1. The searcher keeps nothing
  between searches: it reads each file with `Data(contentsOf:)` every time.
- Open 2: searching off the main actor (`@concurrent`) is the implementation's choice, so that the window doesn't
  wait while a search reads. No clause asks for it; the contract's comment tells callers.
- Open 3: `clear/rules.md` allows several clauses on one test's tag line (`// clear-clause: <spec>#<id>[, …]`).
  One clause per line is the rule for implementation tags.
- Open 4 and 5: as listed above (8.6 wins over 8.8; ICU's own line ends and empty matches), with no test either
  way.
- The evidence passes with the evidence auditor's new tests (2026-12-05).

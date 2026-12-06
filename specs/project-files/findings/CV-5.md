# Findings: CV-5 · 2026-12-05
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec project-files only. Read `specs/project-files/requirements.md` (Requirement 8) and `deltas/CV-5-add.md`; the implementation
`units/project-files/src/ProjectSearcher.swift` (new) and `ProjectFilesUnit.swift` (changed); the contract diff; the sandbox stub diff; and the
evidence in `units/project-files/tests/audit/` (`SearchEdgeTests.swift`, `SearchMatchingTests.swift`, `SearchResultsTests.swift`,
`SearchSupport.swift`, `oracles/SearchOracle.swift`). The reuse of `FileText.decode` (unchanged, in `ProjectFileReader.swift`) was read.
Nothing else in `units/project-files/src/` changed in `CHANGE.diff`. The viewer-window use of the searcher was looked at only to see that it
calls `search(_:in:)` and doesn't change the searcher's own behaviour.

Radius: `CHANGE.diff` touches project-files in the contract, `src/ProjectFilesUnit.swift`, the new `src/ProjectSearcher.swift`, the sandbox stub
`clear/sandbox/stubs/project-files/ProjectFilesUnit.swift`, the spec, the delta and `tests/audit/`. That is the delta's expected radius (the
consumers viewer-window and `app/` are for their own auditors).

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/project-files/src/ProjectSearcher.swift:1-9` | Nine tag lines, one clause each, 8.1 to 8.9; each clause is implemented in the file. | project-files#8.1-8.9 |
| `units/project-files/src/ProjectSearcher.swift:24` | An empty query text returns `[]` before anything else, before the cancellation check and before any pattern is built, whatever the options. | project-files#8.6 (and the delta's note that 8.6 wins over 8.8) |
| `units/project-files/src/ProjectSearcher.swift:25,29,73` | Throws `.cancelled` when the task is cancelled: once at the start, before each file, and every 256 lines inside a file. | project-files#8.8 |
| `units/project-files/src/ProjectSearcher.swift:26,50-66` | Builds one `NSRegularExpression` from the query: the text escaped when Regular Expression is off, as written when on; `.caseInsensitive` when Match Case is off. A query invalid on its own throws `.invalidPattern` before the mode is added; one invalid with the mode around it throws `.invalidPattern` too. Done before any file is looked at, so an invalid query throws even with no readable files. | project-files#8.2, 8.4 (delta, "From the audit") |
| `units/project-files/src/ProjectSearcher.swift:46,55-60` | Mode as a lookbehind `(?<!W)` for Starts With and Whole Word, and a lookahead `(?!W)` for Ends With and Whole Word, around the whole query in a non-capturing group; Contains adds nothing. `W` is `(?-i:[\p{L}\p{N}_])`: letters and numbers of any script, and `_`, never folded by Match Case off. | project-files#8.3 |
| `units/project-files/src/ProjectSearcher.swift:28,31` | Goes through the given files in order; reads each with `Data(contentsOf:)`; a file that can't be read (missing, no permission, a folder) is skipped and the rest are searched. | project-files#8.1, 8.7 |
| `units/project-files/src/ProjectSearcher.swift:32` | Decodes with `FileText.decode`, the reader's own decoder (UTF-8, invalid sequences replaced, no leading byte-order mark). | project-files#8.1 (via 5.1, 5.2) |
| `units/project-files/src/ProjectSearcher.swift:33-35,71-80` | Splits the text at `\n`, `\r\n` and `\r` only, numbers lines from 1 (empty lines count), keeps the line's text without its break; a line with a match becomes a `ProjectSearchLine`; a file with at least one such line becomes a result, in the order the files were given. | project-files#8.1 |
| `units/project-files/src/ProjectSearcher.swift:84-89` | Searches each line on its own with the whole-line range, drops zero-length matches, returns the rest as UTF-16 ranges, in order, non-overlapping, from the line's start (the regular expression engine's own scan). | project-files#8.1, 8.4, 8.5 |
| `units/project-files/src/ProjectSearcher.swift:14-22` | `@concurrent` hop, so the search runs off the main actor. | none (see Open) |
| `units/project-files/src/ProjectSearcher.swift` (whole) | Only `Data(contentsOf:)` touches the disk; nothing is written, created, moved, deleted, cached or chmod-ed; no temporary files, no limits, no retries. | project-files#8.9 |
| `units/project-files/src/ProjectFilesUnit.swift:21-23` | `makeSearcher()` returns a `ProjectSearcher`; the doc comment now names searching. Pure wiring. The file's own tag stays `project-files#1.1`. | contract (`ProjectFilesEntryPoint.makeSearcher`, named in the delta) |
| `units/project-files/contract/ProjectFilesContract.swift` | New `ProjectSearchMode` (4 cases), `ProjectSearchQuery` (text, matchCase, usesRegularExpression, mode; defaults off, off, contains), `ProjectSearchLine`, `ProjectSearchFileResult` (with `id` = relative path), `ProjectSearchError` (`invalidPattern`, `cancelled`), `ProjectSearching`, and `makeSearcher()` on the entry point. | project-files#8.1-8.8 (the delta lists these names as the contract) |
| `clear/sandbox/stubs/project-files/ProjectFilesUnit.swift` | One line: a `makeSearcher()` stub that traps, as the other makers do. | contract |
| `units/project-files/tests/audit/` (new Search files) | Evidence for 8.1 to 8.9 (see Flags for the one weak spot). No test cites a superseded or retired clause (2.3 appears nowhere in them). | evidence |

## Flags
- FLAG (evidence weaker than clause) `units/project-files/tests/audit/project-files/SearchEdgeTests.swift:113-129`: the only test of 8.8 that
  cancels a search while it runs (`cancelWhileRunning`) passes when the search returns all 60 files, so a searcher that never looks at
  cancellation after its start would pass it; its title says the search "ends at once" but nothing measures how soon it ends. The other test
  (`example88`, cancelled before the start) would also pass if the check were only at the start. So the implementation's checks before each file
  and every 256 lines (`ProjectSearcher.swift:29,73`) are not covered by any test that fails without them. Suggest: a test that cancels during a
  search that is known to be still running (for example a large input, with a hook or a time bound such as "returns within N seconds of the
  cancel"), or a clause that says the search only has to be cancelled before it starts.

## Open
- 8.1 and the contract (`ProjectFilesContract.swift:177`, "Reads each file now"): the spec's opening paragraph says the listed files are read
  again for each search, but 8.1 itself doesn't say so, and the delta already notes that there is no evidence for it. A searcher that kept an
  earlier read would pass every test. Is a "read afresh" clause (or a test: search, change a file, search again) wanted?
- `ProjectSearcher.swift:21` runs the search off the main actor (`@concurrent`), and the contract says "Searching runs off the main actor". No
  clause in project-files says this; it may belong to viewer-window#12 (the window not freezing while typing). Is it a project-files clause, or
  only an implementation choice that the contract comment need not state?
- Three fuzz tests in `SearchEdgeTests.swift` (lines 172, 191 and the regression that cites seven clauses) put seven `clear-clause:` ids on one
  tag line, where every other test in this unit has one clause per line. The role's "one clause per tag line" rule is written for implementation
  tags; do test tags follow it too?
- 8.6 against 8.8: an empty query in a cancelled task returns `[]` rather than throwing `.cancelled` (`ProjectSearcher.swift:24` before `:25`). The
  delta records this as taken from 8.6; there is a test for the empty query but none for it in a cancelled task, so the choice is unchecked either way.
- 8.4 and 8.5 as the delta already lists them (ICU's U+2028 and U+0085 line ends for `.` and `$` inside a line; patterns such as `|a` or `a??`
  whose empty-or-longer choice is unstated): the implementation hands these to `NSRegularExpression` unchanged and the evidence avoids them, so
  they stay unspecified. Noted, not re-judged.

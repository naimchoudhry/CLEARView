# Findings: CV-8 · 2026-12-08
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `viewer-window` (delta `CV-8-add.md`: adds 8.5, 8.6, 8.7). Read: the spec, both CV-8 deltas, `CHANGE.diff`, the new `EditMenuOracle.swift` and `EditMenuTests.swift`, the changed `units/viewer-window/{contract,src}` files and the changed audit files. Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/viewer-window/contract/ViewerWindowContract.swift:90-100` | New `ViewerEditMenuItem` (`.hidden`, `.editFile`, `.editAllFiles`) | viewer-window#8.5 |
| `ViewerWindowContract.swift:157-163` | `ViewerFileEditing.edit` takes a list of URLs, one request | viewer-window#8.2, #8.6, #8.7 |
| `ViewerWindowContract.swift:216-222` | `ViewerModeling` gains `editMenuItem(for:)` and `editInMarkdownStudio(_:)` | viewer-window#8.5, #8.6, #8.7 |
| `ViewerWindowContract.swift:367` | the plain `makeModel` has every `editMenuItem(for:)` `.hidden` | viewer-window#8.5 (with 8.4) |
| `units/viewer-window/src/ViewerModel.swift:369-378` | `editMenuItem(for:)`: `.hidden` unless Markdown Studio was found (the 8.4 check), the tree is open, and the path is listed; `.editFile` for a file; `.editAllFiles` for a folder with listed files of its own, else `.hidden` | viewer-window#8.5 |
| `ViewerModel.swift:380-387,389-403` | `editInMarkdownStudio(_:)`: asks only when the item isn't `.hidden`; a file: one request, one URL; a folder: one request with its own listed files in sidebar order, none from sub-folders; failure sets an alert; tabs, selection and folders untouched | viewer-window#8.6, #8.7 |
| `ViewerModel.swift:380` | no ask after the window has closed (`!hasClosed`) | none directly (see Open) |
| `ViewerModel.swift:819-824` | helper: the files listed directly in a folder | viewer-window#8.7 |
| `ViewerModel.swift:938-941` | alert "Can't Open the Files in “<folder>” in Markdown Studio", reason, no Open… button | viewer-window#8.7 |
| `ViewerModel.swift:352` | the toolbar button now calls `edit([file.url])` | viewer-window#8.2 |
| `units/viewer-window/src/MarkdownStudioEditor.swift` | `edit(_:)` opens all given URLs in one `NSWorkspace.open` request | viewer-window#8.6, #8.7 (8.2 for one) |
| `units/viewer-window/src/ViewerWindowUnit.swift:139` | stub `NoMarkdownStudio.edit` takes a list, still throws | viewer-window#8.4 |
| `units/viewer-window/src/ViewerSidebar.swift:124-131` | the shortcut menu adds, after Show in Finder, "Edit in Markdown Studio" or "Edit All Files in Markdown Studio", or nothing | viewer-window#8.5, #8.6, #8.7 |
| `CLEARView.xcodeproj/project.pbxproj` | version 1.2.1, build 5 | the delta's radius (names the project file) |
| `README.md`, `docs/hand-checks.md` | What's new / Features; all hand checks listed again with 8.5-8.7 | the delta's radius and `visible: true` |
| `specs/viewer-window/requirements.md` | adds 8.5-8.7; scope line "editing files" | the delta |
| `units/viewer-window/tests/audit/fixtures/FakeEditor.swift`, `EditingTests.swift`, `TabsTests.swift` | `edited: [URL]` becomes `requests: [[URL]]`; 8.2 and 10.2 checks now expect one request holding one URL | viewer-window#8.2, #10.2 |
| `tests/audit/oracles/EditMenuOracle.swift`, `viewer-window/EditMenuTests.swift` | new oracle and 8.5-8.7 tests (examples, must-nots, properties, fuzz, three disabled hand checks) | viewer-window#8.5, #8.6, #8.7 |

## Flags
No FLAG (no clause): every behaviour in the table maps to a clause or to the delta's stated radius.
No FLAG (untagged): `ViewerModel.swift`, `ViewerSidebar.swift` and `MarkdownStudioEditor.swift` carry one-clause tag lines for 8.5/8.6/8.7 (MarkdownStudioEditor 8.6 and 8.7, which it serves, plus its existing 8.2-8.4); `ViewerWindowUnit.swift` keeps 8.1 and 8.4. Test tag lines name one clause each, except the fuzz test's `clear-clause: viewer-window#8.7, viewer-window#8.6, viewer-window#8.5` (`EditMenuTests.swift`, last test), which cites three clauses on one line.
- FLAG (untagged) `units/viewer-window/tests/audit/viewer-window/EditMenuTests.swift` (the `editMenuFuzz` tag line): more than one clause on a tag line. Suggest: split into three `clear-clause:` lines. (The rule is written for implementation tags; applied here to the evidence's tag as the same convention.)
No FLAG (outside radius): changed files are in viewer-window, `app/AppServices.swift` (the help tag), the project file, README and docs, all named by the two deltas.
No FLAG (tombstone): the changed tests and tags cite 4.6 for help; for viewer-window nothing cites a retired clause.
- FLAG (evidence weaker than clause) `EditMenuTests.swift` `menuItemsInRunningApp` (disabled, hand check): 8.5's "each after Show in Finder", the item wording and the sidebar wiring (`ViewerSidebar.swift:124-131`) are covered only by the hand check; swapping the two titles, or putting the items before Show in Finder, passes every automated test. Same status as 5.13's menu; accept as "needs app" unless the people want a stronger check.
No other test found that would pass with its clause broken: 8.5's installed/not installed/loading/failed/nothing-open/late-install cases, 8.6's single-file and unlisted/not-offered cases, 8.7's own-files-only, order, once-per-choice and folder-of-folders cases, and the no-state-change checks each have an exact-value expectation.

## Open
- 8.6/8.7: `editInMarkdownStudio(_:)` also does nothing once the window has closed (`ViewerModel.swift:380`, as the toolbar action does). No 8.x clause says it; 9.6 covers a closing window's tasks. No test holds it. Accept as 9.6, or add a Must not.
- 8.5: the menu offers the item for `paths.first` only (`ViewerSidebar.swift:122`), as Open in New Tab and Show in Finder do; the clause says "a listed file's shortcut menu" and doesn't say what several selected rows do.
- 8.7: a folder with many files opens them all with no confirmation (the delta's own question); the code adds none.
- `docs/hand-checks.md:447-470` holds "Seen:" lines for 8.5-8.7 dated 2026-12-08 that read as the implementer's own trials ("opened with `open -a`", not the open panel). The file says only the owner's check counts; confirm they aren't taken as the owner's.
- The new `makeModel(scanner:reader:)` doc line (`ViewerWindowContract.swift:367`) says every `editMenuItem(for:)` is `.hidden`; 8.5's Examples cover this only through the evidence (`menuItemsNotInstalled`, plain `Harness`), which does hold it.

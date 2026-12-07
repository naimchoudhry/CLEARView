# Findings: CV-6 · 2026-12-07
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `viewer-window` (CV-6 adds 5.13). Read: the spec, `deltas/CV-6-add.md`, the contract, `units/viewer-window/src/*` the change touches (`ViewerModel`, `ViewerSidebar`, `ViewerWindowUnit`, new `FinderRevealer`), `app/AppServices.swift`, the sandbox stub, the audit tests and fixtures (`ShowInFinderTests.swift`, `FakeRevealer.swift`), and the diff's non-code files (`project.pbxproj`, `README.md`, `docs/hand-checks.md`). The help half (Version History, Guide) is in `specs/help/findings/CV-6.md`. Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `contract/ViewerWindowContract.swift` | New `ViewerFileRevealing.reveal(_:)`; `ViewerModeling.showInFinder(_:)`; entry point gains `makeModel(…searcher:revealer:)` and `makeFinderRevealer()`; the older `makeModel`s are documented as making models that show nothing in Finder | 5.13; the "show nothing" models: see FLAG 1 |
| `src/ViewerModel.swift:356-364` | `showInFinder`: does nothing once the window has closed, with nothing open, or for a path not listed; a listed file is revealed by its URL, a listed folder by the open root plus its path; nothing else changes | 5.13 (closed-window guard: see Open) |
| `src/ViewerModel.swift:88,119-125` | Model holds a revealer, given at init | 5.13 |
| `src/ViewerSidebar.swift:115-119` | Files list's shortcut menu: Open in New Tab, a divider, Show in Finder, on the first selected path | 5.13, 10.4 |
| `src/ViewerWindowUnit.swift:31-56,62-65` | New six-argument `makeModel`; the five-, four- and two-argument forms pass `NothingRevealed`; `makeFinderRevealer()` returns `FinderRevealer` | 5.13 (the defaults: FLAG 1) |
| `src/ViewerWindowUnit.swift:130-133` | `NothingRevealed`: reveals nothing | no clause in the spec (FLAG 1) |
| `src/FinderRevealer.swift` | `NSWorkspace.shared.activateFileViewerSelecting([url])`: Finder to the front showing the folder that holds the item, selected | 5.13 |
| `app/AppServices.swift` | Each window's model gets `ViewerWindowUnit.makeFinderRevealer()`; comment updated; tag 5.13 added | 5.13 |
| `app/AppServices.swift` (tags) | `help#4.2` tag replaced by `help#4.4` | help#4.4 (help auditor) |
| `clear/sandbox/stubs/viewer-window/ViewerWindowUnit.swift` | Stub gains the six-argument `makeModel` and `makeFinderRevealer()` | the delta's contract list |
| `specs/viewer-window/requirements.md` | `clear: 1.3` becomes `0.3`; 5.13 added | the delta (PROC-2) |
| `units/viewer-window/tests/audit/*` | `FakeRevealer`, `RevealHarness`, seven 5.13 tests and one hand-check test | 5.13 |
| `CLEARView.xcodeproj/project.pbxproj` | MARKETING_VERSION 1.1 to 1.1.2, CURRENT_PROJECT_VERSION 2 to 3 (both configurations) | none (FLAG 2); the delta's radius names it |
| `README.md` | "What's new 1.1.2" entry and a Files-sidebar bullet on Show in Finder, as 5.13 says | 5.13, the delta's `visible: true` |
| `docs/hand-checks.md` | Title and counts (76 checks, 48 in viewer-window, 13 + 10 + 3 + 2 the rest), why every check is stale, a 5.13 check with a "Seen", Gate 1 and 2 steps for CV-6 | 5.13; the delta's radius |

## Flags
- FLAG (no clause) `units/viewer-window/src/ViewerWindowUnit.swift:40-56,130-133`: the five-, four- and two-argument `makeModel`s make a model with `NothingRevealed`, a revealer that does nothing. The delta's Contract section and the contract's doc comments say so, but the spec's preamble (lines 30-33), which says what each `makeModel` form makes, was not updated: it still names the five-argument form, with "a scanner, a reader, a file watcher, an editor and a searcher", and no revealer, though every 5.13 Example drives the six-argument form through a revealer. Suggest: update the preamble (the six-argument form, and that the shorter forms show nothing in Finder).
- FLAG (outside radius) `CLEARView.xcodeproj/project.pbxproj`: the version moves to 1.1.2 (build 3). The delta's "Expected radius" names it (so it is inside the radius), but no clause says the number; help#4.3 only reads whatever the bundle holds, and help#4.4's Examples now name "1.1.2 (3)". Same as the CV-5 flag for 1.1. Suggest: accept as release housekeeping named in the radius, or add a clause for the version.
- FLAG (evidence weaker than clause) `units/viewer-window/tests/audit/viewer-window/ShowInFinderTests.swift:107-115` and `src/ViewerSidebar.swift:115-119`: the clause's second sentence (the menu offers Show in Finder after Open in New Tab, below a divider) and the real Finder behaviour (`FinderRevealer`) have only the disabled hand-check test. Deleting the `Divider()`, putting the item first, or removing the item from the menu leaves every running audit test passing, and so would `FinderRevealer.reveal` doing nothing. The clause marks these "Checked by hand in the running app", so this is allowed; the weakness is that the release's hand check is the only evidence. Suggest: nothing more unless the people want the menu's order covered by a test.
- FLAG (evidence weaker than clause) `ShowInFinderTests.swift:67-74` (`showInFinderNothingOpen`): "nothing open" is tested only on a fresh model that has never been asked to open anything. A model whose open failed, or that is still loading, is not tested; the clause's "while nothing is open" covers them. A model that dropped the `case .open` guard and revealed from a stale tree would still pass for the fresh model (the lists are empty then, so `listedItem` returns nil anyway). Suggest: add a test after a failed open and during loading.

No FLAG (untagged): every changed implementation file has `clear-implements:` tags, one clause per line, and all cite 5.13 (and clauses the file already implements). `FinderRevealer.swift` and `ViewerSidebar.swift` are tagged 5.13; `ViewerModel.swift`, `ViewerWindowUnit.swift` and `app/AppServices.swift` gained 5.13. The contract carries no tags, as before.
No FLAG (tombstone) on this side: no viewer-window test or tag cites a superseded clause (viewer-window supersedes none in CV-6). The one tombstone found is on help's side (`specs/help/findings/CV-6.md`).
No FLAG (outside radius) for files other than the version: the changed files are viewer-window's contract, model, sidebar, entry point, revealer, tests and stub, `app/AppServices.swift`, README, hand checks, and help's files named in the help delta.

## Open
- 5.13: `showInFinder` also does nothing once the window has closed (`!hasClosed`). The clause says only "nothing open", and 9.6 says a closed window shows nothing; a closed window's menu can't be used, so nothing observable depends on it. Confirm it is intended.
- 5.13: the clause says "Finder comes to the front showing the folder that holds it". `FinderRevealer` relies on `activateFileViewerSelecting`, and its comment says macOS lets a sandboxed app do this for files it can read. `environment.md` records no observation of this; the hand-check "Seen" in `docs/hand-checks.md` (1.1.2, build 3, 2026-12-07) is the only evidence, and it says the tabs and open folders staying as they were "was not looked at".
- 5.13: the delta's own open questions stand (only the Files section's menu has Show in Finder, not search results, tabs or the File menu; a file deleted since the folder was opened is still listed and Finder is asked for a missing file). Neither is in the clause; the second case's outcome is left to Finder.
- 5.13: the shortcut menu acts on `paths.first` only; with several rows selected, the menu items apply to one path. The clause says "a listed file's or folder's shortcut menu". Same reading as Open in New Tab.
- Front matter: `viewer-window` and `help` move to `clear: 0.3`; `view-options`, `project-files` and `markdown-view` still say `1.3`, though `clear/VERSION` is 0.3. The delta says this is PROC-2; confirm the other three move with their next delta.

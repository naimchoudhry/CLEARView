# Findings: CV-9 · 2026-12-08
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: spec `viewer-window` (delta `CV-9-add.md`: adds 10.12, 10.13, 10.14). Read: the spec, both CV-9 deltas, `CHANGE.diff`, the changed `units/viewer-window/{contract,src}` files, the three new audit files (`TabMoveOracle.swift`, `TabMoveTests.swift`, `MovedTabTests.swift`), `ViewerWindows.swift`, `ViewerWindowView.swift`. Nothing was built or run.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/viewer-window/contract/ViewerWindowContract.swift:121-132` | New `ViewerMovedTab` (the window's opened URL, the tab's relative path or nil) | viewer-window#10.14 |
| `ViewerWindowContract.swift:259-269` | `ViewerModeling` gains `moveTab(_:to:)` (index clamped to the nearer end), `closeOtherTabs(_:)`, `movedTab(_:)` (nil below two tabs or for an unknown id), `open(_:)` for a moved tab | viewer-window#10.12, #10.13, #10.14 |
| `ViewerWindowContract.swift:337-340` | `ViewerWindowsModeling` gains `moveTabToNewWindow(_:of:)` | viewer-window#10.14 |
| `units/viewer-window/src/ViewerModel.swift:237-246,248-` | `open(_ urls:)` split: shared private `open(_:showing:)`; `open(_ movedTab:)` opens the tab's folder or file and shows the tab's path | viewer-window#10.14 |
| `ViewerModel.swift:309-325` | `present(_:showing:)`: one tab showing the listed file or folder at the path, else the first file (3.1, 4.1); expands the folders holding it; watches the file only; reads the file or makes the folder's page | viewer-window#10.14 (10.5 for folders and watching) |
| `ViewerModel.swift:573-578` | `moveTab`: removes and reinserts at the clamped index; unknown id or same place changes nothing; current tab, pages and reads untouched | viewer-window#10.12 |
| `ViewerModel.swift:580-590` | `closeOtherTabs`: with two or more tabs and a known id, keeps only that tab, drops the others' pages and pending results and a double-click memory of another tab; makes the kept tab current (reading it again) unless already current | viewer-window#10.13 (10.5, 10.6) |
| `ViewerModel.swift:592-595` | `movedTab`: nil if the window has closed, has fewer than two tabs, has no opened URL or no such tab; else the opened URL and the tab's path; changes nothing | viewer-window#10.14 (the `hasClosed` and no-URL nils: see Open) |
| `units/viewer-window/src/ViewerWindows.swift:114-128` | `moveTabToNewWindow`: for a model of the set whose `movedTab` is non-nil, adds a new model that waits for its window (as items from Finder do), has it open the moved tab, then has the first model close the tab; the task finishes when both have | viewer-window#10.14 (9.3 for the waiting window) |
| `units/viewer-window/src/ViewerTabBar.swift:21-24,32-53,76-93` | Drag gesture on each tab: the dragged tab follows the pointer (kept on the track, drawn in front, unanimated); tabs it passes slide one place with a 0.2 s animation; letting go calls `moveTab` to the place its middle is over; a click (under 4 points) still makes the tab current | viewer-window#10.12 (10.10 for the click) |
| `ViewerTabBar.swift:114-157` | `ViewerTabDrag`: target index from the tab's middle, offsets, display order | viewer-window#10.12 |
| `ViewerTabBar.swift:34,61-63,98-106` | dividers drawn from the display order during a drag; no line next to the dragged tab | none (see FLAG) |
| `ViewerTabBar.swift:34` | a drag the tabs no longer match (count or the tab's place changed during it) moves nothing | none directly (see FLAG) |
| `ViewerTabBar.swift:224-238` | shortcut menu: Close Tab, Close Other Tabs, Move Tab to New Window, in that order, each dimmed with one tab | viewer-window#10.13, #10.14 |
| `ViewerTabBar.swift:248-270` | accessibility actions: Close Tab, Close Other Tabs, Move Tab to New Window while more than one tab; Move Left while not first, Move Right while not last | viewer-window#10.13, #10.12 |
| `units/viewer-window/src/ViewerWindowView.swift:90,132,139` | hands the window set to the tab bar | the delta's radius (serves 10.13, 10.14) |
| `CLEARView.xcodeproj/project.pbxproj` | version 1.2.2, build 6 | the delta's radius (names the project file) |
| `README.md`, `docs/hand-checks.md` | What's new; all hand checks listed again, with 10.12-10.14 added (82) | the delta's radius and `visible: true` |
| `app/AppServices.swift:4` | tag help#4.6 becomes help#4.7 | help#4.7 (see the help findings) |
| `specs/viewer-window/requirements.md` | adds 10.12-10.14 | the delta |
| `tests/audit/oracles/TabMoveOracle.swift` | oracle: a tab moved to an index (clamped), and the tabs left by Close Other Tabs | viewer-window#10.12, #10.13 |
| `tests/audit/viewer-window/TabMoveTests.swift` | examples, must-nots, two properties (100 rounds each), two disabled hand checks (drag, VoiceOver) for 10.12; examples, a property, two disabled hand checks for 10.13 | viewer-window#10.12, #10.13 |
| `tests/audit/viewer-window/MovedTabTests.swift` | the 10.14 examples (file, folder, single file, only tab, not in an open window, `movedTab` value, unknown id, `open` of a moved tab: file, folder, gone, none) and one disabled hand check | viewer-window#10.14 |

## Flags
- FLAG (no clause) `units/viewer-window/src/ViewerTabBar.swift:61-63,98-106`: while a tab is dragged, the line between two tabs is also left out where either is the dragged tab. 10.10 names only the current tab and the tab under the pointer; 10.12 says nothing about lines. Suggest: add the dragged tab to 10.10's rule or 10.12, or remove it.
- FLAG (no clause) `ViewerTabBar.swift:34` (`matches`) and `:77` (`minimumDistance: 4`): a drag that the tabs stopped matching moves nothing, and a drag starts after 4 points, below which a click makes the tab current. 10.12 says neither; 10.10 says a click makes a tab current. Suggest: add a sentence to 10.12 (a drag over a change of tabs moves nothing), or accept as part of "drag".
- FLAG (evidence weaker than clause) `MovedTabTests.swift:77-86` (and `:44-51`): 10.14 opens the moved tab "with the folders that hold it open, as in 10.5". Only a file two folders deep checks `expandedFolders`; the folder-page tests (`moveToNewWindowFolder`, `openMovedTabFolder`) do not, and use `specs`, which no folder holds. An implementation that opened no folders for a folder tab, such as `specs/a`, still passes.
- FLAG (evidence weaker than clause) `MovedTabTests.swift`, `movedTabValue`: the clause's "when the tab shows neither" is tested only through `open(ViewerMovedTab(…, relativePath: nil))`; no test of `movedTab` or `moveTabToNewWindow` on a tab showing neither (a `-` tab), so `movedTab` giving a wrong path for it passes. Suggest an example with the tabs [README.md, -*].
- FLAG (evidence weaker than clause) `TabMoveTests.swift:243-247` (`menuCloseTab`): the clause's "Close Tab SHALL close the tab (10.6)" is shown by calling `closeTab`, which says nothing about the menu; the menu's wiring (items, order, dimming, each item bound to its action, Move Left and Move Right to index ∓ 1) is only in disabled hand checks. This is as the clauses declare (examples marked by hand); recorded so the hand checks stay.
No FLAG (untagged): `ViewerModel.swift`, `ViewerTabBar.swift` and `ViewerWindows.swift` carry one-clause tag lines for 10.12-10.14 (`ViewerWindows.swift` only 10.14, which is all it implements here). Every audit test's `clear-clause:` line names one clause. `ViewerWindowView.swift` has no 10.x tag for its wiring (see Open).
No FLAG (outside radius): changes are in `units/viewer-window`, `units/help` (help delta), `app/AppServices.swift` (a tag), `CLEARView.xcodeproj/project.pbxproj`, `README.md`, `docs/hand-checks.md` and the specs, all named by the deltas.
No FLAG (tombstone): no test or tag in `units/viewer-window` cites a superseded or retired clause.

## Open
- `ViewerModel.swift:593` and `ViewerWindows.swift:117`: `movedTab` is nil once the window has closed or has no opened URL, and `moveTabToNewWindow` does nothing for a model not in the window set. 10.14 says nil only for fewer than two tabs or no such tab. Do these need a line, or are they part of "the tab's window"?
- 10.14's "its tab's page starts at the top, with its find bar hidden" is in the `Decided` note and the Gate 1 questions, not in the clause's SHALL text, and no automated test holds it (the find bar of a new model is hidden by 10.x/13.x, the page position only by a hand check). Should the SHALL say it?
- `ViewerWindowView.swift` now passes `windows` to the tab bar but its tag lines are unchanged (no 10.12-10.14). Tag it, or leave, as it adds no behaviour of its own?
- 10.12's example "dragging … the other two sliding left as it passes them" and the animation (0.2 s smooth) are visible behaviour held only by the hand check; the hand-checks "Seen" notes say the sliding wasn't watched.
- 10.12 and 10.13 say "dimmed" for the menu items; the implementation uses `.disabled(!canClose)` on all three, which matches the Gate 1 question, and the accessibility actions are left out, not dimmed. Confirm that is meant.

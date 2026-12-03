# Findings: CV-2 · 2026-12-03
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: `CHANGE.diff` against `4477459` and the new files in `CHANGE-new-files.txt`. Read for this spec:
`units/viewer-window/{contract,src}` (`ViewerModel.swift`, `ViewerWindowView.swift`, `ViewerWindowUnit.swift`, the new
`MarkdownStudioEditor.swift`), its evidence (`tests/audit/`, with the new `WatchingTests.swift`, `EditingTests.swift`
and `fixtures/{FakeEditor,FakeWatcher,WatchHarness}.swift`), `app/CLEARViewAppDelegate.swift`, the sandbox stub
`clear/sandbox/stubs/viewer-window/`, and the files that belong to no unit: `README.md`, `docs/hand-checks.md`,
`install.sh`. The delta `CV-2-add.md` (5.8, 8.1 to 8.4) names viewer-window, `app/`, the viewer-window stub and
README.md as the radius. The project-files and markdown-view parts of the same ticket are in their own findings.

Tombstones: this spec supersedes nothing. The test files cite only clauses that exist. The 5.8 and 8.x tests use
`clear-clause:` tags with one clause each; the three hand-check tests are `.disabled("NOT RUN: needs app: ...")`.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/viewer-window/src/ViewerModel.swift:228-238` | `watch(file)` cancels the earlier watch, asks the watcher for `file.url`, and for each report, while the file is still the selection, reads it again and shows it | viewer-window#5.8 |
| `units/viewer-window/src/ViewerModel.swift:116, 142, 149, 166, 192` | Watching starts when a file is selected (by `select`, a link, or the first file of a new tree) and stops when another is selected, nothing is selected, or another folder is opened | viewer-window#5.8 ("Must not: ... watch anything while no file is selected") |
| `units/viewer-window/src/ViewerModel.swift:198-214` | A re-read goes through the same `read` as selecting, so the latest read wins and a failure shows the "Can't Read" message; the next report reads again | viewer-window#5.8 (5.3, 5.5, 5.6) |
| `units/viewer-window/src/ViewerModel.swift:221-225` | A read that gives the same detail as the one shown doesn't assign it | none (flag 3) |
| `units/viewer-window/src/ViewerModel.swift:72-76` | `editButton`: `.hidden` when Markdown Studio isn't installed, `.enabled` while a document is shown, else `.disabled` (including while loading) | viewer-window#8.1 |
| `units/viewer-window/src/ViewerModel.swift:45, 69, 205-210` | Installed state is read when the model is made and again each time a file is read and shown (not on a failed read) | viewer-window#8.4 |
| `units/viewer-window/src/ViewerModel.swift:170-181` | `editInMarkdownStudio()` does nothing unless the button is `.enabled`; otherwise it asks the editor for the shown file's URL, once | viewer-window#8.2 |
| `units/viewer-window/src/ViewerModel.swift:176-179, 298-301` | An error from the editor becomes `alert`: "Can't Open “<file>” in Markdown Studio" with `localizedDescription`, no Open… button | viewer-window#8.3 |
| `units/viewer-window/src/ViewerWindowView.swift:44-50` | The alert is shown while `model.alert` is set, with an OK button; dismissing sets it to nil | viewer-window#8.3 |
| `units/viewer-window/src/ViewerWindowView.swift:109-123` | A toolbar item (`.primaryAction`, pencil symbol and the words), absent when `.hidden`, dimmed when `.disabled`, pressing calls `editInMarkdownStudio()` | viewer-window#8.1, #8.2 |
| `units/viewer-window/src/ViewerWindowView.swift:119` | A tooltip, "Edit in Markdown Studio" | none (flag 2) |
| `units/viewer-window/src/MarkdownStudioEditor.swift:9-12` | Installed means `NSWorkspace` finds an app for `com.example.MarkdownStudio` | viewer-window#8.4 |
| `units/viewer-window/src/MarkdownStudioEditor.swift:15-21` | `edit(_:)` opens the file with that app through `NSWorkspace.open(_:withApplicationAt:configuration:)`; it throws if the app is no longer found | viewer-window#8.2, #8.3 (untagged for 8.3, flag 4) |
| `units/viewer-window/src/ViewerWindowUnit.swift:21-34` | New `makeModel(scanner:reader:watcher:editor:)` and `makeMarkdownStudioEditor()`; `makeModel(scanner:reader:)` stays and now uses `UnwatchedFiles` and `NoMarkdownStudio` | viewer-window preamble ("`makeModel(scanner:reader:)` makes one that watches nothing and finds no Markdown Studio"), #8.1, #8.4 |
| `units/viewer-window/src/ViewerWindowUnit.swift:42-56` | `UnwatchedFiles` (an empty stream) and `NoMarkdownStudio` (`isAvailable` false, `edit` throws) | same preamble |
| `units/viewer-window/contract/ViewerWindowContract.swift:40-60, 72-75, 90-92, 103-110` | `ViewerEditButton`, `ViewerFileEditing`, `editButton`, `alert`, `editInMarkdownStudio()`, the two entry points | viewer-window#5.8, #8.1 to #8.4 (the delta's Contract line) |
| `app/CLEARViewAppDelegate.swift:1-17` | The app makes the model with `ProjectFilesUnit.makeWatcher()` and `ViewerWindowUnit.makeMarkdownStudioEditor()`; header gains tags 5.8 and 8.2 | viewer-window#5.8, #8.2 |
| `clear/sandbox/stubs/viewer-window/ViewerWindowUnit.swift`, `clear/sandbox/stubs/project-files/ProjectFilesUnit.swift` | Stubs gain the new entry points, `fatalError` bodies | contract only; the delta names the stubs in its radius |
| `README.md` (feature list, "Features", architecture note, tree comments) | User text for hidden folders, live updates, Edit in Markdown Studio; how the watcher and the button work | project-files#2.12, #6.1; viewer-window#5.8, #8.1 to #8.4; markdown-view#1.9 (all declared `visible: true`) |
| `docs/hand-checks.md` | Count 17 to 20; three new hand checks (5.8, 8.1, 8.2); approval steps for CV-2 | viewer-window#5.8, #8.1, #8.2 (the clauses that need an app); process text |
| `install.sh:33-49`, `README.md` install paragraph | The installer now unregisters the build copy first, then moves it into `/Applications` instead of copying it with `ditto`, so no copy is left in `build/` | none (flag 1) |
| `units/viewer-window/tests/audit/**` (changed) | Watching and editing evidence and fakes | evidence, see flags 5 to 7 |

## Flags
1. FLAG (no clause, outside radius) `install.sh:33-49` and `README.md` install section: the installer's change
   (unregister the build copy, `mv` into `/Applications`, drop the second copy from `build/`) has nothing to do with
   hidden files, watching or Markdown Studio, and no delta or clause covers it. It changes real behaviour: the
   build tree no longer contains the app after `./install.sh`, so a second run without a rebuild, or anything that
   later reads `build/Build/Products/Release/CLEARView.app`, finds nothing; and `rm -rf` runs before `mv`, so a
   failed `mv` leaves no installed app. Suggest: a ticket or delta of its own (it is an installation behaviour of the
   product), or remove it from CV-2.
2. FLAG (no clause) `units/viewer-window/src/ViewerWindowView.swift:119`: `.help("Edit in Markdown Studio")` adds a
   tooltip to the button. 8.1 asks for a pencil symbol and the words only. Suggest: add it to 8.1 or remove it (it
   does duplicate the visible label, so it is of low weight).
3. FLAG (no clause) `units/viewer-window/src/ViewerModel.swift:221-225`: `show(_:)` skips assigning `detail` when the
   new detail equals the current one. It is a small optimisation (the page also guards the same document, markdown-view#1.7)
   but it is a choice about when the model publishes a change, and the window view or a test observing `detail`
   sees nothing when a save didn't change the text. No clause says "a re-read that gives the same detail changes
   nothing". Suggest: say so in 5.8, or remove the guard.
4. FLAG (untagged) `units/viewer-window/src/MarkdownStudioEditor.swift:1-2, 26-28`: the file is tagged 8.2 and 8.4 only,
   but `MarkdownStudioNotInstalled` and its text, "Markdown Studio isn't installed.", are the reason 8.3 shows
   when the app is removed between the button appearing and being pressed. Suggest: tag 8.3. In
   `ViewerWindowUnit.swift` the types `UnwatchedFiles` and `NoMarkdownStudio` are tagged by nothing for the
   preamble sentence they implement; the file's tags are 2.1 and 8.4. Suggest: a tag for 8.1 on `NoMarkdownStudio`.
5. FLAG (evidence weaker than clause) `units/viewer-window/tests/audit/viewer-window/EditingTests.swift:176-181`
   (8.4, `editorAvailability`): the test compares the editor with a fresh `NSWorkspace` lookup of
   `com.example.MarkdownStudio`. On a Mac where that identifier isn't registered (a clean machine, a CI box, or the
   auditor's), both sides are false and the test passes for any identifier, so a typo in `bundleIdentifier` would go
   unseen; on the owner's Mac it passes if an app with that identifier exists. Suggest: a test that reads the
   constant `MarkdownStudioEditor.bundleIdentifier` if exposed, or a hand check that "Edit in Markdown Studio"
   appears with Markdown Studio installed (8.1's hand check, "Seen" 2026-12-03, partly covers this).
6. FLAG (evidence weaker than clause) `units/viewer-window/tests/audit/viewer-window/EditingTests.swift:164-174`
   (8.3, the alert): the test checks the model's `alert` only. A broken `.alert` modifier in
   `ViewerWindowView.swift:44-50` (not shown, or an OK button that doesn't clear the model, or shown for an empty
   title) would pass, and no hand check in `docs/hand-checks.md` lists 8.3 (8.1 and 8.2 have one each). Suggest: a hand
   check for 8.3 (make Markdown Studio unavailable and press the button), or accept the model-level example.
7. FLAG (evidence weaker than clause) `units/viewer-window/tests/audit/viewer-window/EditingTests.swift:140-160`
   (8.2): the evidence checks that the model asks the editor with the right URL, once. 8.2 also asks that Markdown
   Studio opens the file "where it can be edited and saved", which depends on `NSWorkspace.open` and the sandbox
   (the delta's note: macOS gives Markdown Studio access to that file). That part is only the hand check
   (marked NOT RUN until a person records it), and `MarkdownStudioEditor.edit` has no test at all.

## Open
- 8.1: a file deleted while shown stays shown, with the button enabled, until the next poll (up to 0.5 s) and read
  finish; pressing it then gives 8.3's alert from the editor, or nothing if Markdown Studio opens an empty new
  document. Is that acceptable?
- 5.8 is silent on a file that is selected, deleted, and written again by a delete-then-create save: the pane goes to
  the "Can't Read" message and back, and the web view is rebuilt, so the reader is back at the top (see the
  markdown-view findings). 5.8's second example shows the message and the return but not the place.
- 8.4: `ViewerModel` refreshes its installed flag only after a *successful* read, so a model whose first shown file
  fails keeps the earlier answer. The delta lists "a file read and shown" as the meaning, so the code follows it; it
  is also the only way the flag changes, so a Markdown Studio installed while CLEARView is open stays `.hidden`
  until a file reads successfully.
- 5.8: with a single file opened (`ProjectTree.kind == .singleFile`) the same watcher applies; no example covers it.
  It watches the one file by its URL, so it should behave as for a folder. Is a single-file example wanted?
- The sandboxed app's access to the watched path relies on the security-scoped access the model already starts for
  the opened URL (CV-1). The watcher only calls `stat`, so no new entitlement is needed; nothing in the change
  touches `Support/CLEARView.entitlements`. Confirm that this reading is right in the installed app (the 5.8 hand
  check covers it).
- `docs/hand-checks.md` says "20 checks" and lists 5.8, 8.1 and 8.2 as new; 2.12 has none because the evidence
  covers it fully. 8.3 and 8.4 have none either. Is the count right?

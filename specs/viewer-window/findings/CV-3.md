# Findings: CV-3 · 2026-12-05
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: `CHANGE.diff` against `875e493` and the new file `specs/viewer-window/deltas/CV-3-supersede.md`. Read for this
spec: the delta, `specs/viewer-window/requirements.md` (7.5, 7.6, 2.5, 8.x), `specs/policies/web-content-safety/`,
`Support/CLEARView.entitlements`, `Support/Info.plist`, the Xcode project's entitlement settings, the changed
audit test `units/viewer-window/tests/audit/viewer-window/TitleAndAppTests.swift`, `README.md`, `docs/hand-checks.md`,
and, for the write-access sweep, every file in `units/*/src/`, `app/`, `vendor/MarkdownStudioScripts/` and
`install.sh`. The delta names `Support/CLEARView.entitlements` as its radius and says no contract or unit code changes;
the diff holds no change to `units/*/src/`, `units/*/contract/` or `app/`.

Tombstones: the changed test cites 7.6 and 8.2, both live. No test or `clear-implements:` tag cites 7.5. The only
remaining mention of 7.5 outside its tombstone is in a spec note (see Open 1).

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `Support/CLEARView.entitlements` | The sandbox entitlement for user-selected files changes from read-only to read-write; sandbox and network client stay; no other key | viewer-window#7.6 |
| `specs/viewer-window/requirements.md` | 7.5 becomes a tombstone pointing to 7.6; 7.6 added with its example and Decided note | the delta's own supersede (not a behaviour) |
| `units/viewer-window/tests/audit/viewer-window/TitleAndAppTests.swift:155-181` | The entitlements test now expects exactly sandbox, user-selected read-write and network client, each true; tag cites 7.6 and 8.2 | viewer-window#7.6, #8.2 |
| `README.md:98-103` | User text: Markdown Studio is sandboxed and gets the same access to the file as CLEARView; CLEARView never writes; Markdown Studio can save | viewer-window#7.6, #8.2 (delta is `visible: true`) |
| `docs/hand-checks.md` (8.2 check) | The 8.2 hand check now opens a folder from the open panel and expects no "Locked"; its Seen line says the panel case wasn't tried and records the owner's finding | viewer-window#8.2 |
| `docs/hand-checks.md` (approval steps) | Adds the CV-3 approval steps and the `clear approve CV-3 ...` command | process text |

Write-access sweep (nothing in these files changed; read because the sandbox no longer stops a write):

| File | Behaviour | Clause |
|---|---|---|
| `units/project-files/src/ProjectFileReader.swift:15`, `ProjectNameFinder.swift:11,23,28` | Read file bytes with `Data(contentsOf:)`; `fileExists` to tell not-found from unreadable | project-files#5.x, #4.x |
| `units/project-files/src/ProjectScanner.swift:33,115` | `fileExists`, `contentsOfDirectory`: listing only | project-files#1.x to #3.x |
| `units/project-files/src/ProjectFileWatcher.swift` | `stat()` twice a second; no open, no write | project-files#6.1 to #6.3 |
| `units/markdown-view/src/MarkdownFileServer.swift:21` | `realpath`, `resourceValues`, `Data(contentsOf:)`: reads a regular file inside the opened folder | web-content-safety#3.1, #3.2 |
| `units/markdown-view/src/MarkdownPage.swift:134-136` | Hands `http`/`https`/`mailto` addresses to the opener or `NSWorkspace.shared.open(url)` | web-content-safety#2.3, markdown-view#4.2 |
| `units/markdown-view/src/MarkdownPage.swift:228` and `vendor/MarkdownStudioScripts/MarkdownStudioScripts.swift:19` | Read the app's own bundled resources | markdown-view (page resources) |
| `units/viewer-window/src/MarkdownStudioEditor.swift:15-22` | `NSWorkspace.open([url], withApplicationAt:)` hands the shown file to Markdown Studio; never writes it | viewer-window#8.2, #8.3 |
| `units/viewer-window/src/ViewerModel.swift:249-253`, `ViewerWindowView.swift:37-42` | `fileImporter` (open panel, no create or save) and security-scoped access for the opened item | viewer-window#2.2, #2.5 |
| `app/CLEARViewApp.swift`, `app/CLEARViewAppDelegate.swift` | Menu item and Finder hand-over open items; no file operation | viewer-window#7.2, #7.3 |
| `install.sh` | Writes to `/Applications` and `build/` at install time (not part of the app) | outside the app's code; flagged in CV-2 |

I found no call that writes, creates, moves, deletes, truncates, copies, sets attributes or extended attributes, or
opens a file for writing in `units/*/src/`, `app/` or `vendor/`. `view.js` and `page.html` run under a CSP with
`connect-src 'none'` and `script-src 'none'` for documents, and reach files only through the read-only
`clearview://` scheme handler. The one place that hands a file to another program is `MarkdownStudioEditor.edit`,
which is 8.2.

## Flags
- FLAG (evidence weaker than clause) `units/viewer-window/tests/audit/viewer-window/TitleAndAppTests.swift:155-181`:
  the test checks the entitlements file only. Nothing in the audit evidence would fail if CLEARView began to write a
  file. Before CV-3 the sandbox made the read-only claim true whatever the code did; now the claims "only reads"
  (7.6's Decided note, README line 49 "CLEARView never changes a file", README line 103 "it never writes") rest on
  code alone, and no clause or test states them. This is the delta's own first open question, seen from the evidence
  side. Suggest: add a clause (for example, THE App SHALL never create, change, move or delete a file) with evidence
  such as an audit that runs the model, reader, scanner, watcher and file server against a folder and compares the
  folder before and after; or decide that the README claim goes.
- FLAG (no clause) `README.md:49` and `README.md:100-103`: user-facing statements that CLEARView "never changes a file"
  and "never writes" have no clause behind them (the closest, markdown-view#1.3, covers only that the shown text can't
  be edited). The code I read does match the statement. Suggest: add the clause above, or reword the README to what
  the clauses say.

## Open
1. `specs/viewer-window/requirements.md:72` (2.5's Decided note) still says "(7.5)", now a tombstone. The delta
   leaves it on purpose (2.5's rule is unchanged). Is a note citing a superseded clause acceptable, or should it
   follow 7.6? Not flagged as a test or tag tombstone, since it is neither.
2. 8.2's purpose in this ticket (Markdown Studio can save a file from a folder chosen in the open panel) is checked
   only by the hand check, which is NOT RUN and whose Seen line says the open-panel case "wasn't tried". Everything
   in the audit that can be run passes with a fake editor and can't see macOS access. That is by design (needs app),
   but release depends on the person's check.
3. `clear-clause: viewer-window#7.6, viewer-window#8.2` puts two clauses on one tag line. `clear/rules.md` allows
   `[, …]` for tests, so this is not flagged; the delta's Regression evidence asks for the 8.2 citation.
4. 7.6 says "read-write access to the folders and files the user opens". With `user-selected.read-write`, access also
   covers items the user chooses by drag-and-drop or Open With; this matches 7.3 as written. No question beyond
   noting the reach is the same as before, only writable.
5. The Xcode project signs with identity `-` and `Support/CLEARView.entitlements` for both configurations; the test
   reads the source plist, not the signed app, so a build setting that pointed elsewhere would not be seen. Left to
   the hand check on the installed app.

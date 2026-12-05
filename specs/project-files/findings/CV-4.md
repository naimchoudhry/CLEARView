# Findings: CV-4 · 2026-12-05
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: `CHANGE.diff` against the commit in `CHANGE-base.txt` and the new files `units/project-files/tests/audit/fixtures/TreeSnapshot.swift`
and `units/project-files/tests/audit/project-files/ReadOnlyTests.swift`, for project-files#7.1 only (the markdown-view half is in
`specs/markdown-view/findings/CV-4.md`). CV-3 and the `clear/dependencies.yaml` change were not reviewed. Because 7.1 is about everything
the unit does to the user's files, I read all of `units/project-files/src/` (5 files), the contract, and the `app/` files and
`units/viewer-window/src/` that call the unit, and searched `units/*/src`, `app/`, `vendor/`, `install.sh` and `Support/` for write APIs
(write, createFile/Directory, removeItem, moveItem, copyItem, trashItem, setAttributes, setResourceValues, chmod, chflags, xattr, fopen,
unlink, rename, bookmarks, temporary directories, caches, FileHandle, file coordination, Process).

The diff changes no behaviour: in `units/project-files/src/` it only adds a `// clear-implements: project-files#7.1` line to four files.
Radius matches the delta (project-files spec, evidence and tags; nothing outside the unit apart from the markdown-view half of CV-4).

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/project-files/src/ProjectScanner.swift` (tag at :18) | Checks the chosen path with `fileExists`; lists folders with `contentsOfDirectory(atPath:)` and `resourceValues` (directory, regular file, symlink, package); nothing else touches the disk. Read-only. | project-files#7.1 (with 2.x, 3.x, 4.3) |
| `units/project-files/src/ProjectNameFinder.swift` (tag at :3) | Reads the first README, `Package.swift` and `package.json` with `Data(contentsOf:)`; the rest is string work. Read-only. | project-files#7.1 (with 4.1, 4.2) |
| `units/project-files/src/ProjectFileReader.swift` (tag at :4) | `Data(contentsOf:)` and, on failure, `fileExists`. Read-only. | project-files#7.1 (with 5.1-5.3) |
| `units/project-files/src/ProjectFileWatcher.swift` (tag at :4) | Looks at the path twice a second with `stat()` only (`FileStamp`); no opening, no event stream, no touching. Read-only. | project-files#7.1 (with 6.1-6.3) |
| `units/project-files/src/ProjectFilesUnit.swift` | Hands out the scanner, reader and watcher; `isMarkdownFileName` is string work. No file access. | project-files#1.1 |
| `units/project-files/tests/audit/fixtures/TreeSnapshot.swift` (new) | Test instrument: records kind, size, contents, modification time, permissions, link target and listability of every item under a folder, root included; diffs two records. | evidence for 7.1 |
| `units/project-files/tests/audit/project-files/ReadOnlyTests.swift` (new) | Example 7.1 as written; then a wider tree (hidden, links, loops, packages, locked, damaged, empty, missing) opened as a folder, as inner folders and as single files, comparing the tree before and after. | evidence for 7.1 |

Write sweep of `units/project-files/src/`: no call that creates, changes, moves or deletes a file or folder, or changes permissions. The
only file-system calls are `fileExists`, `contentsOfDirectory`, `resourceValues`, `Data(contentsOf:)` and `stat`. There are no temporary
files, caches, bookmarks, attribute changes or file coordination in the unit. In the callers: `app/` makes the unit's three objects and
passes URLs; `units/viewer-window/src/ViewerModel.swift:252` calls `startAccessingSecurityScopedResource` (access, not a change);
`units/viewer-window/src/MarkdownStudioEditor.swift:21` hands a URL to Markdown Studio with `NSWorkspace.open` (the write is Markdown
Studio's, under viewer-window#8.2, not CLEARView's). `install.sh` moves and removes only the built app and its staging copy, not user files.

## Flags
None.

- Tags checked: each of the four files carries exactly one `project-files#7.1` line, alone on its line, in the existing tag block; the
  clauses cited are ones the file implements; no file lacks tags; no tag or test cites a retired or superseded clause (7.1 is new and live).
- Evidence checked against the clause: the example test runs the clause's own Example (the six listed items, scan, read each listed file,
  watch each for 1 s) and compares kind, size, contents, modification time, permissions, link target and the root itself. Old modification
  dates and distinct permissions are set up so a touch or chmod shows, and the extra test adds folders, links, a loop, a locked file and
  folder, and a missing path. A scanner, reader or watcher that created (for example a `.DS_Store`), rewrote, touched, renamed, deleted or
  chmod-ed anything the test opens would fail it.

## Open
- The evidence can't see a change that is undone before the final snapshot (a temporary file created and removed, a file rewritten with the
  same bytes and its old dates put back, a permission changed and restored) or a change to what it leaves out (access dates, extended
  attributes). The delta says so; the code read above finds none of these. No action unless the owner wants a narrower instrument.
- `ReadOnlyTests.swift` runs `sandbox.lock(...)` for the locked file and folder but ignores the returned flag (false when run as root, where
  the lock doesn't stop reading). Under root the "locked" cases would exercise ordinary reads; the clause still holds, but the case would
  add nothing there. Not a clause break.
- The watcher is only exercised on files that nobody changes during the watch. The clause asks nothing more of watching, and the code
  only `stat`s, so I judge the evidence enough; say if a changing file should be part of 7.1's example.
- The unit's reads (`Data(contentsOf:)`, directory listing) can change a file's last-opened date on macOS; the delta puts that outside
  the clause. Confirming here that the code does nothing else.

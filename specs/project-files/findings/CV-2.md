# Findings: CV-2 · 2026-12-03
Auditor: claude-sonnet-5-5 in Claude Code (desktop app), separate sub-agent session, fresh session

Scope: `CHANGE.diff` against `4477459`, plus the new files in `CHANGE-new-files.txt`. Read for this spec:
`units/project-files/{contract,src}`, its audit evidence (`tests/audit/`), and the sandbox stub
`clear/sandbox/stubs/project-files/`. Deltas `CV-2-supersede.md` (2.3 superseded by 2.12) and `CV-2-add.md`
(6.1 to 6.3). Files that belong to no unit, or to another spec, are mapped in the viewer-window findings
(`app/`, `README.md`, `docs/hand-checks.md`, `install.sh`, `clear/sandbox/stubs/viewer-window/`) and the
markdown-view findings. The expected radius of both deltas is project-files plus its consumers, the app wiring and
the project-files stub; every changed file here is inside it.

Tombstones: no test or tag cites 2.3. The 2.3 tag is gone from `ProjectScanner.swift`, the old 2.3 tests are
replaced by 2.12 tests, and `ProjectNameFinder.swift` is tagged 4.1 and 4.2 only.

## Behaviour map
| File | Behaviour | Clause |
|---|---|---|
| `units/project-files/src/ProjectScanner.swift:61-66` | A file or folder whose name starts with `.` is no longer skipped; it is listed, sorted and filtered like any other entry (packages, links, non-Markdown rules still apply) | project-files#2.12 (2.1, 2.2, 2.4, 2.5, 2.6 for the rest) |
| `units/project-files/src/ProjectScanner.swift:66, 111` | A folder named exactly `.git` is skipped with everything in it, at any depth; `.gitx`, `.github`, `x.git`, a file `.git.md` are listed | project-files#2.12 |
| `units/project-files/src/ProjectScanner.swift:27-47` (unchanged) | The chosen item is scanned as chosen, so choosing a `.git` folder lists its Markdown | project-files#3.5 (read with 2.12; see Open) |
| `units/project-files/src/ProjectNameFinder.swift:8` (unchanged) | The project's name still never comes from a hidden entry, so a listed first file such as `.notes.md` doesn't name the project | project-files#4.1 |
| `units/project-files/contract/ProjectFilesContract.swift:104-117` | `ProjectFileWatching.changes(of:) -> AsyncStream<Void>` and `ProjectFilesEntryPoint.makeWatcher()` | project-files#6.1, 6.2, 6.3 (Subjects line) |
| `units/project-files/src/ProjectFilesUnit.swift:15-17` | `makeWatcher()` returns the watcher | project-files#6.1 to 6.3 (see flag 1) |
| `units/project-files/src/ProjectFileWatcher.swift:13-18` | `changes(of:)` takes the file's stamp (exists, device, inode, size, mtime to the nanosecond) before returning, so a change made at once is seen | project-files#6.1 ("Must not: miss a change made after `changes(of:)` returns") |
| `units/project-files/src/ProjectFileWatcher.swift:19-30` | Every 0.5 s (100 ms tolerance) the stamp is taken again; a different stamp yields one element. Covers write in place, a file moved into place (new inode), delete, move away and create | project-files#6.1 |
| `units/project-files/src/ProjectFileWatcher.swift:18` | `bufferingNewest(1)`: changes not yet taken are reported once | project-files#6.2 ("changes close together may be reported once"); 6.1 "must not hold a report back" holds because the one buffered element is still delivered |
| `units/project-files/src/ProjectFileWatcher.swift:19-30` | Nothing is yielded while the stamp is unchanged; only the one path is looked at, so other files in the folder are ignored | project-files#6.2 |
| `units/project-files/src/ProjectFileWatcher.swift:31-32` | When the iterating task ends or is cancelled, `onTermination` cancels the polling task, which finishes the stream | project-files#6.3 |
| `clear/sandbox/stubs/project-files/ProjectFilesUnit.swift` | Stub gains `makeWatcher()` (`fatalError`), following the contract | project-files contract (6.1 to 6.3) |
| `units/project-files/tests/audit/**` (changed) | Oracle, tree generator and 2.12 / 3.5 / 6.x tests | evidence, see flags 3 and 4 |

## Flags
1. FLAG (untagged) `units/project-files/src/ProjectFilesUnit.swift:1, 15`: the file is tagged only `project-files#1.1`, but
   it now also hands out the watcher (`makeWatcher()`), which is how 6.1 to 6.3 are reached. Suggest: tag it
   `project-files#6.1`, `#6.2` and `#6.3`, one per line, or leave it as wiring and say so; a reader following 6.x
   from the clause to the code finds only `ProjectFileWatcher.swift`.
2. FLAG (no clause) `units/project-files/src/ProjectFileWatcher.swift:11, 22`: the 0.5 s poll interval and the 100 ms
   tolerance are tuning values. The clause fixes only "within 2 seconds"; the delta's open question names the
   polling choice. Suggest: none needed beyond Gate 1 accepting the delta; recorded so a later change to the
   interval is seen as a change of behaviour (idle cost: one `stat` every 0.5 s while a file is selected).
3. FLAG (evidence weaker than clause) `units/project-files/tests/audit/project-files/WatchFileTests.swift:134-159`
   (6.2): all "no report" tests watch a file that exists. A watcher that reported on every tick while the path is
   missing (or after a delete, with nothing more happening) would pass every 6.1 and 6.2 test: 6.1's missing-file and
   delete examples only check that a report arrives, never that the reports then stop. 6.2 says nothing is reported
   while the file doesn't change, whatever state it is in. Suggest: a test that watches a missing path for 3 s, and
   one that deletes the file and then waits 3 s, both expecting at most the one report.
4. FLAG (evidence weaker than clause) `units/project-files/tests/audit/project-files/WatchFileTests.swift:242-266`
   (6.3): the evidence sees "stop watching" only as the sequence ending (raised in the delta). A watcher that
   finished its stream on cancellation but kept stat-ing the path in a leaked task would pass. Already a Gate 1
   question; recorded, not new.
No other flags: no behaviour without a clause in the scanner change, no tombstones, no changes outside the radius.

## Open
- 3.5 still reads "2.3 and 2.4 don't apply to the item itself" and 4.1 still names hidden entries "(2.3)", and 2.3
  is now a tombstone. The delta explains this and reads 3.5 as covering 2.12; the code does that (the chosen folder
  is listed even when it is `.git`, and test `OpenTargetTests` was reworded to match). A person may prefer to
  supersede 3.5 and 4.1 to name 2.12, so a reader of the clause text isn't sent to a retired clause.
- 2.12's `.git` match is exact and case-sensitive (`name == ".git"`), as the delta says; on a case-insensitive
  volume a folder `.GIT` is the same folder to macOS and is listed. Is that wanted?
- 2.12 skips only a *folder* named `.git`. A `.git` *file* (a worktree or submodule pointer) isn't Markdown and so
  never appears either way; no test covers it, and none is needed unless the clause is widened.
- 6.1: the polling task is an unstructured `Task { }` inside the stream's builder, tied to the stream by
  `onTermination`, not a child of the consumer's task. The delta says "structured concurrency only"; this is the
  usual way to drive an `AsyncStream` and is consistent with `clear/rules.md` as the delta reads it, but a person
  should confirm that reading.
- 6.1: a stream that is made and never iterated or dropped (a model that calls `changes(of:)` and keeps the
  stream) polls until it is released. The viewer model always iterates it, so this is not reached today.

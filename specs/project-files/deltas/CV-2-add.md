---
kind: add
clauses: { add: ["6.1", "6.2", "6.3"] }
ticket: CV-2
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: the owner asked (2026-12-03) for an Edit in Markdown Studio button, and for CLEARView to show the changes
made to the shown file (viewer-window#5.8, Requirement 8). Requirement 6 is the watcher that tells the viewer a
file changed.

Contract: `ProjectFileWatching` (`changes(of:) -> AsyncStream<Void>`) and `ProjectFilesEntryPoint.makeWatcher()`.

Expected radius: project-files (contract and src), viewer-window (consumes the watcher), app/ (wires it), and the
project-files sandbox stub in `clear/sandbox/stubs/`, which follows the contract.

Open questions for Gate 1:
- 6.1: changes are reported within 2 seconds. The watcher looks at the file's size, modification date and identity
  twice a second, so it sees a change whoever makes it and however (in place, or by moving a new file into place).
  It looks only inside the task that iterates its changes, and only while that task waits for one, with Swift
  concurrency alone, as `clear/rules.md` asks. Events from the file system (FSEvents) would report sooner but need
  GCD.
- Raised by the evidence auditor: through the contract, 6.3's "stop watching" can be seen only as the sequence
  ending, so the evidence doesn't show that the watcher stops looking at the file. The watcher has no task of its
  own to leave behind: cancelling the iterating task ends the looking.

Backward check (`findings/CV-2.md`), as answered in this change:
- Flag 1: `ProjectFilesUnit.swift` is left as wiring, and now says so; 6.1 to 6.3 are tagged where they're
  implemented, in `ProjectFileWatcher.swift`.
- Flag 2: the interval, half a second, and its tolerance go with the polling question above.
- Flag 3: the evidence auditor added two 6.2 tests, a path with no file and a deleted file, each watched for 3
  seconds more.
- Flag 4, and the open questions on the watcher's task: the watcher now looks only inside the task that iterates
  its changes (`AsyncStream(unfolding:)`), with no task of its own, so cancelling that task stops it, and a
  sequence nobody iterates looks at nothing.
- The open questions on 3.5, 4.1 and `.GIT` are in `CV-2-supersede.md`.

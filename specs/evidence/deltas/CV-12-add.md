---
kind: add
clauses: { add: ["6.1", "6.2", "6.3", "7.1", "7.2", "7.3"] }
ticket: CV-12
tier: 2
emergency: false
visible: false
---
Why: part of CLEARView 1.4 (8), as the owner chose (2026-12-08). The owner proposed (2026-12-08) a read-only list of
what is still outstanding in a CLEAR project, in two groups, what needs the person and what needs an agent, each
task with its reason, the `clear` command that clears it and a link into the app; taken from `clear`, so that the
app can never disagree with `check-pr`. The owner chose (2026-12-08) that a new `clear/bin/clear todo` writes the
list to `clear/todo.json` (PROC-9), and the app reads it: 6.1 reads the list, and 6.2 says whether the files or
branches it was worked out from have changed since.

Then the owner asked (2026-12-08) for the list to work as a to-do list they can check off, and chose to turn off the
App Sandbox (viewer-window#7.7), inside which the app can't run `clear`, so that the app runs the project's own
`clear/bin/clear` itself (viewer-window CV-12-supersede). 6.3 reads, for each task, the actions that `clear` lists:
the arguments that carry it out, and the note a hand check starts with. A new part, the Clear_Runner, runs it: 7.1
keeps the projects the person allows, as `clear/bin/clear` is the project's own code; 7.2 runs it with the
arguments it is given, and nothing else; and 7.3 stops a run whose task is cancelled. The reader still only reads
(5.1).

Contract: `EvidenceReading` gains `tasks(of:)`, which gives an `EvidenceTaskList` (its `writtenAt`, its `tasks` and
`isOutOfDate`), or nil with no `clear/todo.json`. `EvidenceTask` holds a task's fields, with `EvidenceTaskOwner` for
its `for`, `EvidenceTaskKind` for its `kind`, its `subject` (nil by default in its initializer), and its `actions`,
each an `EvidenceTaskAction` with an `EvidenceTaskActionKind`; `actions` defaults to none in its initializer.
`EvidenceError.unreadable`'s comment covers a list that can't be read, and the error gains `notAllowed`,
`noClearCommand`, `couldNotRun` and `stopped`. The new `EvidenceClearRunning` allows folders and runs
`clear/bin/clear`, giving an `EvidenceClearRun`. The entry point's comment names Requirement 6, and it gains
`makeClearRunner(defaults:)`.

Expected radius: evidence (spec; the reader, which gains the list's reading, 6.2's check, using 2.1's reading of
branches and 3.1's fingerprint, and 6.3's actions; a new Clear_Runner, with the user defaults it is given; the
auditor's tests for 6.1 to 7.3; and the fakes of `EvidenceReading` in the viewer-window tests, which gain
`tasks(of:)`); and, for the command that writes the list and its actions, `clear/bin/clear`, `.gitignore`,
`clear/rules.md` and the auditor sandbox's evidence stub, which gains the entry point's new member (PROC-9).

Open questions for Gate 1:
- 6.1 reads format 1, PROC-9's. A list of another format is "can't be read", with a reason naming it, not a guess.
- 6.2 counts the list as out of date when any file it was worked out from changes, even one that changes no task,
  such as a comment in a source file: the reader can't tell without working the list out. "Out of date" means "run
  `clear/bin/clear todo` again", not "the list is wrong".
- 6.2 reads the two branches the command names, the base (`main`) and `clear-records`, as 2.1 reads
  `clear-records`, also in a linked worktree, whose branches are in the main checkout's `.git`, which the app can
  now read.
- Not seen by 6.2: a Swift or Xcode update, which `clear/bin/clear status` sees in its environment fingerprint, as
  the reader runs no program. Refreshing the list takes it in.
- 6.3: the list says how to carry out each task, because each project holds its own copy of `clear`, and a later
  `clear` may take other arguments; the app adds only the note, last. An action of a kind the app doesn't know is
  still read, and the app shows no button for it (viewer-window#16.11).
- 7.1: the allowed projects are kept by path, with links resolved, in the app's user defaults: a project moved
  asks again, and a folder inside an allowed one isn't allowed.
- 7.2: the runner runs the file itself, as a program, never through a shell, so no argument, note included, is
  read as shell syntax. It runs with the app's environment, which, for an app opened from the Finder, has
  `/usr/bin` in its `PATH`, where git, python3 and swift are; and it checks that `clear/bin/clear` isn't a link, so
  that it runs only the project's own file.
- 7.3: stopping signals the run's whole process group, so that the tests a report starts stop with it.

Backward check (`findings/CV-12.md`), answered (2026-12-08):
- Flag, no clause (JSON nested more than 100 deep can't be read): taken. 6.1 now says so, with an Example on each
  side of the limit, which RFC 8259 lets a reader set: a list that `clear/bin/clear todo` writes nests six deep, and
  the limit keeps a damaged file from running the reader out of stack. The auditor adds tests.
- Flag, no clause (the status of a run that a signal ended, or whose end can't be learned): taken. 7.2 now gives 128
  plus the signal's number, as a shell does, or 255, with an Example of `kill -TERM $$`; the auditor adds a test.
- Flag, no clause (no other open file, and signals at their defaults and unblocked): taken. 7.2 now says so: a
  project's script gets none of the app's open files, and one that inherited an ignored SIGINT or SIGPIPE would
  behave unlike the same script in Terminal. An Example writes to a descriptor the app holds, and one ignores SIGINT
  in the app; the auditor adds tests.
- Flag, no clause (shapes of `inputs` that 6.2 didn't give): taken, the safe way. The reader now counts the list as
  out of date unless `inputs` is as `clear/bin/clear todo` writes it, a `paths` array of strings, a `fingerprint`
  string and a `refs` object of strings or null, and compares a recorded commit as written, as git writes commit
  names in lower case. 6.2 says so, with Examples, and the auditor pins them, beyond the fuzz test's check that the
  reader doesn't crash.
- Flag, evidence weaker than clause (only lone bytes that aren't UTF-8 are tested), with the Open question on what
  7.2's "each byte" means for a sequence cut off: taken. 7.2 now reads output as project-files#5.2 reads a file,
  each maximal invalid sequence as one U+FFFD, as Swift's `String(decoding:as:)` does, and the runner uses it in
  place of a decoder of its own. An Example gives a sequence cut off; the auditor adds such sequences.
- Flag, evidence weaker than clause (5.1's disabled hand check names the App Sandbox): taken. The auditor rewords
  it, and `ReadOnlyTests.swift`'s, for the app as it is: the reader starts no program, and in a project that isn't
  allowed, showing Tasks or Evidence starts none.
- Open, a `clear` or `clear/bin` folder that is a link: taken. 7.2 now refuses those too, so that the runner runs
  only a file in the project, with an Example; the runner checks all three names, and the auditor adds tests.
- Open, the stop giving up 5 seconds after SIGKILL: meant. 7.3 now says so, with a Decided note: SIGKILL can't be
  caught, so a program still there is held in the system and runs none of its own code, and the runner says the
  run was stopped rather than wait without end. No test can make such a program.
- Open, `"format": 1.0` and a name given twice: 6.1 now reads the number 1 however JSON writes it, and the later
  value of a name given twice, as Python's `json` does, with Examples.
- Open, `"actions": null`: meant. Null isn't an array, so the list can't be read, as 6.3 says, and
  `clear/bin/clear todo` writes no null there; 6.3's Example now names it.
- Open, 5.1's Decided note, which names the sandbox: left as it is, dated, as Decided notes are; changing it would
  change 5.1 itself, which CV-11 added. 5.1 holds without the sandbox: the reader runs no program, and the app's
  runs are the Clear_Runner's, whose 7.1 says why the sandbox went.
- Open, an allowed folder deleted and made again: still allowed, as 7.1 keeps folders by path, as the Gate 1
  question said.
- Open, one run at a time across windows: as Gate 1 took it, per window; see the viewer-window delta's answer.

Gate 1 again: these answers change 6.1, 6.2, 6.3, 7.2 and 7.3, and the delta, so Gate 1 is given again.

The owner's review of 1.4 (8), answered (2026-12-09): the owner asked for the Tasks list in a section for each kind,
each row naming only what its task is about (viewer-window#16.1, #16.2, viewer-window CV-12-supersede). So
`clear todo` now writes each task's `subject`, such as "CV-12 (evidence), as spec" (PROC-9), and 6.1 reads it
where it is a string, as it reads `spec` or `path`; a list written before has none, and the row shows its `what`.
`EvidenceTask` gains `subject`.

Gate 1 again: this changes 6.1, the contract and the delta, so Gate 1 is given again.

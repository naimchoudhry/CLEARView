---
kind: add
clauses: { add: ["9.1", "9.2", "9.3"] }
ticket: CV-19
tier: 2
emergency: false
visible: false       # the viewer shows it (viewer-window CV-19-supersede)
---
Why: the owner is converting another app to CLEAR, with agents that work in linked git worktrees under
`.claude/worktrees/<name>`, and wants (2026-12-15) to watch each one's hand checks and approvals in CLEARView. The app
already reads a linked worktree once its folder is open (2.1, 6.4); the gap is finding it, as the open panel hides
`.claude`, the folder names are made up, and nothing says which worktrees a repository has (viewer-window
CV-19-supersede). The reader gives the viewer what it needs for that, in a new Requirement 9:
- 9.1: the checkouts of the repository whose `.git` is in a folder: its main checkout, then its linked worktrees,
  each with its folder, whether it is the folder asked about, and whether its folder is gone. It reads
  `<repository>/worktrees/<name>/gitdir`, as git keeps it, and runs no program (5.1).
- 9.2: what each has checked out, from its `HEAD`: a branch, a commit when none is checked out, or unknown.
- 9.3: whether each one's folder is a CLEAR project, holding `clear/rules.md`. The viewer shows a main checkout's
  Evidence and Tasks in a worktree that isn't one (viewer-window#18.6), which the owner chose on the trial build
  (2026-12-15), and needs to know it of the main checkout, whose folder it hasn't opened.

The Examples' git commands were tried on 2026-12-15 with git 2.54.0: `git worktree add`, with `--detach` and with
`--relative-paths`, a bare clone's worktree, and `git worktree prune` after a worktree's folder was removed leave
the files as the Examples say, and `git worktree list` lists the same checkouts in the same order.

Contract: `EvidenceWorktree`, with `isCLEARProject` for 9.3, and `EvidenceWorktreeHead` are new; `EvidenceReading`
gains `worktrees(of:)`, async, giving `[EvidenceWorktree]`. A type that conforms to `EvidenceReading` needs the new
function.

Expected radius: the evidence unit's reader (`GitRepository.swift`, which already follows `gitdir:` and `commondir`
for 2.1, or a new file beside it, and `EvidenceReader.swift`); its contract; the auditor's tests for 9.1 to 9.3,
which can make real repositories with git, as 2.1's and 2.2's do; and viewer-window, which asks for the list
(viewer-window#18.1), with the fake evidence readers of its evidence and of this unit's, which gain
`worktrees(of:)`.

Product checks: none. The reader is reached through `EvidenceUnit.makeReader()`.

Version: CLEARView 1.5.2 (13), which the owner chose on 2026-12-15 (viewer-window CV-19-supersede).

Clarified on 2026-12-15, before Gate 1 was recorded, from the auditors' open questions: 9.1 now says what an
empty `gitdir` file, two `worktrees` folders that name one folder, one that names the main checkout's folder, and
a `.git` file that names no folder give, with an Example of a worktree whose `.git` file is gone; 9.2 now says how
`ref:` is read with no space or no ref after it, and that hexadecimal digits come in either case. Each is how the
clause already read to the builder; none changes what the trial showed.

Open questions for Gate 1:
- A repository kept apart from its main checkout, as `git init --separate-git-dir` makes one, lists its main
  checkout only when that is the folder asked about: from a linked worktree, 9.1 finds no main checkout, as the
  repository's folder isn't named `.git` and only git's `config` (`core.worktree`) says where it is. The reader
  reads no `config` today. Proposed: leave it so.
- A repository that keeps its refs as a reftable (`git init --ref-format=reftable`) writes a `HEAD` reading
  `ref: refs/heads/.invalid`, so 9.2 would name the branch `.invalid`; 2.1 can't read such a repository's records
  either. Proposed: leave it so, until the reader reads reftables.
- 9.1 orders linked worktrees by their folders' paths, as `git worktree list` does. With every agent's worktree in
  one folder, that is the order of their names. Say at Gate 1 if another order would serve better, such as by
  branch.

Backward check (`findings/CV-19.md`), answered (2026-12-15): the one FLAG, an entry with an empty `gitdir` file
being skipped with no clause to say so, is answered in the spec: 9.1 now says such an entry isn't listed, with an
Example and tests, and the auditor's oracle follows it. Open, a `.git` file naming a folder that isn't there, a
`ref:` with no ref or no space, and upper-case digits: each now has a line in 9.1 or 9.2 and tests. Open, the
read-only tests changing `PATH` and git's trace variables for the test process: as the tasks list's tests do
(7.2); the one new test that lowered the process limit was withdrawn, as it made tests beside it fail.

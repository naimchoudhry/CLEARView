---
kind: process
ticket: PROC-23
files: [clear/bin/clear]
---
Why: the owner asked on 19 December 2026 why CLEARView takes so long over each hand check. It runs the project's
command twice for one: `handcheck`, which records it, and then `todo`, which works the list out again. On the records
and files of 17 December, as they were when the owner recorded 1.5.3's last twelve hand checks, `handcheck
viewer-window#9.2` took 2.6 seconds and `todo` 8.1 to 8.9, about 11 seconds for each check. Nearly all of it was the
start of one git after another, 7 to 10 milliseconds each: `todo` started git about 790 times. It read each report,
hand check, approval and signature on `clear-records` with a `git show` of its own, and each folder of them with a
`git ls-tree`; it asked for the release tags again for each check it judged, 136 times, and for the history of a
commit 85 times; and it asked for the Swift and Xcode versions once for each of the 7 specs. Every record written
adds to that, so it grew slower with each release. The owner chose a faster command over a change to the app.

What this changes, all in `clear/bin/clear`:
- The tree of `clear-records` is read once, and the records that a step needs are read together by one `git cat-file
  --batch` (`records_in`, `read_records`, `contents_of`), in place of one git for each record and folder. The branch's
  tip is asked for each time, so a record that is written while a command runs is seen as before.
- The release tags, and the Swift and Xcode versions, are asked for once in a run. A report still asks for the
  versions after its tests have run, as it did.
- Whether one commit holds another is looked up in the history of the second, read once (`is_ancestor`), in place of
  a `git merge-base` for each pair.
- Nothing else: what each subcommand prints and writes, the records, the checks and the verdicts are as they were. No
  verdict can change, so the command stays 0.5.0, and the reports stand.

On the same records and files, `todo` now takes 2.7 to 2.9 seconds and `handcheck viewer-window#9.2` 1.1, about 4
seconds for each check, and a new record no longer adds a git to either.

Where this departs from CLEAR 0.5: nowhere. 0.5 says what the command answers, not how it reads git.

For CLEAR 0.6: nothing.

Left for the owner to decide: nothing. What was left alone: CLEARView works the list out again after each action,
also while others wait (viewer-window#16.13), so several actions confirmed together still take a `todo` each. Working
it out once, after the last of them, would be a change to the app, with a delta of its own.

Compared on 19 December 2026, in scratch clones of this repository at develop (6c44d43), with a copy of the records
and no remote, so that no real record was written, the old command being develop's copy (0.5.0, PROC-22's):
- `todo`, `todo --base v1.5`, `status`, two approvals, a signature and four hand checks (a pass and a fail of a clause
  drawn from the observations, a pass of one that wasn't, and one of a clause that doesn't exist), run by each on 31
  states of a clone: each printed the same, with the same status, and wrote the same list and the same record but
  their times, 371 comparisons in all. The states: the records of 17 December before and after the last hand checks,
  with and without the v1.5.3 tag; ten earlier points of `clear-records`; the files of v1.4.2, v1.5, v1.5.1 and
  v1.5.2; an app file, a spec, a contract and a process delta edited; a drawn check failed, so that its sample is
  void; a failing observation, one committed as the builder and one not committed; a report with a failed test; a
  broken record; and no `clear-records`, no `main` and no tags.
- `todo` and `status` with a hand check, a report, an approval or a signature that isn't JSON or isn't UTF-8 under a
  name that the command reads: each ended with the same error and status, or didn't read it.
- `check-pr --own` by each, with this change committed in the clone: before it was signed there, `clear/process`
  failed alone, on this delta and on `clear/bin/clear`; once signed, by a name made up for the clone, every check
  passed. The same against 1.5.2 (46 files, the evidence of four specs): the same verdicts, results and notes, on
  seeds of their own. The base's copy, which judges the change, passed it too.
- `status` took 7.8 to 8.2 seconds with the old and 2.4 to 2.5 with the new.
`clear/bin/clear selftest` then passed in the clone, in 185 s, and nothing was left running. This text was written
after those runs, so the delta the clone signed differs from this one.

Expected radius: `clear/bin/clear` and this delta. No spec, contract, evidence, code or record changes, and the
reports stand.

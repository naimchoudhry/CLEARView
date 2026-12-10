---
kind: clarify
ticket: PROC-13
approved_by: Naim Choudhry 2026-12-10
---
Why: PROC-12 made `check-pr` run the base's copy of `clear/bin/clear` when a change edits it, so that a change can't
choose the checks that judge it. To tell, `base_command` compared the base's copy with the working tree's, not with
the copy that's running. So the base's copy, once running, found the working tree's still different and started the
base's copy again, and that copy did the same, without end. PROC-12 ported that code from Markdown Studio's PROC-9,
where it was met: on 9 December 2026, `check-pr --base 6ff2db9` on a trial commit there started about 10,000
copies, each waiting on the next, for 1 hour 41 minutes, until macOS refused to start another process. Markdown
Studio's PROC-10 fixes it there, and this delta ports that fix. Here the looping copy came in with PROC-12's 66d9678,
and every later commit of develop has it, up to 741ad63 (CV-15). Main's copy was 1.4.1's (command 0.2.0), from
before PROC-12 and with no base-copy step, until 1.4.2 put 741ad63 on main on 10 December 2026, so main's copy loops
too. This change is the first to edit the command since PROC-12, so it is the first that would meet the loop: checked
against develop or main, it would start that copy.

What this changes:
- `clear/bin/clear`: `base_command` compares the base's copy with the copy that's running. Run for a change, the
  base's copy finds itself and runs the checks; any other copy still hands over to the base's. `--own` is as it was.
- A base whose copy still has the old comparison, from 66d9678 up to this change, isn't started: `check-pr` stops
  with an error, which says how to run that copy with `--own`. `--own` skips the step in it, so its checks still
  judge the change. Since 1.4.2 that includes main, `check-pr`'s default base, until this change reaches it.
- No new command version: `check-pr` writes no record, and no report's verdict can change, so every report stays
  current. No fingerprint or hand-check key holds `clear/bin/clear`, so no hand check lapses.

Where this departs from CLEAR 0.4: nowhere. `check-pr` now does what PROC-12 says it does.

Left for the owner to decide:
- Markdown Studio's PROC-10 isn't committed there yet. If it changes before it is, this can be ported again.

Compared on 10 December 2026: in a scratch clone of this repository with a copy of the records and no remote, so that
no real record was written, on the system's Python, 3.9.6. The change was committed there on a6d7fbf (676cf45), and
again on 741ad63 and on 1.4.1's main. Each run went through a cap that killed its process group past 15 processes
or 300 seconds: none reached it, and none left a process behind. The loop itself wasn't run here: Markdown Studio's
PROC-10 measured it on the same line, 13 copies in 0.8 seconds before a cap of 12 stopped it.
- Against a6d7fbf, 66d9678 and develop, this change's copy stopped with the error and the two commands, exit 1, and
  started nothing: one process, and no check run. A later trial commit's copy, which keeps this change, did the same
  against a6d7fbf.
- a6d7fbf's copy, run by hand with `--own` as the error says, judged this change: every check passed. Develop's copy,
  the same file, passed the change on 741ad63 in the same way.
- A later trial commit that edits the command, checked against this change: this change's copy found itself and ran
  the checks once, with at most two copies running, and every check passed.
- `--own` is as it was: this change's copy against a6d7fbf, and the later commit's against this change, passed every
  check with one copy. On a trial commit that leaves the command as it is, `check-pr` ran its own checks, one copy,
  and passed.
- Against 1.4.1's main (56d358a), this change's copy started main's copy (command 0.2.0), which has no base-copy
  step: it ran the checks once, with at most two copies, and every check passed.
- The error's test finds 66d9678's copy, which develop kept until this change and main has since 1.4.2, and Markdown
  Studio's 27699b2 and 6ff2db9; not 1.4.1's (56d358a), 59a14f7's (0.3.0), Markdown Studio's cb07b94, or this
  change's. Of the eight earlier commits that changed the command, 66d9678 alone brought the old comparison in.
- The old command (a6d7fbf's copy) and the new, on the clone with this change: `--version`, `status`, `tags`,
  `ids --base main`, `radius help`, `fingerprint viewer-window` and `ledger help` gave the same output; `todo` the
  same output and the same list, apart from the time it was written; and `check-pr --own` the same lines, apart from
  the seed.
- `clear/process` passed in every run: this delta was signed before the trials copied it.

Expected radius: `clear/bin/clear` and this delta. No spec, contract, evidence, code, record or user doc changes,
and `clear/rules.md` stays as it is: its Checks section still says what `check-pr` does.

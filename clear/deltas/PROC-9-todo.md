---
kind: process
ticket: PROC-9
approved_by: Naim Choudhry 2026-12-09
---
Why: CV-12, part of CLEARView 1.4 (8), shows what remains to be done in a CLEAR project. The owner proposed
(2026-12-08) that the list come from `clear`, built from the functions `status` and `check-pr` use, so that the app
can never disagree with `check-pr`; and chose (2026-12-08) that `clear` writes the list to a file that the app reads
(evidence#6.1, #6.2). Then the owner asked (2026-12-08) for the list to work as a to-do list they can check off in
the app, and chose to turn off the app's App Sandbox so that the app runs the project's own `clear/bin/clear` (the
viewer-window and evidence CV-12 deltas). So the list also says how to carry out each task (evidence#6.3), and a
process delta can be signed with a `clear` command, as the app runs nothing else. Then the owner asked (2026-12-09)
for the app to list the tasks in a section per kind, each row naming only what the task is about, so each task
also says that, as its `subject` (viewer-window#16.1, #16.2).

What this changes:
- `clear/bin/clear`:
  - a new command, `clear todo [--base REF]`, the base `main` unless given. It prints what remains to be done, the
    person's tasks first, and writes the list to `clear/todo.json`, replacing it whole;
  - a new command, `clear sign <delta>`, which signs a process delta as PROC-6 says: it refuses, as `approve` does,
    unless the checkout's `clear.role` is `person` and `user.name` is set; it refuses a file that isn't a delta in
    `clear/deltas/`, or whose `approved_by` doesn't say pending; and it sets its `approved_by` line to
    `approved_by: <user.name> <the date, YYYY-MM-DD>`, the name and the date PROC-6 asks for, in the form of the
    deltas signed here, and prints "Signed <path>";
  - and `clear status`'s "release: waits for" counts a clause its report has PASS as checked by hand as it counts
    one NOT RUN, so that both say what `clear evidence` says: a hand check's key moves with the app, so a report
    written before the app changed still says PASS for a clause no one has checked in the new build.
- `.gitignore`: `clear/todo.json`, which belongs to the checkout it was written in, as `xcuserdata/` does.
- `clear/rules.md`: the Checks section names `clear todo` and `clear sign`, and says that CLEARView's Tasks list
  runs `clear/bin/clear` for the person, each action once they have confirmed it, in a project they allow; and the
  Records row and the Checks section say that an agent never approves, records a hand check or signs a process
  delta, in Terminal or in CLEARView.
- `clear/sandbox/stubs/viewer-window/ViewerWindowUnit.swift` and `clear/sandbox/stubs/evidence/EvidenceUnit.swift`:
  stubs of the entry points' new members (viewer-window CV-12-supersede, evidence CV-12-add).

The change: the files that differ between the working tree, untracked files included, and the merge base of the base
and HEAD. That is `check-pr`'s `base...HEAD` with what isn't committed yet, so that a delta being drafted counts. Its
tickets are those of the deltas in it.

What it lists, in this order, with the fields each task holds besides `id`, `for`, `kind`, `what`, `subject` and
`why`, and its actions, each with the arguments that `clear/bin/clear` takes to carry it out (evidence#6.3):
- For the person:
  - `gate1`, for each ticket of the change, each spec it has a delta in, and each Gate 1 role of the spec's tier
    with no approval whose `intent` is the spec's as it is now, as `check-pr`'s approvals line works it out: `spec`,
    `ticket`, `path` (the delta) and the command `clear/bin/clear approve <ticket> --spec <spec> --as <role> --gate
    1`; the action approve, ["approve", <ticket>, "--spec", <spec>, "--as", <role>, "--gate", "1"]. Why: "No Gate 1
    approval as <role>", or "The spec or a contract changed since the Gate 1 approval as <role>".
  - `gate2`, the same for Gate 2 in a spec of Tier 0, 1 or 2, once `clear status` would call the spec CURRENT:
    `spec`, `ticket` and the command `clear/bin/clear approve <ticket> --spec <spec> --as evidence --gate 2`; the
    action approve, ["approve", <ticket>, "--spec", <spec>, "--as", "evidence", "--gate", "2"]. Why: "No Gate 2
    approval", or "The evidence changed since the Gate 2 approval". Before that, the spec's `report` task stands
    for it.
  - `handcheck`, in a spec that `clear status` calls CURRENT, for each clause its report has NOT RUN, or PASS as
    checked by hand, with no passing hand check for the files as they are, as `clear status`'s "release: waits for"
    works it out: `spec`, `clause` and the command `clear/bin/clear handcheck <spec>#<clause> --result pass --note
    "Checked by hand in the running app"`, whose note the person may change; the actions pass, ["handcheck",
    "<spec>#<clause>", "--result", "pass", "--note"] with the note "Checked by hand in the running app", and fail,
    ["handcheck", "<spec>#<clause>", "--result", "fail", "--note"] with the note "". Why: "Not checked by hand
    yet", "Checked by hand before the spec, contract, code or app changed", or "The last hand check failed".
  - `process`, for each process delta that `check-pr`'s process line lists: `path` and, when its `approved_by` says
    pending, the command `clear/bin/clear sign <path>` and the action sign, ["sign", <path>]. Why: "Not signed:
    approved_by is <its value>", or "Not signed: no approved_by".
- For an agent:
  - `report`, for each spec with no report, with a fingerprint changed since its report, or whose report doesn't
    pass, as `clear status` works it out: `spec`, the command `clear/bin/clear report <spec>` and the action run,
    ["report", <spec>]. Why: "No report yet", "Changed since its report: <the fingerprints' names>", or "Its report
    says <verdict>".
  - `findings`, for each findings file of the change, `specs/<spec>/findings/<name>.md`, that no delta of the change
    in the same spec names as `findings/<name>.md`, as a delta does when it answers it: `spec`, `ticket` (the
    file's name) and `path`. Why: "Not answered in a delta". No command and no action: the answer is written.
  - `backlog`, for each live clause whose result is BACKLOG in its spec's newest report: `spec` and `clause`. Why:
    the report's notes for it. No command and no action: the evidence is written.

The ids: `gate1 <ticket> <spec> <role>`, `gate2 <ticket> <spec>`, `handcheck <spec>#<clause>`, `process <path>`,
`report <spec>`, `findings <path>` and `backlog <spec>#<clause>`. The words of `what`: "Gate 1 for <ticket>
(<spec>), as <role>", "Gate 2 for <ticket> (<spec>)", "Hand check of <spec>#<clause>", "Sign <delta's name>", "A
report for <spec>", "Answer <spec>'s findings for <name>" and "Evidence for <spec>#<clause>". The words of
`subject`, what `what` names without its kind: "<ticket> (<spec>), as <role>", "<ticket> (<spec>)",
"<spec>#<clause>", "<delta's name>", "<spec>", "<spec>, <name>" and "<spec>#<clause>".

The file, format 1: `{"format": 1, "written_at": <UTC, as records give it>, "base": <the base>, "inputs":
{"paths": [...], "fingerprint": <...>, "refs": {<the base>: <commit or null>, "clear-records": <commit or
null>}}, "tasks": [...]}`, each task's absent fields left out, and its actions as `"actions": [{"action": <its
name>, "args": [...], "note": <its note, for pass and fail only>}]`, left out when it has none. `inputs.paths` are
what the list is worked out from, those of them that exist: `specs`, each unit's folder under `units`,
`units/Package.swift`, `app`, `Support`, `CLEARView.xcodeproj`, `vendor`, `clear/deltas` and `clear/VERSION`.
`inputs.fingerprint` is `fingerprint_of` the files `files_under` lists under them; and a ref is the commit the
branch names, or null with none.

Who runs it: the person, in Terminal or through CLEARView, which runs `clear/bin/clear` with an action's arguments
only once they have confirmed the exact command, and only in a project they allow (viewer-window#16.10, #16.12).
`approve`, `handcheck` and `sign` refuse in a checkout whose `clear.role` isn't `person`, wherever they are run from;
and `clear/rules.md` says that an agent never runs them, in Terminal or in CLEARView.

Left as they are:
- `clear/VERSION` and the command's version, 0.2.0: no verdict changes, so no report goes stale.
- The other commands and checks, but for `status`'s release line, and the records and the role files. `check-pr`
  doesn't run `clear todo`, and nothing reads `clear/todo.json` but the app.

Not done: `clear todo` doesn't run again by itself when files or records change. The app says when the list it
shows may be out of date (evidence#6.2), and, in a project the person allows, runs it again then (viewer-window
#16.6).

Tested on 8 December 2026:
- Here, after Gate 1 of CV-12, `clear todo` took 2 seconds. It listed PROC-9 to sign and a report for evidence,
  help and viewer-window (each changed since its report: spec, contract), and no Gate 1 task, since those
  approvals are current. The list's fingerprint matched one worked out again from the bytes of its 327 files, as
  evidence#6.2 says, without git.
- In a throwaway repository, with records written there for the test, it gave every kind of task with each of its
  reasons, in the order above, with the fields, ids and commands above. A delta deleted in the change and a file in
  a folder under `findings` gave none, and neither did a BACKLOG clause that is now a tombstone. A changed spec
  changed the fingerprint; a file under `.build` or named `.DS_Store` didn't. With nothing outstanding it said so
  and wrote an empty list.
- Here, once 1.4 (8) was built, `clear status` called markdown-view, view-options and web-content-safety CURRENT
  with nothing waiting, and `clear todo` listed no hand check: their reports' PASS for 15 clauses came from hand
  checks of 1.3 (7). `clear evidence markdown-view` said the release was blocked until 4.2 and 6.9 were checked.
  With the change above, `clear status` waits for those 15 clauses and `clear todo` lists them, each "Checked by
  hand before the spec, contract, code or app changed". The throwaway repository's test gained a clause checked by
  hand under an earlier key, one under the current key and a plain PASS: only the first is listed, and `clear
  status` waits for it.
- `clear worktree auditor evidence viewer-window help --export` made the sandbox, and `swift build` passed in it
  with the new stub. The evidence builds once the auditor gives its fakes the new members.
- In the throwaway repository, each Gate 1, Gate 2, hand check, report and process task got the actions above,
  with the hand check's note, and no other task got any. `clear sign` signed a pending delta with the person's
  `user.name` and the date, keeping the file's mode and the body's own `approved_by:` line. It refused a checkout
  whose role isn't person, a delta already signed, one with no or an empty `approved_by`, a link, a file outside
  `clear/deltas/` or in a folder under it, one that isn't `.md`, and a person with no `user.name`.
- With 1.4 (8) built, the evidence of evidence, viewer-window and help passed (CV-12). In the installed app, in a
  throwaway clone of this repository: Refresh, once the clone was allowed, ran `clear todo` and showed its list;
  Run… ran `clear report help`, which was recorded, and the list was written again without that task; Stop ended a
  `clear report` and the `swift` processes it had started within 3 seconds. Approve…, Failed… and Sign… were
  opened and cancelled, not run, as they are the person's.

Tested on 9 December 2026:
- Here, `clear todo` wrote each task's `subject` as above: "CV-12 (evidence), as spec" for a Gate 1 task,
  "markdown-view#4.2" for a hand check, "PROC-9" for this delta and "evidence" for a report; its printed list is
  as it was.

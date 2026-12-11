---
kind: supersede
clauses: { supersede: ["16.2", "16.12", "16.14"], add: ["15.19", "15.20", "16.17", "16.18", "16.19", "16.20", "16.21", "12.14", "16.22", "16.23"] }
ticket: CV-16
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.5 (11), one release, as the owner chose (2026-12-10), brings the app to CLEAR 0.5, as the owner's
brief for it asked (2026-12-10). The project's process moved to 0.5 with PROC-14 to PROC-19.
- Ask, don't assume (16.17): before each run of the project's `clear/bin/clear` for a refresh or an action, the
  Viewer runs `clear/bin/clear capabilities` and uses only what it lists (evidence#8.1). For anything missing it says
  which subcommand the project's command lacks, in place of the alert that showed the command's own error: "No todo"
  on the Tasks list's line for a refresh, and an alert naming the subcommand for an action. A command whose
  `capabilities` doesn't succeed, one from before 0.5, runs as before, with a note under the line.
- Observations (16.18 and 16.20, in place of 16.2 and 16.14): `clear todo` lists the observations the auditor makes
  on the built product (PROC-16) as tasks of the kind `observe` (evidence#6.5), which get a section of their own,
  after Reports, each with an eye and no action, as only the auditor makes one.
- The auditor's observation beside the hand check (16.21): a hand check whose path names the file of the auditor's
  observation of its clause, as `clear todo` writes it for a clause drawn from the observations (PROC-18), shows an
  eye, which shows the file at that clause's heading (15.20).
- The sheet (16.19, in place of 16.12): the owner chose (2026-12-10) that the sheet of a hand check shows the steps
  to take, the auditor's observation for a clause drawn from them, or else the steps of the clause's NOT RUN tests
  (evidence#1.5), and keeps its note. The Sign sheet says that it records the person's approval of the delta and of
  the files it names, as `clear sign` does since PROC-14, and shows the task's why, which says whether the delta
  changed since it was signed.
- Evidence (15.19, 15.20): each clause whose report says how its check on the built product stands (evidence#2.5)
  shows who checked it, a person or the auditor, or whom it waits for, and an observed clause opens its observation.

The spec's front matter moves to `clear: 0.5`.

Where this departs from CLEAR 0.5: a command whose `capabilities` doesn't succeed runs as before, with a note, in
place of the Viewer using nothing it doesn't list, as the owner chose (2026-12-10): today that is every CLEAR project
from before 0.5, and the Tasks list keeps working for them. The Viewer still never reads a command's help text or
version. For CLEAR 0.6: the interface could say what a tool does with a command that has no `capabilities`.

Contract: `ViewerWindowUnit` gains `clearCovers(_:arguments:)`, `tasksLackNote(_:)` and `clearCapabilitiesNote(_:)`
(16.17), `evidenceProductCheckLabel(_:)` with `ViewerProductCheckLabel` (15.19) and `clauseObservation(_:in:)` with
`ViewerClauseObservation` (15.20); the model gains `clearCapabilities` and `tasksLack` (16.17),
`showObservation(_:in:)` and `openObservationInNewTab(_:in:)` (15.20, 16.21), and `taskSteps(_:)` with
`ViewerTaskSteps` (16.19); `ViewerTaskConfirmation` gains `detail` (16.19). From evidence:
`EvidenceTaskKind.observe`, `EvidenceResult.productCheck`, `EvidenceTest.steps` and
`EvidenceReading.capabilities(status:output:)`.

Expected radius: viewer-window's model (the Tasks list's runs, its sections and the sheet's steps; the Evidence
list's labels; showing an observation) and views (the Tasks list's rows and line, the sheet, the Evidence list's
clause rows); the auditor's tests for the new clauses, and those of 16.2, 16.12 and 16.14 moving to 16.18 to 16.20,
with the fake clear runners of the evidence answering `capabilities`; evidence (its CV-16 delta); help (Version
History's 1.5 entry and the Guide's Tasks and Evidence sections, help CV-16-supersede); README (What's new, and the
Tasks and Evidence sections); the app's version, 1.5 (11); and `docs/hand-checks.md`, whose Tasks demo still writes
an `approved_by` line, which PROC-14 replaced with a signature record. With the answers to the observations below:
the sidebar's stack and its lists' clicks (12.14, 16.22, and ⌘ read from the click), and the auditor's tests of
12.14, 16.22 and 16.23.

Product checks: viewer-window#15.19, viewer-window#15.20, viewer-window#16.17, viewer-window#16.18, viewer-window#16.19, viewer-window#16.20, viewer-window#16.21, viewer-window#12.14, viewer-window#16.22 (needs app: each is about what the window shows, or what a click in it does).
Each needs the running app: 15.19 the labels' symbols and colours in a clause row; 15.20 the observation file shown
at its heading; 16.17 the note and "No todo" on the Tasks list's line; 16.18 an observation's row with its eye; 16.19
the sheet's steps and the Sign sheet's detail; 16.20 the Observations section after Reports; 16.21 the eye after a
hand check's buttons; 12.14 where the sidebar's control is drawn; 16.22 what a click on the selected task shows.
16.23 is the model's, which the auditor's tests reach. The line is one line, as `clear/bin/clear` reads only the
line that starts `Product checks:`.

Settled on the trial (CLEAR 0.5, PROC-17): the owner looked at `trial/CV-16`, installed beside the released app as
CLEARView Trial, under the bundle ID `com.example.CLEARView.trial`, in three demo projects (one with observations,
sampled hand checks and a process delta changed since it was signed; one at main's 8326154, whose command has no
`capabilities`; one whose command lists no `todo`), and found it right (2026-12-10). Before that, the trial changed
three things the drafts had: 16.21's button is an eye alone, as its title was cut in the default sidebar;
evidence#1.5's needs end at the first ": " outside parentheses, as eighteen tests write "needs app (contract gap:
…):"; and 15.19 keeps the ID in a clause's row of the Evidence list whole, as "NOT RUN" with "Waits for a person"
squeezed it out.

Answered for the evidence auditor (2026-12-10), whose questions and failing tests found three things the clauses left
open: 15.19's help tag for an observation that names no file is "Observed by the auditor on the built product", with
no full stop, as the tags of one sentence have none; 15.20's blank lines are those that hold nothing but spaces and
tabs, as CommonMark has them; and 16.17 now says that the run with `capabilities` is part of the refresh's or the
action's run, that one that doesn't run leaves the alert of 16.9 or 16.13 to say why, and that a command listing no
subcommands at all lacks the one asked for. No behaviour of the trial changes but 15.20's: a line of other white
space, such as a no-break space, is no longer blank.

Backward check (`findings/CV-16.md`), answered (2026-12-10):
- FLAG, evidence weaker than 16.21: which rows show the eye, and the Show Observation item, are decided in the Tasks
  list's view, which no unit test reaches; the person checks them on the built app for 1.5, as 16.21 is one of this
  release's product checks (`eyeInApp`). Moving the condition into the contract, so that a test reaches it, would
  change the auditor's entry points and their stubs, and is left for a later change.
- FLAG, evidence weaker than 16.19: the same for the sheet. Which actions show steps, "Reading the steps…" and the
  detail's colour are checked on the built app (`sheetInApp`), and `taskSteps` and `taskConfirmation` are tested as
  before.
- FLAG, evidence weaker than 16.17: the auditor adds a test that opening another folder drops what the command
  listed, and with it the note ("what the command listed last"). The line's and the note's look are checked on the
  built app (`capabilitiesInApp`).
- FLAG, untagged: `ViewerModel.swift` and `ViewerModel+Tasks.swift` now cite 16.17, for the state they hold and its
  reset.
- FLAG, no clause: 16.19 now says that the steps show as text that can be selected, in a box at most 220 points tall
  that scrolls when they're taller, so that a long observation leaves the command and the buttons in view.
- Open, "plain": 16.11's word for Run…, a button not filled with a colour; 16.21 now says so.
- Open, the index the steps come from: the Evidence list's, as it last read it (15.1), so that the sheet shows what
  the list shows, without reading every test again for each sheet. No change.
- Open, a `capabilities` run that doesn't run: the note follows what the command listed last, as the auditor reads
  16.17. No change.
- Open, a file that can't be read: it holds no observation the Viewer can find, so the find bar holds the clause
  alone, and the tab shows the file as a link to it would (5.11); 15.20 now names the case.
- Open, a heading with spaces after it: `clear/bin/clear` takes `## 1.1 pass ` as an observation of 1.1, so 15.20 now
  does too, after spaces and tabs, which a CommonMark heading drops; the code and the auditor's oracle follow, with
  an Example. The command also takes other white space there, such as a no-break space: for such a heading, the
  Viewer shows the file with the clause alone in the find bar.

Observed on the built app (`observed/1.5-11.md`), answered (2026-12-11), with what the auditor saw fail:
- 12.12, the pill drawn in the middle of the sidebar for Evidence in a project with no specs: a bug fix, so an Add,
  12.14. The section's message now fills the space under the control, which the sidebar keeps at its top.
- 16.5, a click on a task that Up or Down selected showing nothing: a bug fix, so an Add, 16.22. A click on a task's
  text or symbol now shows the selected task too; one on its buttons does what the button does.
- 16.9, refreshes that don't join: each window joins its own, and an action's refresh is part of its run. 16.23 says
  so, with no change to the app.
- 10.4, 15.6 and 16.5, ⌘-click showing the file in the current tab: the lists asked the keyboard whether ⌘ was down
  as they handled the click, and the auditor's tool holds ⌘ only in the click it sends. They now read ⌘ from the
  click itself, the same for a person's ⌘-click. No clause changes.
- 16.13, Record Pass in 6.8 seconds, and a test helper left running after Stop: both came from `clear/bin/clear`,
  which read its own `ps` fifty times as each run ended, and which a stop to its process group reached together with
  its `swift test`. PROC-20 fixes the command; no clause changes.
- 16.10 and view-options#1.1, the allowed project and the zoom not remembered after a relaunch: this Mac has kept no
  app's settings since 9 December, when the person's hand checks of both had passed, and the code that keeps them
  hasn't changed since 1.4.2. No clause or code changes; they're checked again once the Mac keeps settings.

Open questions for Gate 1:
- viewer-window holds 124 live clauses with this delta, past the 40 or so at which `clear/rules.md` says to split a
  spec (PROC-11). Requirements 15 (Evidence) and 16 (Tasks) would split along lines a person would know, as a spec
  each, in a delta of their own; this one doesn't.

---
kind: supersede
clauses: { supersede: ["16.11", "16.19", "16.24"], add: ["16.25", "16.26", "16.27"] }
ticket: CV-26
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView's command follows CLEAR 0.8 since PROC-26, and its task list offers what the Tasks list can't carry
out yet: Renew… for a renewal, which renews with one record the hand checks that a backward check's finding clears,
and, on a hand check's Passed… and Failed…, `times`, which asks for when the clause was put in front of the person
and when they answered (evidence CV-26, 6.6). Today a renewal shows no button, and a hand check is recorded with no
times, which `clear status` can't count. The owner chose (2026-12-22) to bring the app to 0.8 in 1.5.4 (15), with
CV-25.

- 16.25 is 16.11 with Renew… for renew, filled in green, as it records a yes.
- 16.26 is 16.19 with a sheet for renew ("It renews, with one record, the hand checks that the finding named in the
  command clears.", the button Renew, in green), and, for an action with times, its text ending "It also records, in
  UTC, when this sheet appeared and when you confirm it." The time the sheet appears is the time the clause was put
  in front of the person. Its running-app Example now says the note is empty, as CLEAR 0.8's command gives it, so
  Record Pass waits for a note, as Record Failure did.
- 16.27 is 16.24 with, for an action with times, `--shown`, the sheet's time, and `--answered`, the time the person
  confirmed, after the note, in UTC as `YYYY-MM-DDTHH:MM:SSZ`. Given no time, it runs as before, which the command
  allows. It also names 16.26's button, where 16.24 still named 16.12's.

Contract: in `units/viewer-window/contract/ViewerWindowContract.swift`, `ViewerModeling` gains
`perform(_:of:note:shown:)`, with `shown: Date?`; the existing `perform(_:of:note:)` stays, as that with no time.
The doc comments of `taskActionTitle` and `taskConfirmation` cite 16.25 and 16.26.

Expected radius: `units/viewer-window/src/ViewerTasksList.swift` (the button, the sheet's text, the time it
appears), `ViewerModel+RunningClear.swift` (the arguments), the contract, and the tags that cite 16.11, 16.19 and
16.24; the auditor's evidence for 16.25, 16.26 and 16.27, which moves from that of the clauses they supersede; README
(What's new for 1.5.4), the Guide's Tasks text and `docs/hand-checks.md`.

Product checks: viewer-window#16.25 eye, viewer-window#16.26 eye, viewer-window#16.27 eye (needs app: Renew… and its sheet in green, the sheet's new sentence, and a hand check's record holding `shown` and `answered`)

Hazards:
- H1: each window has a model of its own (16.23), so a sheet's time is its own window's; nothing is shared.
- H2: 16.16 and 18.8 still keep the buttons away where nothing can run; nothing changes there.
- H3: doesn't apply, no menu item or shortcut is added; Renew… joins the task's shortcut menu as the others are.
- H4: doesn't apply, the sheet is SwiftUI, not WebKit.
- H5: the sheet's note field takes focus as before; the time of showing is taken as the sheet appears, whatever
  has focus.
- H6: a run stopped or failed shows the alert of 16.27 as 16.24's did; a refused `--answered` (more than six hours
  after `--shown`, or in the future) fails the run with the command's own words in that alert.
- H7: the times are taken in the app, not from files, so a list read meanwhile doesn't change them.
- H8: doesn't apply.
- H9: an action confirmed while others wait keeps the time it was confirmed as `--answered`, not the time it runs,
  so a queue (16.27) doesn't stretch it; the command refuses only an answer more than six hours old.
- H10: Renew… is a button with a title, as the others; VoiceOver reads it, and its green fill keeps a white title,
  as Approve…'s does.

Version: CLEARView 1.5.4 (15), with CV-25, as the owner chose (2026-12-22).

Open questions for Gate 1:
- 16.24 is CV-25's, not released yet. Superseding it moves its hand check, which you still owe, to 16.27, and its
  evidence with it. The alternative, changing CV-25's delta, would lapse its three Gate 1 approvals as well.
- The times are when the sheet appeared and when you confirmed. A sheet left open a long time records that, and the
  command refuses an answer more than six hours after it was shown: the run then fails with its message.

Answers to the backward check (`findings/CV-26.md`, 2026-12-22):
- Flag 1, the sheet's time of showing is passed by the view: the running app's step under 16.27 in
  `docs/hand-checks.md` reads the record and checks `shown` comes before the click and `answered` after it.
- Open, `--answered` is taken once the sheet has gone, a moment after the click: close enough. The gap is a fraction
  of a second, and it can only make an answer look slower, never faster, against `clear status`'s 5 seconds.

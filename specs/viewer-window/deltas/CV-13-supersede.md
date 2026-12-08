---
kind: supersede
clauses: { supersede: ["15.14"], add: ["15.15", "15.16", "15.17", "15.18"] }
ticket: CV-13
tier: 2
emergency: false
visible: true        # user docs change in the same change
---
Why: CLEARView 1.3 (7), as the owner chose (2026-12-08). The owner asked (2026-12-08) for a ticket for the open
items that CV-11's evidence view left, and took the proposal of 2026-12-08, less making `specs/*/findings/`
view-only, which the owner left out:
- 15.15: the Evidence list says why it shows no reports or approvals, which the reader already tells it
  (evidence#2.1, #2.2).
- 15.16: an evidence file's page is watched while its tab is current, as a listed file's is (5.8).
- 15.17, in place of 15.14: a moved tab whose evidence file can't be read says so, as New Tab does, rather than
  showing what opening the folder shows; such a tab keeps the file's path.
- 15.18: the Can't Read texts of the reader's two other errors, which 15.6 left unsaid (the CV-11 auditor's
  question).

Contract: `ViewerWindowEntryPoint` gains `evidenceRecordsNote(_:)`: 15.15's line for an index's records, as a
`ViewerEvidenceLabel`, or nil when they were read; the doc comments of `ViewerEvidenceLabel` and
`ViewerEvidenceTone` cite 15.15 too, and that of `ViewerMovedTab.isEvidenceFile` cites 15.17 instead of 15.14.
Nothing else changes: the model already takes a watcher (5.8), and New Tab and Move Tab to New Window keep their
calls.

Expected radius: viewer-window (the contract; the model, for 15.16 to 15.18; the Evidence list, for 15.15's line);
the auditor sandbox's viewer-window stub, which needs `evidenceRecordsNote(_:)` (a process change, PROC-8); the
tests of 15.14, which the auditor tags 15.17; `app/AppServices.swift`, whose watcher 15.16 relies on (a tag, from
the backward check); help (Version History's 1.3 entry, help CV-13-supersede, and the
Guide's CLEAR Projects section, for 15.15's line); README (What's new, and How it's built if needed);
`docs/hand-checks.md`; and the version, 1.3 (7), in `CLEARView.xcodeproj`, which makes every hand check stale.

Open questions for Gate 1:
- 15.15: the line is a heading above the specs, not a row: it can't be selected, opened or reached with the arrow
  keys. "No git repository" and "No clear-records branch" are grey, as a project may simply have no records yet;
  only "Can't read clear-records" is orange, as something is wrong.
- 15.15: a linked worktree's records are in its main checkout's `.git`, outside the opened folder, which the
  sandbox may refuse (CV-11's open question). It is tried in the app during the build; if the sandbox refuses, the
  line says "Can't read clear-records" with the reason. Letting the app ask for access to the main checkout is left
  out.
- 15.16: only the current tab's evidence file is watched, as only the current tab's listed file is (5.8). The
  evidence index isn't watched: it is read again as 15.11 says.
- 15.17: a tab that can't read its file keeps the file's path, so its title names the file, as for a listed file
  that can't be read (5.6).

Tried in 1.3 (7) (2026-12-08):
- 15.15, a linked worktree: the sandbox lets the app read the main checkout's `.git` only once the app has opened
  that checkout, in any window, since it was launched. Until then the line reads "Can't read clear-records", its
  help tag "CLEARView can't open the repository that .git names, <main checkout>/.git/worktrees/<name>/."; after
  that, the worktree's records are read when its window next becomes key (15.11), and still once that other window
  has closed. The hand check says so.
- 15.16, 15.17: a line saved into a shown test file, as editors save, by renaming a new file over it, showed within
  about a second, the page still scrolled where it was, with its find bar. New Tab and Move Tab to New Window
  showed the page; with the file moved away, every tab showing it said Can't Read “LongTests.swift”, "<its path>
  doesn't exist.", keeping the path; moved back, each showed the page again.

Gate 1 again: after the approvals of 2026-12-08 18:41, the build made 15.16 also watch a tab that says its file
can't be read, so that the page comes back with the file, and made the contract's doc comment of
`ViewerMovedTab.isEvidenceFile` cite 15.17, as the Contract line says. Both change Gate 1's fingerprint, so Gate 1
is given again.

The evidence auditor's question, answered (2026-12-08):
- 15.17, `selection` in a moved tab that can't read its file: the tab keeps the file's path, and `selection` is
  the current tab's path, so it is that path.

Backward check (`findings/CV-13.md`), answered (2026-12-08):
- Flag, no clause (the line's symbol, type and spacing): accepted as presentation. The symbol follows the line's
  colour, an info circle in grey and a warning triangle in orange, as 15.4's orange flag has one; the type and
  spacing are the list's. The hand check names the symbol.
- Flag, evidence weaker than clause (15.15's tests call `evidenceRecordsNote` only): accepted. Where the line shows
  is the list's layout, which the contract doesn't expose, as CV-11 answered for 15.2 to 15.5; 15.15's hand check
  covers it, and was seen in 1.3 (7).
- Flag, evidence weaker than clause (the model's own check that a moved tab's folder is a CLEAR project): taken.
  The auditor adds a test that opens a moved evidence tab in a folder without `clear/rules.md`, expecting 15.18's
  text, with the tab at the file's path.
- Open, the page's scroll on a re-read (15.16): a hand check in `docs/hand-checks.md`, seen in 1.3 (7).
- Open, the line can't be selected: taken. 15.15 now says, as a Must not, what the delta's Gate 1 question said:
  the line is no row of the list.
- Open, `readEvidenceFile`'s branch for no path: taken. It now takes the path itself, and the caller reads only
  when there is one. A moved tab with no path can't be made by `movedTab(_:)`, as the auditor says; one would open
  as its folder does.
- Open, `app/AppServices.swift`'s tags: taken. It makes the watcher that 15.16 now relies on too, as it makes the
  evidence reader for 15.1, so it carries 15.16's tag, and the radius above names it.
- Open, a watched path through a symbolic link or under `/private`: left as 5.8 leaves a listed file's, which the
  same watcher watches at the same kind of path.
